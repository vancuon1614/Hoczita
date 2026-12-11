import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/features/game/views/word_scramble_game_screen.dart';
import 'package:hoczita_app/features/game/views/common/mini_game_image.dart';
import 'package:hoczita_app/features/game/models/game_question.dart';
import 'package:hoczita_app/features/game/views/multiple_choice_game_screen.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';

void expectCenteredTileRows(WidgetTester tester) {
  final board = find
      .ancestor(of: find.text('YOUR ANSWER'), matching: find.byType(Container))
      .first;
  final boardRect = tester.getRect(board);
  final wraps = find.descendant(of: board, matching: find.byType(Wrap));
  expect(wraps, findsNWidgets(2));
  for (var row = 0; row < 2; row++) {
    final tiles = find.descendant(
      of: wraps.at(row),
      matching: find.byType(OutlinedButton),
    );
    final padding = tiles.evaluate().length >= 9 ? 10.0 : 16.0;
    final runs = <double, Rect>{};
    for (final element in tiles.evaluate()) {
      final rect = tester.getRect(find.byWidget(element.widget));
      expect(rect.left, greaterThanOrEqualTo(boardRect.left + padding));
      expect(rect.right, lessThanOrEqualTo(boardRect.right - padding));
      runs.update(
        rect.top,
        (bounds) => bounds.expandToInclude(rect),
        ifAbsent: () => rect,
      );
    }
    expect(runs, isNotEmpty);
    for (final bounds in runs.values) {
      expect(
        bounds.center.dx,
        closeTo(boardRect.center.dx, 0.5),
        reason: 'Tile row $row must be centered within the board',
      );
    }
  }
}

void main() {
  for (final size in [
    const Size(360, 640),
    const Size(360, 740),
    const Size(390, 844),
  ]) {
    testWidgets(
      'long words fit one row and all actions stay visible at $size',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final sound = TtsService.instance.isEnabledNotifier;
        final previous = sound.value;
        sound.value = false;
        addTearDown(() => sound.value = previous);
        final words = GameContent.defaultVocab
            .where((word) => RegExp(r'^[A-Za-z]{9,10}$').hasMatch(word.en))
            .toList();
        expect(words, isNotEmpty);
        await tester.runAsync(() async {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    padding: const EdgeInsets.only(top: 24, bottom: 16),
                  ),
                  child: WordScrambleGameScreen(customWords: words),
                ),
              ),
            ),
          );
          await rootBundle.loadString('assets/data/vocab_config.json');
        });
        await tester.pump();
        for (var question = 0; question < words.length; question++) {
          final tiles = find.descendant(
            of: find.byKey(const Key('word-scramble-letters')),
            matching: find.byType(OutlinedButton),
          );
          expect(tiles, findsNWidgets(words[question].en.length));
          final board = find
              .ancestor(
                of: find.text('YOUR ANSWER'),
                matching: find.byType(Container),
              )
              .first;
          final wraps = find.descendant(of: board, matching: find.byType(Wrap));
          for (var row = 0; row < 2; row++) {
            final buttons = find.descendant(
              of: wraps.at(row),
              matching: find.byType(OutlinedButton),
            );
            final top = tester.getTopLeft(buttons.first).dy;
            for (final element in buttons.evaluate()) {
              final rect = tester.getRect(find.byWidget(element.widget));
              expect(rect.top, closeTo(top, 0.1));
              expect(rect.height, 42);
              expect(rect.width, greaterThanOrEqualTo(27.5));
            }
          }
          expectCenteredTileRows(tester);
          for (final label in ['Hint', 'Reset', 'Submit']) {
            final button = find
                .ancestor(
                  of: find.text(label),
                  matching: find.byWidgetPredicate(
                    (w) => w is ButtonStyleButton,
                  ),
                )
                .first;
            final rect = tester.getRect(button);
            expect(rect.top, greaterThanOrEqualTo(24));
            expect(rect.bottom, lessThanOrEqualTo(size.height - 16));
          }
          await tester.tap(find.text('Hint'));
          await tester.pump();
          expect(tester.takeException(), isNull);
          if (question < words.length - 1) {
            for (var index = 0; index < words[question].en.length; index++) {
              await tester.tap(tiles.at(index));
              await tester.pump();
            }
            await tester.tap(find.text('Submit'));
            await tester.pump(const Duration(milliseconds: 300));
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('both tile rows are horizontally centered for short words', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = TtsService.instance.isEnabledNotifier;
    final previous = sound.value;
    sound.value = false;
    addTearDown(() => sound.value = previous);
    var checkedShortWord = false;
    for (
      var round = 0;
      round <= (GameContent.allVocab.length / 10).ceil();
      round++
    ) {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: WordScrambleGameScreen(
                customWords: GameContent.defaultVocab
                    .where((word) => word.en.length <= 5)
                    .take(10)
                    .toList(),
              ),
            ),
          ),
        );
        await rootBundle.loadString('assets/data/vocab_config.json');
      });
      await tester.pump();
      for (var question = 0; question < 9; question++) {
        final tiles = find.descendant(
          of: find.byKey(const Key('word-scramble-letters')),
          matching: find.byType(OutlinedButton),
        );
        final count = tiles.evaluate().length;
        if (count <= 5) {
          expectCenteredTileRows(tester);
          await tester.ensureVisible(tiles.first);
          await tester.tap(tiles.first);
          await tester.pump();
          expectCenteredTileRows(tester);
          checkedShortWord = true;
          break;
        }
        for (var index = 0; index < count; index++) {
          await tester.ensureVisible(tiles.at(index));
          await tester.tap(tiles.at(index));
          await tester.pump();
        }
        await tester.ensureVisible(find.text('Submit'));
        await tester.tap(find.text('Submit'));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pumpWidget(const SizedBox.shrink());
      if (checkedShortWord) break;
    }
    expect(checkedShortWord, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders an English picture clue and a playable compact board', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = TtsService.instance.isEnabledNotifier;
    final wasEnabled = sound.value;
    sound.value = false;
    addTearDown(() => sound.value = wasEnabled);
    await tester.runAsync(() async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: WordScrambleGameScreen())),
      );
      await rootBundle.loadString('assets/data/vocab_config.json');
    });
    await tester.pump();
    expect(tester.takeException(), isNull);

    for (final label in [
      'Word Scramble',
      'Question',
      'Time',
      'Score',
      'EXAMPLE SENTENCE',
      'YOUR ANSWER',
      'AVAILABLE LETTERS',
      'Hint',
      'Reset',
      'Submit',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    final card = tester.getRect(find.byKey(const Key('word-scramble-clue')));
    final image = tester.getRect(find.byKey(const Key('word-scramble-image')));
    final example = tester.getRect(find.text('EXAMPLE SENTENCE'));
    expect(card.width - image.width, inInclusiveRange(10, 20));
    expect(image.center.dx, closeTo(card.center.dx, 1));
    expect(image.bottom, lessThan(example.top));
    final artworkFinder = find
        .descendant(
          of: find.byKey(const Key('word-scramble-image')),
          matching: find.byType(MiniGameImage),
        )
        .first;
    final artwork = tester.getRect(artworkFinder);
    expect(artwork.left - image.left, closeTo(10, 0.1));
    expect(image.right - artwork.right, closeTo(10, 0.1));
    expect(tester.widget<MiniGameImage>(artworkFinder).source, isNotEmpty);
    final clueHeader = tester.getRect(find.byTooltip('Listen to the clue'));
    final clueText = tester.getRect(
      find.byKey(const Key('word-scramble-clue-text')),
    );
    expect(clueText.top - clueHeader.bottom, greaterThanOrEqualTo(6));
    expect(clueText.bottom, lessThan(image.top));
    expect(find.textContaining('_____'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final submit = find.ancestor(
      of: find.text('Submit'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    final letters = find.byKey(const Key('word-scramble-letters'));
    final tile = find.descendant(
      of: letters,
      matching: find.byType(OutlinedButton),
    );
    await tester.ensureVisible(tile.first);
    await tester.tap(tile.first);
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    await tester.ensureVisible(find.text('Reset'));
    await tester.tap(find.text('Reset'));
    await tester.pump();
    final count = tile.evaluate().length;
    for (var i = 0; i < count; i++) {
      final available = tile.at(i);
      await tester.ensureVisible(available);
      await tester.tap(available);
      await tester.pump();
    }
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('2 / 10'), findsOneWidget);

    // Count-up timer (ADR-08): ticks calmly without flashing red warning color
    final timeLabel = find.text('Time');
    final timeTile = find
        .ancestor(of: timeLabel, matching: find.byType(Container))
        .first;
    final normalBackground = tester.widget<Container>(timeTile).decoration;
    final normalLabelColor = tester.widget<Text>(timeLabel).style!.color;
    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<Container>(timeTile).decoration, normalBackground);
    expect(tester.widget<Text>(timeLabel).style!.color, normalLabelColor);
    expect(find.text('2 / 10'), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Picture Guess pauses time and answer controls until its image is ready',
    (tester) async {
      final sound = TtsService.instance.isEnabledNotifier;
      final previous = sound.value;
      sound.value = false;
      addTearDown(() => sound.value = previous);
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MultipleChoiceGameScreen(
              gameName: 'picture_guess',
              gameTitle: 'Picture Guess',
              questions: [
                GameQuestion(
                  prompt: 'Which English word matches this picture?',
                  visualAsset: 'https://example.invalid/Dog.jpg',
                  choices: ['Dog', 'Cat', 'Bird', 'Fish'],
                  correctAnswer: 'Dog',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('00:00'), findsOneWidget);
      final submit = find.byKey(const Key('picture-guess-submit-button'));
      await tester.tap(find.byKey(const Key('picture-guess-option-0')));
      await tester.pump();
      expect(tester.widget<ElevatedButton>(submit).onPressed, isNull);
      final picture = tester.widget<MiniGameImage>(find.byType(MiniGameImage));
      picture.onReadyChanged!(true);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('picture-guess-option-0')));
      await tester.pump();
      expect(tester.widget<ElevatedButton>(submit).onPressed, isNotNull);
      picture.onReadyChanged!(false);
      await tester.pump();
      expect(tester.widget<ElevatedButton>(submit).onPressed, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('long words keep tappable letter tiles at 360 pixels', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = TtsService.instance.isEnabledNotifier;
    final previous = sound.value;
    sound.value = false;
    addTearDown(() => sound.value = previous);
    var foundLongWord = false;
    // A full bag cycle reaches the bundled nine- and ten-letter words.
    for (
      var round = 0;
      round <= (GameContent.allVocab.length / 10).ceil();
      round++
    ) {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: WordScrambleGameScreen()),
          ),
        );
        await rootBundle.loadString('assets/data/vocab_config.json');
      });
      await tester.pump();
      for (var question = 0; question < 10; question++) {
        final tiles = find.descendant(
          of: find.byKey(const Key('word-scramble-letters')),
          matching: find.byType(OutlinedButton),
        );
        if (tiles.evaluate().length == 10) {
          foundLongWord = true;
          expectCenteredTileRows(tester);
          for (final element in tiles.evaluate()) {
            expect(
              tester.getSize(find.byWidget(element.widget)).width,
              greaterThanOrEqualTo(27.5),
            );
          }
          expect(tester.takeException(), isNull);
          break;
        }
        if (question < 9) {
          final count = tiles.evaluate().length;
          for (var i = 0; i < count; i++) {
            final available = tiles.at(i);
            await tester.ensureVisible(available);
            await tester.tap(available);
            await tester.pump();
          }
          final submit = find.ancestor(
            of: find.text('Submit'),
            matching: find.byWidgetPredicate(
              (widget) => widget is FilledButton,
            ),
          );
          await tester.ensureVisible(submit);
          await tester.tap(submit);
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      if (foundLongWord) break;
    }
    expect(foundLongWord, isTrue);
  });
}
