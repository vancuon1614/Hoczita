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
import 'package:hoczita_app/core/providers/chat_context_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ChatService.instance.nowProvider = DateTime.now;
    ChatService.instance.userIdProvider = () => 'ui-student';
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
  tearDown(() {
    ChatService.instance.nowProvider = DateTime.now;
    ChatService.instance.userIdProvider = null;
  });

  testWidgets(
    'T-65 each chip answers immediately and stays available in the first session',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await ChatService.instance.generateOfflineReplyForTest('toán');
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: ChatPanel())),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatPanel)),
      );
      final bar = find.byKey(const ValueKey('chat-quick-suggestions'));
      expect(bar, findsOneWidget);
      final scrollable = find.descendant(
        of: bar,
        matching: find.byType(Scrollable),
      );
      final expected = ['**Cat**', 'Astronaut', 'Dolphin', '5 + 3 = 8'];
      for (var index = 0; index < 4; index++) {
        final chip = find.byKey(ValueKey('chat-quick-suggestion-$index'));
        await tester.scrollUntilVisible(chip, 180, scrollable: scrollable);
        await tester.pumpAndSettle();
        await tester.tap(chip);
        await tester.pumpAndSettle();
        final reply = container.read(chatHistoryProvider).last;
        expect(reply.text, contains(expected[index]));
        expect(reply.text, isNot(ChatService.topicChoiceReply));
        expect(reply.text, isNot(contains(ChatService.topicWarning)));
        expect(bar, findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byTooltip('Xóa lịch sử chat'));
      await tester.pumpAndSettle();
      expect(bar, findsOneWidget);
      expect(find.text('Phép cộng là gì?'), findsNothing);
      expect(find.text('Gửi lời động viên'), findsNothing);
    },
  );

  testWidgets(
    'T-65 suggestions appear on first daily opening only and for each account',
    (tester) async {
      var date = DateTime(2026, 12, 20, 10);
      var user = 'ui-student-a';
      ChatService.instance.nowProvider = () => date;
      ChatService.instance.userIdProvider = () => user;
      final bar = find.byKey(const ValueKey('chat-quick-suggestions'));
      Future<void> open() async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: Scaffold(body: ChatPanel())),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> close() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }

      await open();
      expect(bar, findsOneWidget);
      await close();
      await open();
      expect(bar, findsNothing);
      await close();
      user = 'ui-student-b';
      await open();
      expect(bar, findsOneWidget);
      await close();
      user = 'ui-student-a';
      await open();
      expect(bar, findsNothing);
      await close();
      date = date.add(const Duration(days: 1));
      await open();
      expect(bar, findsOneWidget);
      await close();
    },
  );

  testWidgets('T-65 header and send error contain no decorative emoji', (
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
    container.read(chatContextProvider.notifier).state = ChatContext(
      screenName: 'flashcard_study',
    );
    await tester.pumpAndSettle();
    expect(find.text('Trợ giúp: Thẻ Từ Vựng'), findsOneWidget);
    expect(find.textContaining('📚'), findsNothing);
    ChatService.instance.userIdProvider = () =>
        throw StateError('Simulated send failure');
    await tester.enterText(find.byType(TextField), '1 + 1');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(
      container.read(chatHistoryProvider).last.text,
      'Xin lỗi bạn, mạng đang hơi chập chờn. Bạn thử hỏi lại lần nữa nhé.',
    );
    expect(find.textContaining('🔄'), findsNothing);
    expect(tester.takeException(), isNull);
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
      expect(afterVocab.last.text, ChatService.topicChoiceReply);
      expect(afterVocab.last.attachedVocab, isNull);
      await tester.enterText(find.byType(TextField), 'Tiếng Anh');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(
        container.read(chatHistoryProvider).last.text,
        contains('Tiếng Anh cơ bản'),
      );
      await tester.enterText(
        find.byType(TextField),
        'con mèo tiếng anh là gì?',
      );
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      final confirmedVocab = container.read(chatHistoryProvider).last;
      expect(confirmedVocab.text.toLowerCase(), contains('cat'));
      expect(confirmedVocab.attachedVocab?.en.toLowerCase(), 'cat');
      expect(tester.takeException(), isNull);
    },
  );
}
