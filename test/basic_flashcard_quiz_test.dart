import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flip_card/flip_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/core/services/vocab_sync_service.dart';
import 'package:hoczita_app/features/learn/services/learning_progress_service.dart';
import 'package:hoczita_app/features/learn/views/random_flashcard_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final progress = LearningProgressService.instance;
  setUpAll(() async {
    final fontPath = Platform.environment['LEARNING_PATH_FONT'];
    if (fontPath != null) {
      final bytes = await File(fontPath).readAsBytes();
      await (FontLoader(
        'Baloo2',
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
    SharedPreferences.setMockInitialValues({
      'hoczita_vocab_config_cache_v1': jsonEncode({
        'version': 1,
        'words': [
          for (var i = 0; i < 10; i++)
            {
              'en': 'Word$i',
              'vi': 'Từ $i',
              'category': 'quiz-test',
              'image_url': 'ImageFolder/hzt.png',
            },
        ],
      }),
    });
    await VocabSyncService.instance.init();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in [
      'flutter_tts',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(name),
        (_) async => null,
      );
    }
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['playerId'];
          messenger.setMockMethodCallHandler(
            MethodChannel('xyz.luan/audioplayers/events/$id'),
            (_) async => null,
          );
        }
        return null;
      },
    );
    TtsService.instance.isEnabledNotifier.value = false;
  });

  test(
    'incorrect quiz results demote previously learned words and persist',
    () async {
      await progress.recordBasicVocabLearned('Word0');
      await progress.recordBasicVocabQuizResults({
        'Word0': false,
        'Word1': true,
      });
      expect(await progress.getBasicVocabQuizResults(), {
        'word0': false,
        'word1': true,
      });
      expect((await progress.getEnglishBasicProgress())['count'], 1);
      await progress.recordBasicVocabQuizResults({'Word0': true});
      expect((await progress.getEnglishBasicProgress())['count'], 2);
    },
  );

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    testWidgets(
      'ten reviewed cards lead to quiz and wrong words remain unmastered at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: captureKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                fontFamily: Platform.environment['LEARNING_PATH_FONT'] != null
                    ? 'Baloo2'
                    : null,
              ),
              home: const RandomFlashcardScreen(selectedCategory: 'quiz-test'),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        final words = <String>[];
        for (var i = 0; i < 10; i++) {
          final flip = find.byKey(ValueKey('basic-flashcard-$i'));
          final card = tester.widget<FlipCard>(flip);
          final word = tester
              .widgetList<Text>(
                find.descendant(
                  of: find.byWidget(card.back, skipOffstage: false),
                  matching: find.byType(Text, skipOffstage: false),
                ),
              )
              .firstWhere((text) => text.data?.startsWith('Word') ?? false)
              .data!;
          words.add(word);
          if (i == 9) {
            expect(
              tester
                  .widget<IconButton>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is IconButton &&
                          widget.tooltip == 'Bắt đầu trắc nghiệm',
                    ),
                  )
                  .onPressed,
              isNull,
            );
          }
          await tester.tap(flip);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          if (i < 9) {
            await tester.tap(find.byTooltip('Thẻ tiếp'));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
          }
        }
        expect((await progress.getEnglishBasicProgress())['count'], 0);
        await tester.tap(find.byTooltip('Bắt đầu trắc nghiệm'));
        await tester.pump();
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          final choices = find.descendant(
            of: find.byKey(const Key('basic-quiz-options')),
            matching: find.byType(OutlinedButton),
          );
          for (var attempt = 0; attempt < 10; attempt++) {
            if (tester.widget<OutlinedButton>(choices.first).onPressed !=
                null) {
              break;
            }
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 16));
          }
          expect(
            tester.widget<OutlinedButton>(choices.first).onPressed,
            isNotNull,
          );
          final wrong = tester
              .widgetList<Text>(
                find.descendant(of: choices, matching: find.byType(Text)),
              )
              .map((text) => text.data!)
              .firstWhere((choice) => choice.length > 1 && choice != words[i]);
          if (i == 0) {
            expect(choices, findsNWidgets(4));
            expect(find.text('Score'), findsNothing);
            expect(find.text('Hint'), findsNothing);
            expect(find.byTooltip('Nghe yêu cầu'), findsOneWidget);
            final options = choices.evaluate().toList();
            expect(
              tester.getTopLeft(find.byWidget(options[0].widget)).dy,
              tester.getTopLeft(find.byWidget(options[1].widget)).dy,
            );
            await tester.ensureVisible(find.byWidget(options[3].widget));
            await tester.pump();
            expect(
              tester.getBottomRight(find.byWidget(options[3].widget)).dy,
              lessThan(
                tester.getTopLeft(find.byKey(const Key('basic-quiz-next'))).dy,
              ),
            );
            expect(
              tester
                  .getBottomRight(find.byKey(const Key('basic-quiz-next')))
                  .dy,
              lessThanOrEqualTo(size.height),
            );
            expect(
              tester
                  .widget<FilledButton>(
                    find.byKey(const Key('basic-quiz-next')),
                  )
                  .onPressed,
              isNull,
            );
            if (Platform.environment['CAPTURE_ENGLISH_QUIZ'] == '1') {
              await tester.runAsync(() async {
                final boundary =
                    captureKey.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary;
                final picture = await boundary.toImage(pixelRatio: 2);
                final data = await picture.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                await File(
                  'build/learning-path/english-quiz-${size.width.toInt()}.png',
                ).writeAsBytes(data!.buffer.asUint8List());
                picture.dispose();
              });
            }
            tester.platformDispatcher.textScaleFactorTestValue = 1.8;
            await tester.pump();
            expect(
              tester
                  .getBottomRight(find.byKey(const Key('basic-quiz-next')))
                  .dy,
              lessThanOrEqualTo(size.height),
            );
            expect(tester.takeException(), isNull);
            tester.platformDispatcher.clearTextScaleFactorTestValue();
            await tester.pump();
          }
          await tester.ensureVisible(find.text(wrong));
          await tester.tap(find.text(wrong));
          await tester.pump();
          await tester.ensureVisible(
            find.text(i == 9 ? 'Hoàn thành' : 'Câu tiếp theo'),
          );
          await tester.tap(find.text(i == 9 ? 'Hoàn thành' : 'Câu tiếp theo'));
          await tester.pump();
          if (i < 9) expect(find.text('Chưa thuộc'), findsNothing);
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('10 từ chưa thuộc'),
          findsOneWidget,
          reason: tester
              .widgetList<Text>(find.byType(Text))
              .map((text) => text.data)
              .join(' | '),
        );
        expect(
          (await progress.getBasicVocabQuizResults()).values,
          everyElement(isFalse),
        );
        expect((await progress.getEnglishBasicProgress())['count'], 0);
        await tester.scrollUntilVisible(find.text('Học 10 thẻ tiếp'), 300);
        await tester.tap(find.text('Học 10 thẻ tiếp'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const ValueKey('basic-flashcard-0')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Chưa thuộc'), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      },
    );
  }
}
