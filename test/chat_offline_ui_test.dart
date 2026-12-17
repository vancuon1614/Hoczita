import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/features/chat/services/chat_service.dart';
import 'package:hoczita_app/features/chat/services/chat_scope_guard.dart';
import 'package:hoczita_app/features/chat/views/chat_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    for (final channelName in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
      'flutter_tts',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channelName), (_) async {
            return null;
          });
    }
    // Force 100% offline local engine — ZERO Gemini/remote calls.
    SupabaseService.instance.enableOfflineDemoMode();
    TtsService.instance.isEnabledNotifier.value = false;
  });

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets(
      'ChatPanel renders cleanly without overflow on ${size.width.toInt()}x${size.height.toInt()}',
      (WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: Scaffold(body: ChatPanel())),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.textContaining('HocDi'), findsWidgets);
        expect(find.byType(TextField), findsOneWidget);
      },
    );
  }

  testWidgets('scope replies remain strict in the offline ChatPanel', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: ChatPanel())),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ChatPanel)),
    );
    expect(
      container.read(chatHistoryProvider).single.text,
      contains('Toán cấp 1 và Tiếng Anh cơ bản'),
    );
    container.read(chatHistoryProvider.notifier).clearHistory();
    await tester.pumpAndSettle();
    expect(
      container.read(chatHistoryProvider).single.text,
      contains('Toán cấp 1 và Tiếng Anh cơ bản'),
    );
    for (final (message, expected) in const [
      ('5 + 3 rồi tính đạo hàm', ChatScopeGuard.refusalReply),
      ('你好', ChatScopeGuard.refusalReply),
      ('Giúp mình với', ChatScopeGuard.clarificationReply),
    ]) {
      await tester.enterText(find.byType(TextField), message);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      final reply = container.read(chatHistoryProvider).last;
      expect(reply.text, expected);
      expect(reply.attachedVocab, isNull);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'ChatPanel ignores whitespace input and answers offline math & vocab without Gemini API',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: ChatPanel())),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatPanel)),
      );
      expect(container.read(chatHistoryProvider).length, 1);

      // 1. Whitespace-only input must be ignored
      await tester.enterText(find.byType(TextField), '     ');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump(const Duration(milliseconds: 200));
      expect(container.read(chatHistoryProvider).length, 1);

      // 2. Offline arithmetic query
      await tester.enterText(find.byType(TextField), '15 + 27 bằng mấy?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      final afterMath = container.read(chatHistoryProvider);
      expect(afterMath.length, 3);
      expect(afterMath.last.isUser, isFalse);
      expect(afterMath.last.text, contains('42'));
      expect(tester.takeException(), isNull);

      // 3. Offline vocabulary lookup with attached VocabItem card
      await tester.enterText(
        find.byType(TextField),
        'con mèo tiếng anh là gì?',
      );
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      final afterVocab = container.read(chatHistoryProvider);
      expect(afterVocab.length, 5);
      expect(afterVocab.last.isUser, isFalse);
      expect(afterVocab.last.text.toLowerCase(), contains('cat'));
      expect(afterVocab.last.attachedVocab?.en.toLowerCase(), 'cat');
      expect(tester.takeException(), isNull);
    },
  );
}
