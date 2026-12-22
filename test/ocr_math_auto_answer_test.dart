import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/models/scanned_document.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:hoczita_app/features/learn/services/scanned_document_service.dart';
import 'package:hoczita_app/features/learn/views/create_flashcards_from_doc_screen.dart';
import 'package:hoczita_app/features/learn/views/math_document_screen.dart';

void main() {
  final answers = <String, String>{
    '2 + 3': '5',
    '17 - 8 = ?': '9',
    '3 x 4': '12',
    '3 X 4': '12',
    '3 * 4': '12',
    '3 × 4 = …': '12',
    '12 ÷ 3': '4',
    '12 : 3 =': '4',
    '12 / 3 = ...': '4',
    '0 * 5': '0',
    '0 / 2': '0',
    '5 − 8': '-3',
    '-3 + 2': '-1',
    '6 / -2': '-3',
    '2 + 3 * 4': '14',
    '(2 + 3) × 4': '20',
    '24 / 3 / 2': '4',
    '8 - 3 - 2': '3',
    '2 ... 3': '<',
    '9 ? 4': '>',
    '5 … 5': '=',
    '-2 ? 0': '<',
    '2 + 3 ? 6': '<',
    '8 / 2 ... 4': '=',
    '  7 + 2 = ?  ': '9',
    '9223372036854775807 + 1': '9223372036854775808',
  };
  for (final entry in answers.entries) {
    test('suggests ${entry.value} for ${entry.key}', () {
      expect(CustomFlashcardService.suggestMathAnswer(entry.key), entry.value);
    });
  }

  for (final input in [
    '',
    '42',
    'Tính 2 + 3',
    '2 + 3\n4 + 5',
    '2,5 × 4',
    '2.5 + 1',
    '7 / 2',
    '7 / 2 * 2',
    '5 / 0',
    '0 / 0',
    '9 / (2 - 2)',
    '2 +',
    '(2 + 3',
    '2 ** 3',
    '2(3 + 4)',
    '1 2 + 3',
    '2 + 3 = 9',
    '1 ? 2 ? 3',
    '1 > 2',
    '3 apples + 2',
    'x + 3',
  ]) {
    test('leaves unsupported or ambiguous input blank: $input', () {
      expect(CustomFlashcardService.suggestMathAnswer(input), isNull);
    });
  }
  test('bounds OCR input size', () {
    expect(CustomFlashcardService.suggestMathAnswer('${'1' * 240}+1'), isNull);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
  });
  final doc = ScannedDocument(
    id: 'math-answer',
    userId: 'demo_student',
    title: 'Phép tính',
    subject: 'Toán học',
    rawText: '2 × 3 = ?',
    createdAt: DateTime(2026, 12, 15),
  );

  testWidgets(
    'existing Math route leaves work empty with a separate sample hint',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: CreateFlashcardsFromDocScreen(document: doc)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MathDocumentScreen), findsOneWidget);
      final input = find.byKey(const Key('math-document-work'));
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(await ScannedDocumentService.instance.getMathWork(doc), isEmpty);
      final hint = find.byKey(const Key('math-sample-hint'));
      await tester.ensureVisible(hint);
      await tester.tap(hint);
      await tester.pumpAndSettle();
      expect(find.textContaining('Đáp án tham khảo: 6.'), findsOneWidget);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      await tester.enterText(input, '2 × 3 = 6. Em đã kiểm tra đề.');
      await tester.pump();
      expect(
        tester.widget<TextField>(input).controller!.text,
        contains('Em đã kiểm tra'),
      );
    },
  );

  for (final work in ['Cách giải của em: 3 + 3 = 6', '  ']) {
    testWidgets('saved work is preserved exactly on reopening: $work', (
      tester,
    ) async {
      await ScannedDocumentService.instance.saveMathWork(doc, work);
      await tester.pumpWidget(
        MaterialApp(home: MathDocumentScreen(document: doc)),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('math-document-work')))
            .controller!
            .text,
        work,
      );
    });
  }
}
