import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/models/scanned_document.dart';
import 'package:hoczita_app/features/learn/views/create_flashcards_from_doc_screen.dart';
import 'package:hoczita_app/features/game/views/custom_ocr_game_hub_screen.dart';
import 'package:hoczita_app/features/learn/models/custom_flashcard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    for (final name in [
      'flutter_tts',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  });

  testWidgets('math flashcards keep expression and require a manual solution', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CreateFlashcardsFromDocScreen(
          document: ScannedDocument(
            id: 'math-test',
            userId: 'demo',
            title: 'Phép nhân',
            subject: 'Toán học',
            rawText: '2,5 × 4 = ?',
            createdAt: DateTime(2026),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2,5 × 4 = ?'), findsOneWidget);
    expect(find.text('Dịch nghĩa'), findsNothing);
    expect(find.text('Lời giải / Giải thích'), findsOneWidget);
    final save = find.text('Lưu 1 thẻ & Chơi Game (+10 XP)');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byType(CustomOcrGameHubScreen), findsNothing);
    expect(
      find.text('Hãy nhập lời giải hoặc giải thích cho từng nội dung đã chọn.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '10');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byType(CustomOcrGameHubScreen), findsOneWidget);
    expect(find.text('3. Sắp xếp chữ cái'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('science game hub offers matching without spelling a sentence', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CustomOcrGameHubScreen(
          documentTitle: 'Nước',
          subject: 'Khoa học',
          cards: [
            CustomFlashcard(
              id: 'science-card',
              documentId: 'science-doc',
              userId: 'demo',
              word: 'Nước sôi ở 100°C.',
              meaning: 'Ở áp suất khí quyển tiêu chuẩn.',
              createdAt: DateTime(2026),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2. Ghép cặp từ vựng'), findsOneWidget);
    expect(find.text('3. Sắp xếp chữ cái'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('math hub opens multiplication review using document content', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CustomOcrGameHubScreen(
          documentTitle: 'Phép nhân',
          subject: 'Toán học',
          cards: [
            CustomFlashcard(
              id: 'multiply',
              documentId: 'math',
              userId: 'demo',
              word: '3 × 7 = ?',
              meaning: '21',
              createdAt: DateTime(2026),
            ),
            CustomFlashcard(
              id: 'compare',
              documentId: 'math',
              userId: 'demo',
              word: '8 > 5',
              meaning: '8 lớn hơn 5',
              createdAt: DateTime(2026),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tính nhanh'), findsOneWidget);
    expect(find.text('So sánh'), findsOneWidget);
    expect(find.text('2. Ghép cặp từ vựng'), findsNothing);
    await tester.tap(find.text('Bảng cửu chương'));
    await tester.pumpAndSettle();
    expect(find.text('3 × 7 = ?'), findsOneWidget);
    expect(find.text('8 > 5'), findsNothing);
    expect(find.text('Nhấn để xem lời giải'), findsOneWidget);
    await tester.tap(find.text('3 × 7 = ?'));
    await tester.pumpAndSettle();
    expect(find.text('21'), findsOneWidget);
  });
  testWidgets(
    'long science content scrolls without overflowing a short screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: CustomOcrGameHubScreen(
            documentTitle: 'Khoa học',
            subject: 'Khoa học',
            cards: [
              CustomFlashcard(
                id: 'long-card',
                documentId: 'science-doc',
                userId: 'demo',
                word: List.filled(30, 'Ánh sáng giúp cây quang hợp.').join(' '),
                meaning: 'Cây sử dụng ánh sáng để tạo chất dinh dưỡng.',
                createdAt: DateTime(2026),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('1. Ôn thẻ nhanh (Flashcard)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
