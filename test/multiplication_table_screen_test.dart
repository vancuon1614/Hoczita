import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/features/game/utils/multiplication_question_generator.dart';
import 'package:hoczita_app/features/game/views/multiplication_table_game_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var previousSound = true;
  var previousFontFetching = true;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    previousFontFetching = GoogleFonts.config.allowRuntimeFetching;
    GoogleFonts.config.allowRuntimeFetching = false;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in [
      'flutter_tts',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(name),
        (_) async => null,
      );
    }
    previousSound = TtsService.instance.isEnabled;
    TtsService.instance.isEnabledNotifier.value = false;
  });

  tearDown(() {
    TtsService.instance.isEnabledNotifier.value = previousSound;
    GoogleFonts.config.allowRuntimeFetching = previousFontFetching;
  });

  const labels = {
    MultiplicationLevel.easy: 'Cấp Độ Dễ',
    MultiplicationLevel.medium: 'Cấp Độ Vừa',
    MultiplicationLevel.hard: 'Toán Đố Thực Tế',
  };
  for (final level in MultiplicationLevel.values) {
    for (final size in [const Size(360, 640), const Size(390, 844)]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets(
          '${level.name} shows the complete question at $size, scale $scale',
          (tester) async {
            // Enter through the real difficulty picker, then exercise gameplay at
            // the target viewport. Lobby layout is outside this regression.
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(1000, 1600);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPhysicalSize);
            final semantics = tester.ensureSemantics();
            try {
              Widget app(double textScale) => ProviderScope(
                child: MaterialApp(
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      padding: const EdgeInsets.only(top: 24, bottom: 16),
                      textScaler: TextScaler.linear(textScale),
                    ),
                    child: child!,
                  ),
                  home: const MultiplicationTableGameScreen(),
                ),
              );
              await tester.pumpWidget(app(1));
              await tester.pumpAndSettle();
              final mode = find.text(labels[level]!);
              await tester.ensureVisible(mode);
              await tester.tap(mode);
              await tester.pump(const Duration(milliseconds: 350));
              tester.view.physicalSize = size;
              await tester.pumpWidget(app(scale));
              await tester.pump();

              String checkQuestion() {
                final question = find.byKey(
                  const Key('multiplication-question-text'),
                );
                expect(question, findsOneWidget);
                final text = tester.widget<Text>(question).data!;
                final board = find.byKey(const Key('multiplication-clue-card'));
                final boardRect = tester.getRect(board);
                final textRect = tester.getRect(question);
                expect(textRect.left, greaterThanOrEqualTo(boardRect.left));
                expect(textRect.height, greaterThanOrEqualTo(24));
                expect(
                  textRect.right,
                  lessThanOrEqualTo(boardRect.right + 0.01),
                );
                expect(tester.getSemantics(question).label, text);
                if (level == MultiplicationLevel.hard) {
                  expect(text, contains('Hỏi'));
                  expect(RegExp(r'\d').hasMatch(text), true);
                  expect(find.text('Giải bài toán sau:'), findsOneWidget);
                } else {
                  final pattern = level == MultiplicationLevel.easy
                      ? RegExp(r'^(\d+) × (\d+) = \?$')
                      : RegExp(r'^(\d+|\?) × (\d+|\?) = (\d+)$');
                  final match = pattern.firstMatch(text);
                  expect(
                    match,
                    isNotNull,
                    reason:
                        'Must display the formula, not its category heading.',
                  );
                  final int expected;
                  if (level == MultiplicationLevel.easy) {
                    expected =
                        int.parse(match!.group(1)!) *
                        int.parse(match.group(2)!);
                    expect(find.text('Tính kết quả:'), findsOneWidget);
                  } else {
                    expect(
                      [match!.group(1), match.group(2)].where((v) => v == '?'),
                      hasLength(1),
                    );
                    final known = int.parse(
                      match.group(1) == '?' ? match.group(2)! : match.group(1)!,
                    );
                    final product = int.parse(match.group(3)!);
                    expect(product % known, 0);
                    expected = product ~/ known;
                    expect(find.text('Tìm số thiếu:'), findsOneWidget);
                  }
                  final correctOptions = List.generate(
                    4,
                    (i) => find.descendant(
                      of: find.byKey(Key('multiplication-option-$i')),
                      matching: find.text('$expected'),
                    ),
                  ).where((finder) => finder.evaluate().isNotEmpty);
                  expect(correctOptions, hasLength(1));
                }
                expect(
                  find.byTooltip('Tắt âm thanh vòng chơi'),
                  findsOneWidget,
                );
                expect(tester.takeException(), isNull);
                return text;
              }

              final first = checkQuestion();
              final hint = find.widgetWithText(OutlinedButton, 'Gợi ý');
              await tester.ensureVisible(hint);
              await tester.tap(hint);
              await tester.pump();
              expect(
                checkQuestion(),
                first,
                reason: 'A hint must not replace the actual question.',
              );
              final answer = find.widgetWithText(ElevatedButton, 'Trả lời');
              await tester.ensureVisible(answer);
              await tester.tap(
                find.byKey(const Key('multiplication-option-0')),
              );
              await tester.pump();
              expect(
                tester.widget<ElevatedButton>(answer).onPressed,
                isNotNull,
              );
              final bounds = tester.getRect(answer);
              expect(bounds.bottom, lessThanOrEqualTo(size.height - 16 + 0.01));
              expect(bounds.left, greaterThanOrEqualTo(0));
              expect(bounds.right, lessThanOrEqualTo(size.width));
              // Unmount rather than completing the game: no score/EXP writes.
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              expect(tester.takeException(), isNull);
            } finally {
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              semantics.dispose();
            }
          },
        );
      }
    }
  }
}
