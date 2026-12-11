import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/xp_service.dart';
import 'package:hoczita_app/features/game/views/custom_ocr_game_hub_screen.dart';
import 'package:hoczita_app/features/learn/models/custom_flashcard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<CustomFlashcard> sampleCards() {
    final now = DateTime(2026, 12, 11);
    return [
      CustomFlashcard(
        id: 'c1',
        userId: 'demo',
        documentId: 'doc_1',
        word: 'Apple',
        meaning: 'Quả táo',
        createdAt: now,
      ),
      CustomFlashcard(
        id: 'c2',
        userId: 'demo',
        documentId: 'doc_1',
        word: 'Banana',
        meaning: 'Quả chuối',
        createdAt: now,
      ),
      CustomFlashcard(
        id: 'c3',
        userId: 'demo',
        documentId: 'doc_1',
        word: 'Cherry',
        meaning: 'Quả anh đào',
        createdAt: now,
      ),
    ];
  }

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
    SupabaseService.instance.enableOfflineDemoMode();
    XpService.instance.notifier.value = const XpState(xp: 0, level: 1);
  });

  testWidgets(
    'Memory Match renders without crash, keeps meaning order across rebuilds, and awards +20 XP once',
    (WidgetTester tester) async {
      final cards = sampleCards();

      await tester.pumpWidget(
        MaterialApp(
          home: CustomOcrGameHubScreen(
            documentTitle: 'Unit 1',
            cards: cards,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('2. Ghép cặp từ vựng'));
      await tester.pumpAndSettle();

      expect(find.text('Ghép cặp (0/3)'), findsOneWidget);

      List<String> readMeaningOrder() {
        return tester
            .widgetList<OutlinedButton>(find.byType(OutlinedButton))
            .map((btn) => (btn.child as Text).data!)
            .toList();
      }

      final initialOrder = readMeaningOrder();
      expect(initialOrder, hasLength(3));

      // Selecting a word triggers setState/build; shuffled meanings must stay stable.
      await tester.tap(find.text('Apple'));
      await tester.pump();
      expect(readMeaningOrder(), equals(initialOrder));

      // Complete all matches.
      await tester.tap(find.text('Quả táo'));
      await tester.pump();
      await tester.tap(find.text('Banana'));
      await tester.pump();
      await tester.tap(find.text('Quả chuối'));
      await tester.pump();
      await tester.tap(find.text('Cherry'));
      await tester.pump();
      await tester.tap(find.text('Quả anh đào'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(XpService.instance.notifier.value.xp, 20);
    },
  );

  testWidgets(
    'Flashcard Speed Run double-tapping finish triggers completion and +20 XP only once',
    (WidgetTester tester) async {
      final cards = [sampleCards().first];

      await tester.pumpWidget(
        MaterialApp(
          home: CustomOcrGameHubScreen(
            documentTitle: 'Unit 1',
            cards: cards,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('1. Ôn thẻ nhanh (Flashcard)'));
      await tester.pumpAndSettle();

      final finishFinder = find.text('Hoàn thành');
      expect(finishFinder, findsOneWidget);

      // Rapid double-tap before the async XP call finishes.
      await tester.tap(finishFinder);
      await tester.tap(finishFinder, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(XpService.instance.notifier.value.xp, 20);
    },
  );
}
