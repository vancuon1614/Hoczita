import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/models/custom_flashcard.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:hoczita_app/features/game/views/custom_ocr_game_hub_screen.dart';

void main() {
  final service = CustomFlashcardService.instance;
  final now = DateTime(2026, 12, 13, 10);
  final oldJson = <String, dynamic>{
    'id': 'card',
    'document_id': 'doc',
    'user_id': 'demo_student',
    'word': 'Apple',
    'meaning': 'Quả táo',
    'created_at': '2026-12-12',
  };
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'hoczita_custom_flashcards_cache_demo': jsonEncode([oldJson]),
    });
    SupabaseService.instance.enableOfflineDemoMode();
    for (final channel in [
      'flutter_tts',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channel), (_) async => null);
    }
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['playerId'];
          messenger.setMockMethodCallHandler(
            MethodChannel('xyz.luan/audioplayers/events/$id'),
            (_) async => null,
          );
        }
        return null;
      },
    );
  });
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'legacy cards are new and remembered reviews advance 1, 3, 7 days',
    () async {
      final old = CustomFlashcard.fromJson(oldJson);
      expect(old.masteryLevel, 0);
      expect(old.reviewCount, 0);
      expect(old.needsReview(now), isTrue);
      for (final entry in [(1, 1), (2, 3), (3, 7), (3, 7)]) {
        final card = await service.recordReviewResult(
          'card',
          remembered: true,
          now: now,
        );
        expect(card.masteryLevel, entry.$1);
        expect(card.nextReviewAt, now.add(Duration(days: entry.$2)));
      }
      final stored = (await service.getAllFlashcards()).single;
      expect(stored.reviewCount, 4);
      expect(stored.lastReviewedAt, now);
      expect(
        CustomFlashcard.fromJson(stored.toJson()).nextReviewAt,
        DateTime(2026, 12, 20, 10),
      );
    },
  );

  test(
    'forgotten cards return to level 1 and concurrent reviews persist',
    () async {
      await Future.wait([
        service.recordReviewResult('card', remembered: true, now: now),
        service.recordReviewResult('card', remembered: true, now: now),
      ]);
      final card = await service.recordReviewResult(
        'card',
        remembered: false,
        now: now,
      );
      expect(card.masteryLevel, 1);
      expect(card.reviewCount, 3);
      expect(card.nextReviewAt, DateTime(2026, 12, 13, 14));
      expect(card.needsReview(now), isTrue);
      expect(card.copyWith(word: 'Pear').reviewCount, 3);
    },
  );

  testWidgets('review controls appear after flipping a due card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: CustomOcrGameHubScreen(
          documentTitle: 'Unit 1',
          cards: [CustomFlashcard.fromJson(oldJson)],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('1. Ôn thẻ nhanh (Flashcard)'));
    await tester.pumpAndSettle();
    expect(find.text('Đã thuộc'), findsNothing);
    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Đã thuộc'));
    await tester.tap(find.text('Đã thuộc'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect((await service.getAllFlashcards()).single.reviewCount, 1);
    expect(tester.takeException(), isNull);
  });
}
