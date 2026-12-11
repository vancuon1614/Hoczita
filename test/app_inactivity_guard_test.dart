import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hoczita_app/core/widgets/app_inactivity_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('T-16 AppInactivityGuard (ADR-09, Android-only)', () {
    for (final interaction in ['keyboard', 'focus', 'accessibility focus']) {
      testWidgets('$interaction resets inactivity countdown', (tester) async {
        var fakeNow = DateTime(2026, 12, 11, 10);
        var timeoutCount = 0;
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: AppInactivityGuard(
              timeout: const Duration(seconds: 3),
              checkInterval: const Duration(seconds: 1),
              nowProvider: () => fakeNow,
              onTimeout: () => timeoutCount++,
              child: Scaffold(
                body: Focus(
                  focusNode: focusNode,
                  onKeyEvent: (_, _) => KeyEventResult.handled,
                  child: Semantics(
                    label: 'Navigation target',
                    child: const SizedBox(width: 100, height: 100),
                  ),
                ),
              ),
            ),
          ),
        );
        if (interaction == 'keyboard') {
          focusNode.requestFocus();
          await tester.pump();
        }
        fakeNow = fakeNow.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        switch (interaction) {
          case 'keyboard':
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          case 'focus':
            focusNode.requestFocus();
          case 'accessibility focus':
            final node = tester.getSemantics(
              find.bySemanticsLabel('Navigation target'),
            );
            tester.binding.platformDispatcher.onSemanticsActionEvent!(
              ui.SemanticsActionEvent(
                type: ui.SemanticsAction.didGainAccessibilityFocus,
                viewId: tester.view.viewId,
                nodeId: node.id,
              ),
            );
        }
        await tester.pump();
        fakeNow = fakeNow.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(timeoutCount, 0);
        fakeNow = fakeNow.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(timeoutCount, 1);
        await tester.pumpWidget(const SizedBox.shrink());
        semantics.dispose();
      });
    }

    testWidgets('triggers onTimeout once after inactivity duration elapses', (
      tester,
    ) async {
      DateTime fakeNow = DateTime(2026, 12, 11, 10, 0, 0);
      int timeoutCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: AppInactivityGuard(
            timeout: const Duration(seconds: 2),
            checkInterval: const Duration(seconds: 1),
            nowProvider: () => fakeNow,
            onTimeout: () => timeoutCount++,
            child: const Scaffold(body: Center(child: Text('Home'))),
          ),
        ),
      );

      fakeNow = fakeNow.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(timeoutCount, 0);

      fakeNow = fakeNow.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(timeoutCount, 1);

      // Should not fire multiple times
      fakeNow = fakeNow.add(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      expect(timeoutCount, 1);
    });

    testWidgets('pointer interaction resets inactivity countdown', (
      tester,
    ) async {
      DateTime fakeNow = DateTime(2026, 12, 11, 10, 0, 0);
      int timeoutCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: AppInactivityGuard(
            timeout: const Duration(seconds: 3),
            checkInterval: const Duration(seconds: 1),
            nowProvider: () => fakeNow,
            onTimeout: () => timeoutCount++,
            child: const Scaffold(body: Center(child: Text('Tap Target'))),
          ),
        ),
      );

      // 2s pass, then user taps -> timer resets
      fakeNow = fakeNow.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text('Tap Target'));
      await tester.pump();

      // Another 2s pass (4s total, 2s since tap) -> still not timed out
      fakeNow = fakeNow.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(timeoutCount, 0);

      // 1 more second (3s since tap) -> triggers timeout
      fakeNow = fakeNow.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(timeoutCount, 1);
    });

    testWidgets(
      'triggers immediately on AppLifecycleState.resumed if idle >= timeout',
      (tester) async {
        DateTime fakeNow = DateTime(2026, 12, 11, 10, 0, 0);
        int timeoutCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: AppInactivityGuard(
              timeout: const Duration(minutes: 15),
              checkInterval: const Duration(seconds: 30),
              nowProvider: () => fakeNow,
              onTimeout: () => timeoutCount++,
              child: const Scaffold(body: Center(child: Text('Active'))),
            ),
          ),
        );

        // App goes to background for 16 minutes without timer ticking
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        fakeNow = fakeNow.add(const Duration(minutes: 16));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        expect(timeoutCount, 1);
      },
    );

    testWidgets('default timeout calls SystemNavigator.pop on Android', (
      tester,
    ) async {
      DateTime fakeNow = DateTime(2026, 12, 11, 10, 0, 0);
      bool popCalled = false;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'SystemNavigator.pop') {
              popCalled = true;
            }
            return null;
          });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('flutter_tts'),
            (_) async => null,
          );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: AppInactivityGuard(
            timeout: const Duration(seconds: 1),
            checkInterval: const Duration(seconds: 1),
            nowProvider: () => fakeNow,
            child: const Scaffold(body: Center(child: Text('Root'))),
          ),
        ),
      );

      fakeNow = fakeNow.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(popCalled, isTrue);
    });
  });
}
