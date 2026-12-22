import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/learn/views/ocr_study_scanner_screen.dart';
import 'utils/ocr_test_driver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    for (final channel in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channel), (_) async => null);
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('google_mlkit_text_recognizer'),
          (_) async => null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_tts'),
          (_) async => null,
        );
  });

  testWidgets(
    'subject and save require scanned text and an explicit selection',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: OcrStudyScannerScreen()));
      await tester.pumpAndSettle();
      final subject = find.byType(DropdownButtonFormField<String>).first;
      expect(
        tester.widget<DropdownButtonFormField<String>>(subject).onChanged,
        isNull,
      );
      expect(find.text('Hãy chọn tài liệu phù hợp'), findsWidgets);
      await tester.enterText(find.byType(TextField).first, '2 × 4 = ?');
      await tester.pump();
      expect(
        tester.widget<DropdownButtonFormField<String>>(subject).onChanged,
        isNull,
      );
      await scanTestDocument(tester, '2 × 4 = ?');
      expect(
        tester.widget<DropdownButtonFormField<String>>(subject).onChanged,
        isNotNull,
      );
      final save = find.widgetWithText(
        ElevatedButton,
        'Lưu vào Kho Tài Liệu (+15 XP)',
      );
      expect(tester.widget<ElevatedButton>(save).onPressed, isNull);
      await tester.ensureVisible(subject);
      await tester.tap(subject);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toán học').last);
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(save).onPressed, isNotNull);
      expect(find.text('Giải thích với AI'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pump();
      expect(tester.widget<ElevatedButton>(save).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('an empty scan does not unlock subject selection', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: OcrStudyScannerScreen()));
    await tester.pumpAndSettle();
    await scanTestDocument(tester, '');
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byType(DropdownButtonFormField<String>).first,
          )
          .onChanged,
      isNull,
    );
  });
}
