import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/models/custom_flashcard.dart';
import 'package:hoczita_app/features/learn/models/scanned_document.dart';
import 'package:hoczita_app/features/learn/views/create_flashcards_from_doc_screen.dart';
import 'package:hoczita_app/features/learn/views/ocr_study_scanner_screen.dart';
import 'package:hoczita_app/features/learn/views/scanned_document_detail_screen.dart';
import 'utils/ocr_test_driver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    for (final channelName in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
      'flutter_tts',
      'google_mlkit_text_recognizer',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channelName), (_) async {
            return null;
          });
    }
    SupabaseService.instance.enableOfflineDemoMode();
  });

  testWidgets(
    'OcrStudyScannerScreen save dialog closes cleanly without _dependents.isEmpty',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: OcrStudyScannerScreen()));
      await tester.pumpAndSettle();

      await scanTestDocument(tester, 'Apple Banana');
      final subject = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(subject);
      await tester.tap(subject);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tiếng Anh').last);
      await tester.pumpAndSettle();

      final saveBtn = find.text('Lưu vào Kho Tài Liệu (+15 XP)');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Lưu vào Kho Tài Liệu'), findsOneWidget);

      // Focus and edit title inside dialog, then close while focused
      final dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.tap(dialogFields.first);
      await tester.enterText(dialogFields.first, 'Bai hoc OCR');
      await tester.pump();

      await tester.tap(find.text('Lưu'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CreateFlashcardsFromDocScreen add-word dialog closes cleanly without _dependents.isEmpty',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final doc = ScannedDocument(
        id: 'doc_1',
        userId: 'demo',
        title: 'Unit 1',
        subject: 'Tiếng Anh',
        rawText: 'Apple Banana',
        createdAt: DateTime(2026, 12, 9),
      );

      await tester.pumpWidget(
        MaterialApp(home: CreateFlashcardsFromDocScreen(document: doc)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm từ'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm từ muốn học'), findsOneWidget);

      final dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogFields.first, 'Resilient');
      await tester.pump();

      await tester.tap(find.text('Thêm'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Resilient'), findsWidgets);
    },
  );

  testWidgets(
    'ScannedDocumentDetailScreen edit-card dialog closes cleanly without _dependents.isEmpty',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime(2026, 12, 9);
      final doc = ScannedDocument(
        id: 'doc_1',
        userId: 'demo',
        title: 'Unit 1',
        subject: 'Tiếng Anh',
        rawText: 'Apple Banana',
        createdAt: now,
      );
      final card = CustomFlashcard(
        id: 'c1',
        userId: 'demo',
        documentId: 'doc_1',
        word: 'Apple',
        meaning: 'Quả táo',
        createdAt: now,
      );
      SharedPreferences.setMockInitialValues({
        'hoczita_custom_flashcards_cache_demo': jsonEncode([card.toJson()]),
      });

      await tester.pumpWidget(
        MaterialApp(home: ScannedDocumentDetailScreen(document: doc)),
      );
      await tester.pumpAndSettle();

      final editBtn = find.byTooltip('Chỉnh sửa thẻ');
      await tester.ensureVisible(editBtn);
      await tester.tap(editBtn);
      await tester.pumpAndSettle();
      expect(find.text('Chỉnh sửa Flashcard'), findsOneWidget);

      final dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.tap(dialogFields.first);
      await tester.enterText(dialogFields.first, 'Apple Pie');
      await tester.pump();

      await tester.tap(find.text('Lưu'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );
}
