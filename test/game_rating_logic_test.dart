import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/game/utils/game_rating_logic.dart';

void main() {
  group('resolveWendStarRating', () {
    for (final item in [
      (wrong: 0, hints: 0, stars: 3),
      (wrong: 1, hints: 0, stars: 3),
      (wrong: 2, hints: 0, stars: 2),
      (wrong: 4, hints: 0, stars: 2),
      (wrong: 0, hints: 1, stars: 2),
      (wrong: 4, hints: 1, stars: 2),
      (wrong: 5, hints: 0, stars: 1),
      (wrong: 100, hints: 0, stars: 1),
      (wrong: 5, hints: 1, stars: 1),
      (wrong: 0, hints: 2, stars: 1),
      (wrong: 1, hints: 10, stars: 1),
      (wrong: 100, hints: 10, stars: 1),
    ]) {
      test('${item.wrong} wrong, ${item.hints} hints -> ${item.stars}', () {
        expect(resolveWendStarRating(item.wrong, item.hints), item.stars);
      });
    }
  });

  group('resolveZipStarRating', () {
    const par = Duration(seconds: 100);
    for (final item in [
      (seconds: 0, hints: 0, stars: 3),
      (seconds: 100, hints: 0, stars: 3),
      (seconds: 101, hints: 0, stars: 2),
      (seconds: 150, hints: 0, stars: 2),
      (seconds: 151, hints: 0, stars: 1),
      (seconds: 100, hints: 1, stars: 2),
      (seconds: 150, hints: 1, stars: 1),
      (seconds: 151, hints: 9, stars: 1),
      (seconds: 100, hints: 9, stars: 2),
    ]) {
      test('${item.seconds}s, ${item.hints} hints -> ${item.stars}', () {
        expect(
          resolveZipStarRating(
            Duration(seconds: item.seconds),
            par,
            item.hints,
          ),
          item.stars,
        );
      });
    }
  });

  group('resolveMemoryMatchStarRating', () {
    for (final item in [
      (pairs: 8, wrong: 0, stars: 3),
      (pairs: 8, wrong: 4, stars: 3),
      (pairs: 8, wrong: 5, stars: 2),
      (pairs: 8, wrong: 10, stars: 2),
      (pairs: 8, wrong: 11, stars: 1),
      (pairs: 8, wrong: 100, stars: 1),
      (pairs: 3, wrong: 1, stars: 3),
      (pairs: 3, wrong: 2, stars: 2),
      (pairs: 3, wrong: 3, stars: 2),
      (pairs: 3, wrong: 4, stars: 1),
      (pairs: 1, wrong: 0, stars: 3),
      (pairs: 1, wrong: 1, stars: 2),
      (pairs: 1, wrong: 2, stars: 1),
      (pairs: 0, wrong: 0, stars: 1),
    ]) {
      test('${item.pairs} pairs, ${item.wrong} mistakes -> ${item.stars}', () {
        expect(
          resolveMemoryMatchStarRating(
            pairCount: item.pairs,
            wrongFlips: item.wrong,
          ),
          item.stars,
        );
      });
    }
  });

  group('single game badge uses the highest independent star result', () {
    test('one perfect mode is three stars, not one completed mode', () {
      expect(
        resolveGameModeStarRating({'magic_words_easy': 3}, 'magic_words'),
        3,
      );
    });
    test('partial ratings and the base game key are retained', () {
      expect(
        resolveGameModeStarRating({
          'english_crossword_easy': 2,
          'english_crossword_medium': 1,
        }, 'english_crossword'),
        2,
      );
      expect(
        resolveGameModeStarRating({
          'english_crossword': 3,
          'english_crossword_easy': 1,
        }, 'english_crossword'),
        3,
      );
    });
    test('all perfect modes remain a maximum of three stars', () {
      expect(
        resolveGameModeStarRating({
          'math_crossword_easy': 3,
          'math_crossword_medium': 3,
          'math_crossword_hard': 3,
        }, 'math_crossword'),
        3,
      );
    });
    test(
      'math operations and multiplication do not share M02 or each other',
      () {
        final results = {'M02': 3, 'math_ops': 2, 'multiplication_table': 1};
        expect(resolveGameModeStarRating(results, 'math_ops'), 2);
        expect(resolveGameModeStarRating(results, 'multiplication_table'), 1);
        expect(
          results['M02'],
          3,
          reason: 'Legacy entries must not be changed or deleted.',
        );
        expect(
          resolveGameModeStarRating({
            'M02': 3,
            'math_ops': 3,
          }, 'multiplication_table'),
          0,
        );
        expect(
          resolveGameModeStarRating({
            'M02': 3,
            'multiplication_table': 3,
          }, 'math_ops'),
          0,
        );
      },
    );
    test(
      'multiplication modes aggregate without accepting unrelated prefixes',
      () {
        expect(
          resolveGameModeStarRating({
            'multiplication_table_easy': 1,
            'multiplication_table_hard': 2,
            'multiplication_tableau': 3,
          }, 'multiplication_table'),
          2,
        );
      },
    );
    test('medium sudoku never borrows easy or M05 stars', () {
      expect(
        resolveGameModeStarRating({
          'sudoku_easy': 3,
          'M05': 3,
        }, 'sudoku_medium'),
        0,
      );
      expect(
        resolveGameModeStarRating({
          'sudoku_easy': 3,
          'M05': 3,
          'sudoku_medium': 1,
        }, 'sudoku_medium'),
        1,
      );
    });
    test(
      'an empty history is zero, and invalid ratings stay within badge bounds',
      () {
        expect(resolveGameModeStarRating({}, 'memory_match'), 0);
        expect(
          resolveGameModeStarRating({'memory_match': -1}, 'memory_match'),
          0,
        );
        expect(
          resolveGameModeStarRating({'memory_match': 9}, 'memory_match'),
          3,
        );
      },
    );
  });

  group('QuestionGameScoringConfig.forGame (ADR-08)', () {
    test('returns expected anti-inflation configs for all supported games', () {
      final counting = QuestionGameScoringConfig.forGame('counting');
      expect(counting.pointsPerCorrect, 3);
      expect(counting.maxSpeedBonus, 5);
      expect(counting.parTimeSeconds, 45);
      expect(counting.maxTotalScore, 35);

      final flashcard = QuestionGameScoringConfig.forGame('flashcard_speed');
      expect(flashcard.maxTotalScore, 35);

      final pictureGuess = QuestionGameScoringConfig.forGame('picture_guess');
      expect(pictureGuess.pointsPerCorrect, 4);
      expect(pictureGuess.maxSpeedBonus, 8);
      expect(pictureGuess.parTimeSeconds, 60);
      expect(pictureGuess.maxTotalScore, 48);

      final comparison = QuestionGameScoringConfig.forGame('comparison');
      expect(comparison.maxTotalScore, 48);

      final mathOps = QuestionGameScoringConfig.forGame('math_ops');
      expect(mathOps.maxTotalScore, 48);

      final multEasy = QuestionGameScoringConfig.forGame(
        'multiplication_table',
        level: '1',
      );
      expect(multEasy.pointsPerCorrect, 3);
      expect(multEasy.maxSpeedBonus, 5);
      expect(multEasy.parTimeSeconds, 50);
      expect(multEasy.maxTotalScore, 35);

      final multMed = QuestionGameScoringConfig.forGame(
        'multiplication_table',
        level: '2',
      );
      expect(multMed.pointsPerCorrect, 4);
      expect(multMed.maxSpeedBonus, 8);
      expect(multMed.parTimeSeconds, 65);
      expect(multMed.maxTotalScore, 48);

      final multHard = QuestionGameScoringConfig.forGame(
        'multiplication_table',
        level: '3',
      );
      expect(multHard.pointsPerCorrect, 5);
      expect(multHard.maxSpeedBonus, 10);
      expect(multHard.parTimeSeconds, 80);
      expect(multHard.maxTotalScore, 60);

      final scramble = QuestionGameScoringConfig.forGame('word_scramble');
      expect(scramble.pointsPerCorrect, 5);
      expect(scramble.maxSpeedBonus, 10);
      expect(scramble.parTimeSeconds, 90);
      expect(scramble.maxTotalScore, 60);
    });
  });

  group('calculateQuestionGameResult (ADR-08)', () {
    test(
      'awards speed bonus when correctCount >= 6 and elapsed <= parTime',
      () {
        final config = QuestionGameScoringConfig.forGame('picture_guess');
        final result = calculateQuestionGameResult(
          config: config,
          correctCount: 10,
          elapsedSeconds: 30,
        );
        expect(result.baseScore, 40);
        expect(result.speedBonus, 4); // round(8 * (60-30)/60) = 4
        expect(result.totalScore, 44);
        expect(result.stars, 3);
        expect(result.clampedDurationSeconds, 30);
      },
    );

    test('caps totalScore at maxTotalScore even at elapsedSeconds = 0', () {
      final config = QuestionGameScoringConfig.forGame('word_scramble');
      final result = calculateQuestionGameResult(
        config: config,
        correctCount: 10,
        elapsedSeconds: 0,
      );
      expect(result.baseScore, 50);
      expect(result.speedBonus, 10);
      expect(result.totalScore, 60);
      expect(result.stars, 3);
    });

    test('gives zero speedBonus when correctCount < 6', () {
      final config = QuestionGameScoringConfig.forGame('picture_guess');
      final result = calculateQuestionGameResult(
        config: config,
        correctCount: 5,
        elapsedSeconds: 10,
      );
      expect(result.baseScore, 20);
      expect(result.speedBonus, 0);
      expect(result.totalScore, 20);
      expect(result.stars, 1);
    });

    test(
      'star thresholds follow 3/2/1/0 rules including 1.2x parTime for 3 stars',
      () {
        final config = QuestionGameScoringConfig.forGame(
          'picture_guess',
        ); // par = 60, 1.2*par = 72

        // 9/10 within 72s -> 3 stars
        expect(
          calculateQuestionGameResult(
            config: config,
            correctCount: 9,
            elapsedSeconds: 72,
          ).stars,
          3,
        );
        // 9/10 slower than 72s -> 2 stars
        expect(
          calculateQuestionGameResult(
            config: config,
            correctCount: 9,
            elapsedSeconds: 73,
          ).stars,
          2,
        );
        // 7/10 -> 2 stars
        expect(
          calculateQuestionGameResult(
            config: config,
            correctCount: 7,
            elapsedSeconds: 200,
          ).stars,
          2,
        );
        // 4/10 -> 1 star
        expect(
          calculateQuestionGameResult(
            config: config,
            correctCount: 4,
            elapsedSeconds: 200,
          ).stars,
          1,
        );
        // 3/10 -> 0 stars
        expect(
          calculateQuestionGameResult(
            config: config,
            correctCount: 3,
            elapsedSeconds: 20,
          ).stars,
          0,
        );
      },
    );

    test(
      'autoEndedByIdle zeroes speedBonus, caps duration at 600s, and prevents 3 stars',
      () {
        final config = QuestionGameScoringConfig.forGame('word_scramble');
        final result = calculateQuestionGameResult(
          config: config,
          correctCount: 9,
          elapsedSeconds: 750,
          autoEndedByIdle: true,
        );
        expect(result.baseScore, 45);
        expect(result.speedBonus, 0);
        expect(result.totalScore, 45);
        expect(result.stars, 2);
        expect(result.clampedDurationSeconds, kMiniGameIdleTimeoutSeconds);
      },
    );
  });
}
