import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/xp_service.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';
import 'package:hoczita_app/features/learn/services/advanced_vocab_api_service.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:hoczita_app/features/learn/services/learning_progress_service.dart';
import 'package:hoczita_app/features/learn/services/scanned_document_service.dart';
import 'package:hoczita_app/features/learn/views/learning_dashboard_screen.dart';
import 'package:hoczita_app/features/learn/views/random_flashcard_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
  });

  group('BUG-L03 & BUG-L07: LearningProgressService daily math & refresh', () {
    test('resets daily correct count on a new day instead of accumulating', () {
      expect(
        LearningProgressService.computeDailyCorrectCount(
          previousCorrectCount: 20,
          lastPracticedDate: '2026-12-06',
          todayStr: '2026-12-07',
          incrementCorrect: 1,
        ),
        1,
      );
      expect(
        LearningProgressService.computeDailyCorrectCount(
          previousCorrectCount: 5,
          lastPracticedDate: '2026-12-07',
          todayStr: '2026-12-07',
          incrementCorrect: 1,
        ),
        6,
      );
    });

    test(
      'increments progressVersion and updates today math progress',
      () async {
        SupabaseService.instance.enableOfflineDemoMode();
        final before = LearningProgressService.instance.progressVersion.value;

        await LearningProgressService.instance.recordMathCorrect(
          subject: 'math_counting',
        );
        final progress = await LearningProgressService.instance
            .getMathTodayProgress();

        expect(
          LearningProgressService.instance.progressVersion.value,
          greaterThan(before),
        );
        expect(progress['count'], 1);
        expect(progress['percent'], 5);
      },
    );
  });

  group('BUG-L04: User-scoped cache isolation', () {
    test('uses user-scoped keys and ignores data from another account', () async {
      SharedPreferences.setMockInitialValues({
        'hoczita_user_xp_other_user': 999,
        'hoczita_user_level_other_user': 10,
        'hoczita_scanned_documents_cache_other_user':
            '[{"id":"doc_1","user_id":"other_user","title":"Secret","subject":"Anh","raw_text":"Hi","created_at":"2026-12-07T00:00:00Z"}]',
      });

      final currentXp = await XpService.instance.loadXp();
      final currentDocs = await ScannedDocumentService.instance.getDocuments();
      expect(currentXp.xp, 0);
      expect(currentDocs, isEmpty);

      await XpService.instance.addXp(40, reason: 'test_demo');
      await ScannedDocumentService.instance.saveDocument(
        title: 'Demo Doc',
        subject: 'Tiếng Anh',
        rawText: 'Apple Banana',
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('hoczita_user_xp'), isFalse);
      expect(prefs.getInt('hoczita_user_xp_demo'), greaterThanOrEqualTo(40));
      expect(prefs.containsKey('hoczita_scanned_documents_cache'), isFalse);
      expect(prefs.containsKey('hoczita_scanned_documents_cache_demo'), isTrue);
    });
  });

  group('BUG-L05: AdvancedVocabApiService CEFR levels', () {
    test('loads vocabulary with multiple distinct CEFR levels', () async {
      final items = await AdvancedVocabApiService.instance.fetchAdvancedVocab(
        forceRefresh: true,
      );
      final levels = items.map((e) => e.level).toSet();

      expect(items, isNotEmpty);
      expect(levels.contains('A1'), isTrue);
      expect(levels.contains('A2'), isTrue);
      expect(levels.contains('B1'), isTrue);
      expect(levels.contains('B2'), isTrue);
      expect(levels.length, greaterThanOrEqualTo(4));
    });
  });

  group('BUG-L06: Offline OCR ID validation & word extraction', () {
    test('rejects offline doc_ IDs as UUIDs and accepts real UUIDs', () {
      expect(ScannedDocumentService.isValidUuid('doc_1733551234567'), isFalse);
      expect(
        ScannedDocumentService.isValidUuid(
          '550e8400-e29b-41d4-a716-446655440000',
        ),
        isTrue,
      );
    });

    test(
      'extractCandidateWords deduplicates and strips numbers/punctuation',
      () {
        final words = CustomFlashcardService.instance.extractCandidateWords(
          'Apple, apple! 123 Banana? a Cat.',
        );
        expect(words, ['Apple', 'Banana', 'Cat']);
      },
    );

    test('saveFlashcards persists custom note and example locally', () async {
      final saved = await CustomFlashcardService.instance.saveFlashcards(
        documentId: 'doc_123',
        wordMeanings: {'Resilient': 'Kiên cường'},
        wordNotes: {'Resilient': 'Tính từ (adj), dùng cho người hoặc hệ thống'},
        wordExamples: {'Resilient': 'Children are very resilient.'},
      );

      expect(saved.length, 1);
      expect(saved.first.note, 'Tính từ (adj), dùng cho người hoặc hệ thống');
      expect(saved.first.example, 'Children are very resilient.');

      final reloaded = await CustomFlashcardService.instance
          .getFlashcardsByDocument('doc_123');
      expect(reloaded.length, 1);
      expect(reloaded.first.word, 'Resilient');
      expect(reloaded.first.meaning, 'Kiên cường');
      expect(
        reloaded.first.note,
        'Tính từ (adj), dùng cho người hoặc hệ thống',
      );
      expect(reloaded.first.example, 'Children are very resilient.');

      // Saving the same word again (case-insensitive) must be blocked as duplicate
      final dup = await CustomFlashcardService.instance.saveFlashcards(
        documentId: 'doc_123',
        wordMeanings: {'resilient': 'Trùng lặp'},
      );
      expect(dup, isEmpty);

      // Update card
      await CustomFlashcardService.instance.updateFlashcard(
        reloaded.first,
        word: 'Resilient',
        meaning: 'Bền bỉ',
        note: 'Cập nhật ghi chú',
        example: 'Updated example.',
      );
      final afterEdit = await CustomFlashcardService.instance
          .getFlashcardsByDocument('doc_123');
      expect(afterEdit.first.meaning, 'Bền bỉ');
      expect(afterEdit.first.note, 'Cập nhật ghi chú');

      // Delete card
      await CustomFlashcardService.instance.deleteFlashcard(afterEdit.first);
      final afterDelete = await CustomFlashcardService.instance
          .getFlashcardsByDocument('doc_123');
      expect(afterDelete, isEmpty);
    });
  });

  group('BUG-L01 & Animal duplicates: RandomFlashcardScreen', () {
    testWidgets('mounts without precacheImage initState exception', (
      tester,
    ) async {
      SupabaseService.instance.enableOfflineDemoMode();
      await tester.pumpWidget(const MaterialApp(home: RandomFlashcardScreen()));
      expect(tester.takeException(), isNull);
    });

    test(
      'animal topic deals all unique words without repeats in a full cycle',
      () {
        final animalPool = GameContent.allVocab
            .where((w) => w.category.toLowerCase() == 'animal')
            .toList();
        final deckQueue = <VocabItem>[];
        final drawn = <VocabItem>[];
        final rand = Random(42);

        RandomFlashcardScreen.drawNextCards(
          pool: animalPool,
          deckQueue: deckQueue,
          destination: drawn,
          count: animalPool.length,
          random: rand,
        );

        expect(drawn.length, animalPool.length);
        expect(drawn.map((e) => e.en).toSet().length, animalPool.length);

        // Draw next cycle and verify no back-to-back duplicate at boundary
        final lastOfFirstCycle = drawn.last.en;
        RandomFlashcardScreen.drawNextCards(
          pool: animalPool,
          deckQueue: deckQueue,
          destination: drawn,
          count: animalPool.length,
          random: rand,
        );
        expect(drawn[animalPool.length].en, isNot(lastOfFirstCycle));
      },
    );
  });

  group('BUG-L14: LearningDashboardScreen demo mode stats', () {
    testWidgets('shows demo game scores in Offline Demo Mode', (tester) async {
      SupabaseService.instance.enableOfflineDemoMode();

      await tester.pumpWidget(
        const MaterialApp(home: LearningDashboardScreen()),
      );
      await tester.pumpAndSettle();

      final scores = await SupabaseService.instance.getScores();
      final metric = find.byKey(const ValueKey('activity-metric-Lượt chơi Game'));
      await tester.ensureVisible(metric);
      expect(find.descendant(of: metric, matching: find.text('${scores.length}')), findsOneWidget);
      expect(find.descendant(of: metric, matching: find.text('Lượt chơi Game')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
