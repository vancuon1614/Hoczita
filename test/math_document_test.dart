import 'dart:convert';
import 'dart:async';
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
import 'package:hoczita_app/features/learn/services/math_evaluation_service.dart';
import 'package:hoczita_app/features/learn/models/math_evaluation.dart';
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

  testWidgets('local evaluation does not save or overwrite student work', (
    tester,
  ) async {
    final simple = ScannedDocument(
      id: 'simple',
      userId: 'demo_student',
      title: 'Phép cộng',
      subject: 'Toán học',
      rawText: '2 + 3 = ?',
      createdAt: DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(home: MathDocumentScreen(document: simple)),
    );
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('math-document-work'));
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    final evaluate = find.byKey(const Key('evaluate-math-work'));
    expect(tester.widget<FilledButton>(evaluate).onPressed, isNull);
    await tester.enterText(field, '4');
    await tester.pump();
    await tester.ensureVisible(evaluate);
    await tester.tap(evaluate);
    await tester.pumpAndSettle();
    expect(find.text('Cần xem lại'), findsOneWidget);
    expect(find.textContaining('Kiểm tra nhanh trên máy'), findsOneWidget);
    expect(await ScannedDocumentService.instance.getMathWork(simple), isEmpty);
    expect(tester.widget<TextField>(field).controller!.text, '4');
    await tester.enterText(field, '5');
    await tester.pump();
    expect(find.byKey(const Key('math-evaluation-result')), findsNothing);
    await tester.ensureVisible(evaluate);
    await tester.tap(evaluate);
    await tester.pumpAndSettle();
    expect(find.text('Đáp số đúng'), findsOneWidget);
  });

  for (final entry in {
    'offline': 'Bài này cần trợ lý AI.',
    'quota_exceeded': 'Bạn đã dùng hết lượt đánh giá AI hôm nay.',
    'unauthorized': 'Phiên đăng nhập đã hết hạn.',
    'service_unavailable': 'Chưa thể đánh giá bài làm.',
  }.entries) {
    testWidgets('evaluation error preserves work: ${entry.key}', (
      tester,
    ) async {
      final service = MathEvaluationService(
        userIdProvider: () => 'student',
        offlineProvider: () => false,
        remoteEvaluator: (_, _) async =>
            throw MathEvaluationException(entry.key),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MathDocumentScreen(
            document: document,
            evaluationService: service,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('math-document-work'));
      await tester.enterText(field, 'Em tính 6 × 3 = 18 bút.');
      await tester.pump();
      final evaluate = find.byKey(const Key('evaluate-math-work'));
      await tester.ensureVisible(evaluate);
      await tester.tap(evaluate);
      await tester.pumpAndSettle();
      expect(find.textContaining(entry.value), findsOneWidget);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'Em tính 6 × 3 = 18 bút.',
      );
      expect(tester.widget<FilledButton>(evaluate).onPressed, isNotNull);
    });
  }

  testWidgets(
    'pending evaluation prevents duplicate submission and stale edits',
    (tester) async {
      final pending = Completer<Map<String, dynamic>>();
      var calls = 0;
      final service = MathEvaluationService(
        userIdProvider: () => 'student',
        offlineProvider: () => false,
        remoteEvaluator: (_, _) {
          calls++;
          return pending.future;
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MathDocumentScreen(
            document: document,
            evaluationService: service,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('math-document-work'));
      await tester.enterText(field, 'Em tính 6 × 3 = 18 bút.');
      await tester.pump();
      final evaluate = find.byKey(const Key('evaluate-math-work'));
      await tester.ensureVisible(evaluate);
      await tester.tap(evaluate);
      await tester.pump();
      expect(tester.widget<FilledButton>(evaluate).onPressed, isNull);
      expect(tester.widget<TextField>(field).enabled, false);
      pending.complete({
        'status': 'uncertain',
        'isCorrect': null,
        'expectedAnswer': null,
        'feedback': 'Hãy kiểm tra lại đề được quét.',
        'hint': 'Đề có hai câu khác nhau.',
      });
      await tester.pumpAndSettle();
      expect(find.text('Cần kiểm tra thêm'), findsOneWidget);
      expect(find.textContaining('Nhận xét từ trợ lý AI'), findsOneWidget);
      expect(calls, 1);
    },
  );

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('assessment fits $size at text scale $scale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final service = MathEvaluationService(
          userIdProvider: () => 'student',
          offlineProvider: () => false,
          remoteEvaluator: (_, _) async => {
            'status': 'needs_review',
            'isCorrect': false,
            'expectedAnswer': '18 bút',
            'feedback': 'Hãy kiểm tra lại phép tính và đơn vị trong bài làm.',
            'hint': 'Mỗi hộp có 6 bút.',
          },
        );
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: MathDocumentScreen(
              document: document,
              evaluationService: service,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('math-document-work')),
          '6 + 3 = 9 bút',
        );
        await tester.pump();
        final button = find.byKey(const Key('evaluate-math-work'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('math-evaluation-result')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Cần xem lại'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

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
