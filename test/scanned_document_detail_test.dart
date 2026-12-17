import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/models/scanned_document.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:hoczita_app/features/learn/views/scanned_document_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Mock the existing storage boundary without changing the service API.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

class _DelayedReviewStore extends InMemorySharedPreferencesStore {
  _DelayedReviewStore(super.data) : super.withData();
  final gate = Completer<void>();
  int reviewWrites = 0;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (key.endsWith('_srs')) {
      reviewWrites++;
      await gate.future;
    }
    return super.setValue(valueType, key, value);
  }
}

void main() {
  testWidgets(
    'reviewing one card keeps other cards active and saves each once',
    (tester) async {
      final rows = [
        for (final id in ['a', 'b'])
          {
            'id': id,
            'document_id': 'review-doc',
            'user_id': 'demo_student',
            'word': 'Word $id',
            'meaning': 'Nghĩa $id',
            'created_at': '2026-12-16',
          },
      ];
      final seed = {'hoczita_custom_flashcards_cache_demo': jsonEncode(rows)};
      SharedPreferences.setMockInitialValues(seed);
      final originalStore = SharedPreferencesStorePlatform.instance;
      final store = _DelayedReviewStore({
        for (final entry in seed.entries) 'flutter.${entry.key}': entry.value,
      });
      SharedPreferencesStorePlatform.instance = store;
      addTearDown(() {
        if (!store.gate.isCompleted) store.gate.complete();
        SharedPreferencesStorePlatform.instance = originalStore;
      });
      SupabaseService.instance.enableOfflineDemoMode();
      final document = ScannedDocument(
        id: 'review-doc',
        userId: 'demo_student',
        title: 'Review',
        subject: 'Tiếng Anh',
        rawText: 'Words',
        createdAt: DateTime(2026),
      );
      await tester.pumpWidget(
        MaterialApp(home: ScannedDocumentDetailScreen(document: document)),
      );
      await tester.pumpAndSettle();
      final knownA = find.widgetWithText(FilledButton, 'Đã thuộc').first;
      final knownB = find.widgetWithText(FilledButton, 'Đã thuộc').last;
      final againA = find.widgetWithText(OutlinedButton, 'Cần ôn lại').first;
      await tester.ensureVisible(knownA);
      await tester.tap(knownA);
      await tester.pump();
      expect(store.reviewWrites, 1);
      expect(tester.widget<FilledButton>(knownA).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(againA).onPressed, isNull);
      expect(tester.widget<FilledButton>(knownB).onPressed, isNotNull);
      await tester.ensureVisible(knownB);
      await tester.tap(knownB);
      await tester.pump();
      expect(tester.widget<FilledButton>(knownB).onPressed, isNull);
      store.gate.complete();
      await tester.pumpAndSettle();
      expect(store.reviewWrites, 2);
      expect(tester.widget<FilledButton>(knownA).onPressed, isNotNull);
      expect(tester.widget<FilledButton>(knownB).onPressed, isNotNull);
      final cards = await CustomFlashcardService.instance
          .getFlashcardsByDocument(document.id);
      expect(cards.map((card) => card.reviewCount), everyElement(1));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'flashcard deletion uses a primary confirmation and respects cancel and confirm',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      SupabaseService.instance.enableOfflineDemoMode();
      final document = ScannedDocument(
        id: 'delete-card-doc',
        userId: 'demo',
        title: 'Reading passage',
        subject: 'Tiếng Anh',
        rawText: 'hello',
        createdAt: DateTime(2026),
      );
      await CustomFlashcardService.instance.saveFlashcards(
        documentId: document.id,
        wordMeanings: {'hello': 'xin chào'},
      );
      await tester.pumpWidget(
        MaterialApp(home: ScannedDocumentDetailScreen(document: document)),
      );
      await tester.pumpAndSettle();
      final delete = find.byTooltip('Xóa thẻ');
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      expect(
        find.descendant(of: dialog, matching: find.byType(TextButton)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.byType(ElevatedButton)),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Huỷ'));
      await tester.pumpAndSettle();
      expect(
        (await CustomFlashcardService.instance.getFlashcardsByDocument(
          document.id,
        )).length,
        1,
      );
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Xác nhận'));
      await tester.pumpAndSettle();
      expect(
        await CustomFlashcardService.instance.getFlashcardsByDocument(
          document.id,
        ),
        isEmpty,
      );
    },
  );
  testWidgets('OCR preview and saved flashcards expand independently', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    final rawText = List.generate(20, (i) => 'OCR line ${i + 1}').join('\n');
    final document = ScannedDocument(
      id: 'doc_preview',
      userId: 'demo',
      title: 'Reading passage',
      subject: 'Tiếng Anh',
      rawText: rawText,
      createdAt: DateTime(2026, 12, 7),
    );
    await tester.runAsync(() async {
      await CustomFlashcardService.instance.saveFlashcards(
        documentId: document.id,
        wordMeanings: {for (var i = 1; i <= 12; i++) 'word $i': 'Từ $i'},
      );
    });

    await tester.pumpWidget(
      MaterialApp(home: ScannedDocumentDetailScreen(document: document)),
    );
    await tester.pumpAndSettle();

    final expandText = find.text('Xem toàn bộ văn bản');
    expect(expandText, findsOneWidget);
    final preview = find.byWidgetPredicate(
      (widget) => widget is Text && widget.data == rawText,
    );
    expect(tester.widget<Text>(preview).maxLines, 4);
    expect(find.byTooltip('Chỉnh sửa thẻ'), findsNWidgets(10));

    await tester.tap(expandText);
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) => widget is SelectableText && widget.data == rawText,
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Chỉnh sửa thẻ'), findsNWidgets(10));

    final expandCards = find.text('Xem thêm 2 thẻ');
    await tester.ensureVisible(expandCards);
    await tester.tap(expandCards);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Chỉnh sửa thẻ'), findsNWidgets(12));

    final collapseCards = find.text('Thu gọn danh sách thẻ');
    await tester.ensureVisible(collapseCards);
    await tester.tap(collapseCards);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Chỉnh sửa thẻ'), findsNWidgets(10));

    final collapseText = find.text('Thu gọn văn bản');
    await tester.ensureVisible(collapseText);
    await tester.tap(collapseText);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(preview).maxLines, 4);
  });
}
