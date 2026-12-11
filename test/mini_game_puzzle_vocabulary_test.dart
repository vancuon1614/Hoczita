import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';
import 'package:hoczita_app/features/game/models/english_crossword_level.dart';
import 'package:hoczita_app/features/game/utils/english_crossword_generator.dart';
import 'package:hoczita_app/features/game/utils/wend_puzzle_generator.dart';
import 'package:hoczita_app/features/game/views/english_crossword_game_screen.dart';

void main() {
  test('Magic Words keeps early easy boards fresh by word length', () {
    final seen = <String>{};
    for (var i = 0; i < 10; i++) {
      final puzzle = WendPuzzleGenerator.generate();
      expect(puzzle.targetWords, hasLength(3));
      for (final word in puzzle.targetWords) {
        expect(seen.add(word), isTrue, reason: '$word appeared again');
        final path = puzzle.wordPaths[word]!;
        expect(
          path.map((cell) => puzzle.gridStr[cell.row][cell.col]).join(),
          word,
        );
      }
    }
  });

  test('Crossword keeps fresh words while it can build a full grid', () {
    final vocab = GameContent.defaultVocab
        .map((item) => WordClue(item.en.toUpperCase(), item.vi))
        .toList();
    final seen = <String>{};

    for (var i = 0; i < 5; i++) {
      final level = EnglishCrosswordGenerator.generate(
        difficulty: CrosswordDifficulty.hard,
        vocabPool: vocab,
      );
      expect(level.words, hasLength(14));
      for (final word in level.words) {
        expect(
          seen.add(word.word),
          isTrue,
          reason: '${word.word} appeared again',
        );
      }
    }
  });
}
