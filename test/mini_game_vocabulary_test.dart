import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';

void main() {
  test(
    'Word Scramble finishes a vocabulary cycle mid-round without repeats',
    () {
      List<String> drawRound() => GameContent.getWordScrambleWords()
          .map((item) => item.en.trim().toUpperCase())
          .toList();

      final keys = <String>{};
      final playable = GameContent.allVocab
          .map((item) => item.en.trim().toUpperCase())
          .where((word) => RegExp(r'^[A-Z]{3,10}$').hasMatch(word) &&
              word.split('').toSet().length > 1)
          .toSet();
      List<String> previousRound = [];
      for (var round = 0; round < playable.length ~/ 10; round++) {
        previousRound = drawRound();
        expect(previousRound, hasLength(10));
        expect(previousRound.every(keys.add), isTrue);
      }
      expect(keys, everyElement(matches(RegExp(r'^[A-Z]{3,10}$'))));
      expect(keys.every((word) => word.split('').toSet().length > 1), isTrue);

      final remaining = playable.length % 10;
      final nextRound = drawRound();
      expect(nextRound.toSet(), hasLength(10));
      expect(nextRound.take(remaining).every(keys.add), isTrue);
      expect(nextRound.toSet().intersection(previousRound.toSet()), isEmpty);
    },
  );

  test('Flashcard and Picture Guess each cycle through their own pool', () {
    final prompts = <String>{};
    final answers = <String>{};
    for (var round = 0; round < 12; round++) {
      final flashcards = GameContent.getFlashcardQuestions();
      final pictures = GameContent.getPictureGuessQuestions();
      expect(flashcards, hasLength(10));
      expect(pictures, hasLength(10));
      expect(
        flashcards.every((question) => prompts.add(question.prompt)),
        isTrue,
      );
      expect(
        pictures.every((question) => answers.add(question.correctAnswer)),
        isTrue,
      );
    }
  });

  test('Memory Match draws all fresh pairs before starting a new cycle', () {
    final seen = <String>{};
    for (var round = 0; round < 15; round++) {
      final pairs = GameContent.getMemoryMatchPairs();
      expect(pairs, hasLength(8));
      expect(pairs.every((item) => seen.add(item.en)), isTrue);
    }
    expect(
      GameContent.getMemoryMatchPairs().map((item) => item.en).toSet(),
      hasLength(8),
    );
  });
}
