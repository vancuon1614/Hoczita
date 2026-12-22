import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/xp_service.dart';
import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/features/game/views/custom_ocr_game_hub_screen.dart';
import 'package:hoczita_app/features/learn/models/custom_flashcard.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:hoczita_app/features/learn/views/widgets/custom_flashcard_image.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late File attachedImage;
  var previousSound = true;
  var previousFonts = true;
  setUpAll(() async {
    // Create the service's serial review queue outside individual fake clocks.
    CustomFlashcardService.instance.reviewVersion.value = 0;
    final directory = Directory('build/t69-review-fixtures');
    await directory.create(recursive: true);
    final recorder = ui.PictureRecorder();
    Canvas(
      recorder,
    ).drawRect(const Rect.fromLTWH(0, 0, 80, 40), Paint()..color = Colors.red);
    final picture = recorder.endRecording();
    final image = await picture.toImage(80, 40);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    attachedImage = await File(
      '${directory.path}/attached.png',
    ).writeAsBytes(data!.buffer.asUint8List(), flush: true);
    image.dispose();
    picture.dispose();
  });

  List<CustomFlashcard> sampleCards() {
    final now = DateTime(2026, 12, 11);
    return [
      CustomFlashcard(
        id: 'c1',
        userId: 'demo',
        documentId: 'doc_1',
        word: 'Apple',
        meaning: 'Quả táo',
        createdAt: now,
      ),
      CustomFlashcard(
        id: 'c2',
        userId: 'demo',
        documentId: 'doc_1',
        word: 'Banana',
        meaning: 'Quả chuối',
        createdAt: now,
      ),
      CustomFlashcard(
        id: 'c3',
        userId: 'demo',
        documentId: 'doc_1',
        word: 'Cherry',
        meaning: 'Quả anh đào',
        createdAt: now,
      ),
    ];
  }

  setUp(() async {
    previousFonts = GoogleFonts.config.allowRuntimeFetching;
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    for (final channelName in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
      'flutter_tts',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channelName), (_) async {
            return null;
          });
    }
    SupabaseService.instance.enableOfflineDemoMode();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final playerId = (call.arguments as Map?)?['playerId']?.toString();
          if (playerId != null) {
            messenger.setMockMethodCallHandler(
              MethodChannel('xyz.luan/audioplayers/events/$playerId'),
              (_) async => null,
            );
          }
        }
        return null;
      },
    );
    XpService.instance.notifier.value = const XpState(xp: 0, level: 1);
    previousSound = TtsService.instance.isEnabled;
    TtsService.instance.isEnabledNotifier.value = false;
  });
  tearDown(() {
    GoogleFonts.config.allowRuntimeFetching = previousFonts;
    TtsService.instance.isEnabledNotifier.value = previousSound;
  });

  Future<void> waitForAttachedImage(WidgetTester tester) async {
    await tester.runAsync(() async {
      final watch = Stopwatch()..start();
      while (!find
              .byType(RawImage)
              .evaluate()
              .any((element) => (element.widget as RawImage).image != null) &&
          watch.elapsed < const Duration(seconds: 5)) {
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
    await tester.pump();
    expect(
      find
          .byType(RawImage)
          .evaluate()
          .any((element) => (element.widget as RawImage).image != null),
      true,
    );
  }

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'review template fits $size at $scale with the actual attached illustration',
        (tester) async {
          tester.view.physicalSize = const Size(800, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final cards = sampleCards();
          cards[0] = cards[0].copyWith(localImagePath: attachedImage.path);
          cards[1] = cards[1].copyWith(
            meaning:
                'Một nghĩa rất dài cần xuống dòng và vẫn đọc được toàn bộ nội dung',
            note: 'Ghi chú dài. ' * 20,
            example: 'Ví dụ đầy đủ. ' * 15,
          );
          Widget app(double textScale) => MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 24, bottom: 16),
                textScaler: TextScaler.linear(textScale),
              ),
              child: child!,
            ),
            home: CustomOcrGameHubScreen(documentTitle: 'Unit 1', cards: cards),
          );
          await tester.pumpWidget(app(1));
          await tester.pumpAndSettle();
          await tester.tap(find.text('1. Ôn thẻ nhanh (Flashcard)'));
          await waitForAttachedImage(tester);
          tester.view.physicalSize = size;
          await tester.pumpWidget(app(scale));
          await waitForAttachedImage(tester);
          await tester.pumpAndSettle();
          expect(find.text('Ôn thẻ'), findsOneWidget);
          expect(
            tester
                .widget<Text>(
                  find.byKey(const Key('ocr-flashcard-progress-label')),
                )
                .data,
            '1/3',
          );
          final progress = tester.widget<Semantics>(
            find.byKey(const Key('ocr-flashcard-progress')),
          );
          expect(progress.properties.value, '33%');
          expect(
            find.descendant(
              of: find.byKey(const Key('ocr-flashcard-progress')),
              matching: find.byType(Container),
            ),
            findsNWidgets(cards.length),
          );
          expect(find.byType(CustomFlashcardImage), findsOneWidget);
          final imageWidget = tester.widget<Image>(find.byType(Image));
          expect(imageWidget.fit, BoxFit.contain);
          expect(
            ((imageWidget.image as ResizeImage).imageProvider as FileImage)
                .file
                .path,
            attachedImage.path,
          );

          final again = find.byKey(const Key('ocr-flashcard-review-again'));
          final remembered = find.byKey(const Key('ocr-flashcard-remembered'));
          final next = find.byKey(const Key('ocr-flashcard-next'));
          expect(tester.getSize(again), tester.getSize(remembered));
          for (final button in [again, remembered, next]) {
            final bounds = tester.getRect(button);
            expect(bounds.height, greaterThanOrEqualTo(48));
            expect(bounds.bottom, lessThanOrEqualTo(size.height - 16 + 0.01));
            expect(bounds.left, greaterThanOrEqualTo(16));
            expect(bounds.right, lessThanOrEqualTo(size.width - 16 + 0.01));
          }
          expect(tester.getSize(next).width, closeTo(size.width - 32, 0.01));
          final flip = find.byKey(const Key('ocr-flashcard-flip'));
          await tester.tap(flip);
          await tester.pump();
          expect(find.text('Quả táo'), findsOneWidget);
          await tester.tap(find.text('Nghe'));
          await tester.pump();
          expect(
            find.text('Quả táo'),
            findsOneWidget,
            reason: 'Pronouncing must not flip the card.',
          );
          await tester.tap(next);
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<Text>(
                  find.byKey(const Key('ocr-flashcard-progress-label')),
                )
                .data,
            '2/3',
          );
          expect(find.byType(CustomFlashcardImage), findsNothing);
          expect(find.text('Banana'), findsOneWidget);
          await tester.tap(flip);
          await tester.pump();
          expect(find.text(cards[1].meaning), findsOneWidget);
          expect(find.text('Ghi chú: ${cards[1].note}'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(next);
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<Text>(
                  find.byKey(const Key('ocr-flashcard-progress-label')),
                )
                .data,
            '3/3',
          );
          expect(find.text('Hoàn thành'), findsOneWidget);
          expect(
            XpService.instance.notifier.value.xp,
            0,
            reason: 'Moving between cards must not award XP.',
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }
  }

  testWidgets(
    'review actions preserve SRS state, content and attachment without advancing',
    (tester) async {
      final cards = sampleCards();
      cards[0] = cards[0].copyWith(localImagePath: attachedImage.path);
      SharedPreferences.setMockInitialValues({
        'hoczita_custom_flashcards_cache_demo': jsonEncode(
          cards.map((c) => c.toJson()).toList(),
        ),
      });
      await tester.pumpWidget(
        MaterialApp(
          home: CustomOcrGameHubScreen(documentTitle: 'Unit 1', cards: cards),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('1. Ôn thẻ nhanh (Flashcard)'));
      await waitForAttachedImage(tester);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('ocr-flashcard-remembered')));
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      var saved =
          (await CustomFlashcardService.instance.getFlashcardsByDocument(
            'doc_1',
          )).firstWhere((c) => c.id == 'c1');
      expect(saved.reviewCount, 1);
      expect(saved.nextReviewAt, isNotNull);
      expect(saved.word, 'Apple');
      expect(saved.localImagePath, attachedImage.path);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('ocr-flashcard-progress-label')))
            .data,
        '1/3',
      );
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('ocr-flashcard-review-again')));
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      saved = (await CustomFlashcardService.instance.getFlashcardsByDocument(
        'doc_1',
      )).firstWhere((c) => c.id == 'c1');
      expect(saved.reviewCount, 2);
      expect(
        saved.nextReviewAt!.difference(saved.lastReviewedAt!),
        const Duration(hours: 4),
      );
      expect(saved.localImagePath, attachedImage.path);
      expect(XpService.instance.notifier.value.xp, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Memory Match renders without crash, keeps meaning order across rebuilds, and awards +20 XP once',
    (WidgetTester tester) async {
      final cards = sampleCards();

      await tester.pumpWidget(
        MaterialApp(
          home: CustomOcrGameHubScreen(
            documentTitle: 'Unit 1',
            cards: cards,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('2. Ghép cặp từ vựng'));
      await tester.pumpAndSettle();

      expect(find.text('Ghép cặp (0/3)'), findsOneWidget);

      List<String> readMeaningOrder() {
        return tester
            .widgetList<OutlinedButton>(find.byType(OutlinedButton))
            .map((btn) => (btn.child as Text).data!)
            .toList();
      }

      final initialOrder = readMeaningOrder();
      expect(initialOrder, hasLength(3));

      // Selecting a word triggers setState/build; shuffled meanings must stay stable.
      await tester.tap(find.text('Apple'));
      await tester.pump();
      expect(readMeaningOrder(), equals(initialOrder));

      // Complete all matches.
      await tester.tap(find.text('Quả táo'));
      await tester.pump();
      await tester.tap(find.text('Banana'));
      await tester.pump();
      await tester.tap(find.text('Quả chuối'));
      await tester.pump();
      await tester.tap(find.text('Cherry'));
      await tester.pump();
      await tester.tap(find.text('Quả anh đào'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(XpService.instance.notifier.value.xp, 20);
    },
  );

  testWidgets(
    'Flashcard Speed Run double-tapping finish triggers completion and +20 XP only once',
    (WidgetTester tester) async {
      final cards = [sampleCards().first];

      await tester.pumpWidget(
        MaterialApp(
          home: CustomOcrGameHubScreen(documentTitle: 'Unit 1', cards: cards),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('1. Ôn thẻ nhanh (Flashcard)'));
      await tester.pumpAndSettle();

      final finishFinder = find.text('Hoàn thành');
      expect(finishFinder, findsOneWidget);

      // Rapid double-tap before the async XP call finishes.
      await tester.tap(finishFinder);
      await tester.tap(finishFinder, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(XpService.instance.notifier.value.xp, 20);
    },
  );
}
