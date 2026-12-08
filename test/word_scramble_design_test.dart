import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/features/game/views/word_scramble_game_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:hoczita_app/features/game/models/game_question.dart';
import 'package:hoczita_app/features/game/views/multiple_choice_game_screen.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';

void main() {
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
    final artworkFinder = find.descendant(
      of: find.byKey(const Key('word-scramble-image')),
      matching: find.byWidgetPredicate((widget) => widget is Image || widget is CachedNetworkImage),
    ).first;
    final artwork = tester.getRect(artworkFinder);
    expect(artwork.left - image.left, closeTo(10, 0.1));
    expect(image.right - artwork.right, closeTo(10, 0.1));
    final artworkWidget = tester.widget(artworkFinder);
    expect(artworkWidget is Image ? artworkWidget.fit : (artworkWidget as CachedNetworkImage).fit, BoxFit.contain);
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
    final tile = find.descendant(of: letters, matching: find.byType(OutlinedButton));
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
    final timeTile = find.ancestor(
      of: timeLabel,
      matching: find.byType(Container),
    ).first;
    final normalBackground = tester.widget<Container>(timeTile).decoration;
    final normalLabelColor = tester.widget<Text>(timeLabel).style!.color;
    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<Container>(timeTile).decoration, normalBackground);
    expect(tester.widget<Text>(timeLabel).style!.color, normalLabelColor);
    expect(find.text('2 / 10'), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Picture Guess has a playable picture clue when an image fails', (tester) async {
    final sound = TtsService.instance.isEnabledNotifier;
    final previous = sound.value;
    sound.value = false;
    addTearDown(() => sound.value = previous);
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(home: MultipleChoiceGameScreen(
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
      )),
    ));
    final picture = tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage));
    final fallback = picture.errorWidget!(
      tester.element(find.byType(CachedNetworkImage)), picture.imageUrl, Exception('offline'),
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: fallback)));
    expect(find.text('🐶'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('long words keep tappable letter tiles at 360 pixels', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = TtsService.instance.isEnabledNotifier;
    final previous = sound.value;
    sound.value = false;
    addTearDown(() => sound.value = previous);
    var foundLongWord = false;
    // A full bag cycle reaches the bundled nine- and ten-letter words.
    for (var round = 0; round <= (GameContent.allVocab.length / 10).ceil(); round++) {
      await tester.runAsync(() async {
        await tester.pumpWidget(const ProviderScope(
          child: MaterialApp(home: WordScrambleGameScreen()),
        ));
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
          for (final element in tiles.evaluate()) {
            expect(tester.getSize(find.byWidget(element.widget)).width, greaterThanOrEqualTo(32));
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
            matching: find.byWidgetPredicate((widget) => widget is FilledButton),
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
