import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:hoczita_app/core/widgets/hocdi_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hoczita_app/core/widgets/global_chat_overlay.dart';
import 'package:hoczita_app/features/auth/providers/auth_provider.dart';

class _SignedIn extends AuthNotifier {
  @override
  AuthState build() =>
      AuthState(status: AuthStatus.authenticated, email: 'test@example.org');
}

void main() {
  testWidgets('shared HocDi renders awake and sleeping on a bed', (
    tester,
  ) async {
    final capture = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: capture,
            child: const ColoredBox(
              color: Color(0xFFF4F9FC),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HocdiAvatar(size: 160),
                  HocdiAvatar(size: 160, sleeping: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(HocdiAvatar), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    if (Platform.environment['CAPTURE_HOCDI'] == '1') {
      await tester.runAsync(() async {
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(
          r'C:/Personal/Bản báo cáo/2. BAO CAO TOT NGHIEP/File nộp/img doantn/hocdi_trang_thai.png',
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
  });
  testWidgets('HocDi sleeps after inactivity and wakes on touch and keyboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_SignedIn.new)],
        child: const MaterialApp(
          home: GlobalChatOverlay(child: Scaffold(body: Text('Lesson'))),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('hocdi-thinking')), findsOneWidget);
    expect(find.text('HocDi'), findsNothing);
    await tester.pump(const Duration(seconds: 30));
    expect(find.byKey(const ValueKey('hocdi-sleeping')), findsOneWidget);
    await tester.tap(find.text('Lesson'));
    await tester.pump();
    expect(find.byKey(const ValueKey('hocdi-thinking')), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pump();
    expect(find.byKey(const ValueKey('hocdi-thinking')), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byKey(const ValueKey('hocdi-sleeping')), findsOneWidget);
    await tester.tap(find.text('Lesson'));
    await tester.pump();
    expect(find.byKey(const ValueKey('hocdi-thinking')), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('hocdi-thinking')),
      const Offset(-100, -50),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
