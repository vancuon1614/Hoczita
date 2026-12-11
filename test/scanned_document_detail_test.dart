import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/models/scanned_document.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:hoczita_app/features/learn/views/scanned_document_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
