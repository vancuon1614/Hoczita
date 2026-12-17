import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/theme/app_theme.dart';
import 'package:hoczita_app/features/learn/models/scanned_document.dart';
import 'package:hoczita_app/features/learn/services/scanned_document_service.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:hoczita_app/features/learn/views/learning_dashboard_screen.dart';
import 'package:hoczita_app/features/learn/views/math_document_screen.dart';
import 'package:hoczita_app/features/learn/views/scanned_document_detail_screen.dart';
import 'package:hoczita_app/features/learn/views/scanned_documents_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final path = Platform.environment['LEARNING_PATH_FONT'];
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    await (FontLoader(
      'Baloo2',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  final document = ScannedDocument(
    id: 'math-doc',
    userId: 'demo_student',
    title: 'Bài tập phép nhân',
    subject: 'Toán học',
    rawText: '2,5 × 4 = ?\nMột hộp có 6 bút. Ba hộp có bao nhiêu bút?',
    createdAt: DateTime(2026, 12, 15),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
  });

  testWidgets('math header icons stay white over the global dark icon theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          platform: TargetPlatform.android,
          appBarTheme: const AppBarTheme(
            iconTheme: IconThemeData(color: AppColors.textPrimary),
          ),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MathDocumentScreen(document: document),
                ),
              ),
              child: const Text('Mở Toán'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở Toán'));
    await tester.pumpAndSettle();
    expect(
      IconTheme.of(tester.element(find.byIcon(Icons.arrow_back))).color,
      AppColors.surface,
    );
    expect(
      IconTheme.of(
        tester.element(find.byIcon(Icons.delete_outline_rounded)),
      ).color,
      AppColors.surface,
    );
    await tester.tap(find.byTooltip('Xoá tài liệu'));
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
    expect(find.text('Bạn có chắc muốn xoá file này không?'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Xác nhận'), findsOneWidget);
    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MathDocumentScreen), findsNothing);
  });

  testWidgets('math document presents problem and work on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final capture = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: Platform.environment['LEARNING_PATH_FONT'] != null
                ? 'Baloo2'
                : null,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primary,
              primary: AppColors.primary,
            ),
          ),
          home: MathDocumentScreen(document: document),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đề bài'), findsOneWidget);
    expect(find.text('Bài làm của em'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final output = Platform.environment['MATH_DOCUMENT_CAPTURE'];
    if (output != null) {
      await tester.runAsync(() async {
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final picture = await boundary.toImage(pixelRatio: 2);
        final data = await picture.toByteData(format: ui.ImageByteFormat.png);
        await File(output).writeAsBytes(data!.buffer.asUint8List());
        picture.dispose();
      });
    }
  });

  testWidgets('library filters subjects and opens the math worksheet', (
    tester,
  ) async {
    final english = ScannedDocument(
      id: 'english-doc',
      userId: 'demo_student',
      title: 'Animals',
      subject: 'Tiếng Anh',
      rawText: 'cat dog',
      createdAt: document.createdAt,
    );
    SharedPreferences.setMockInitialValues({
      'hoczita_scanned_documents_cache_demo': jsonEncode([
        document.toJson(),
        english.toJson(),
      ]),
    });
    await tester.pumpWidget(const MaterialApp(home: ScannedDocumentsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Toán học'));
    await tester.pumpAndSettle();
    expect(find.text('Animals'), findsNothing);
    await tester.enterText(find.byType(TextField), 'phép nhân');
    await tester.pumpAndSettle();
    await tester.tap(find.text(document.title));
    await tester.pumpAndSettle();
    expect(find.byType(MathDocumentScreen), findsOneWidget);
    expect(find.text(document.rawText), findsOneWidget);
    expect(find.textContaining('Flashcard'), findsNothing);
  });

  testWidgets('legacy math cards do not keep prompting flashcard review', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'hoczita_scanned_documents_cache_demo': jsonEncode([document.toJson()]),
    });
    await CustomFlashcardService.instance.saveFlashcards(
      documentId: document.id,
      wordMeanings: {'2 × 4': '8'},
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LearningDashboardScreen(embedded: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ôn tập tài liệu OCR'), findsOneWidget);
    expect(
      (await CustomFlashcardService.instance.getFlashcardsByDocument(
        document.id,
      )).length,
      1,
    );
  });

  testWidgets('work survives reopening and stays isolated by document', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: ScannedDocumentDetailScreen(document: document)),
    );
    await tester.pumpAndSettle();
    final input = find.byKey(const Key('math-document-work'));
    const work = '2,5 × 4 = 10\n6 × 3 = 18\nĐáp số: 18 bút.';
    await tester.enterText(input, work);
    await tester.pump();
    final save = find.byKey(const Key('save-math-work'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(await ScannedDocumentService.instance.getMathWork(document), work);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(home: MathDocumentScreen(document: document)),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller!.text, work);
    final other = ScannedDocument(
      id: 'other',
      userId: document.userId,
      title: 'Khác',
      subject: 'Toán học',
      rawText: '1 + 1',
      createdAt: document.createdAt,
    );
    expect(await ScannedDocumentService.instance.getMathWork(other), isEmpty);
    await ScannedDocumentService.instance.deleteDocument(document);
    expect(
      await ScannedDocumentService.instance.getMathWork(document),
      isEmpty,
    );
  });

  testWidgets('back keeps unsaved work until discard is confirmed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MathDocumentScreen(document: document),
                ),
              ),
              child: const Text('Mở Toán'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở Toán'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bài đang viết');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Bài làm chưa lưu'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục viết'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Bài đang viết',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.byType(MathDocumentScreen), findsNothing);
    expect(
      await ScannedDocumentService.instance.getMathWork(document),
      isEmpty,
    );
  });

  for (final size in [
    const Size(360, 640),
    const Size(390, 844),
    const Size(640, 360),
    const Size(768, 1024),
  ]) {
    testWidgets(
      'math work stays reachable at $size with large text and keyboard',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
                viewInsets: const EdgeInsets.only(bottom: 220),
              ),
              child: child!,
            ),
            home: MathDocumentScreen(document: document),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '6 × 3 = 18');
        await tester.pump();
        final save = find.byKey(const Key('save-math-work'));
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomRight(save).dy,
          lessThanOrEqualTo(size.height - 220),
        );
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(
          await ScannedDocumentService.instance.getMathWork(document),
          '6 × 3 = 18',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
