import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/game/utils/game_rating_logic.dart';

void main() {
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

      final multEasy = QuestionGameScoringConfig.forGame('multiplication_table', level: '1');
      expect(multEasy.pointsPerCorrect, 3);
      expect(multEasy.maxSpeedBonus, 5);
      expect(multEasy.parTimeSeconds, 50);
      expect(multEasy.maxTotalScore, 35);

      final multMed = QuestionGameScoringConfig.forGame('multiplication_table', level: '2');
      expect(multMed.pointsPerCorrect, 4);
      expect(multMed.maxSpeedBonus, 8);
      expect(multMed.parTimeSeconds, 65);
      expect(multMed.maxTotalScore, 48);

      final multHard = QuestionGameScoringConfig.forGame('multiplication_table', level: '3');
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
    test('awards speed bonus when correctCount >= 6 and elapsed <= parTime', () {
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
    });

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

    test('star thresholds follow 3/2/1/0 rules including 1.2x parTime for 3 stars', () {
      final config = QuestionGameScoringConfig.forGame('picture_guess'); // par = 60, 1.2*par = 72

      // 9/10 within 72s -> 3 stars
      expect(
        calculateQuestionGameResult(config: config, correctCount: 9, elapsedSeconds: 72).stars,
        3,
      );
      // 9/10 slower than 72s -> 2 stars
      expect(
        calculateQuestionGameResult(config: config, correctCount: 9, elapsedSeconds: 73).stars,
        2,
      );
      // 7/10 -> 2 stars
      expect(
        calculateQuestionGameResult(config: config, correctCount: 7, elapsedSeconds: 200).stars,
        2,
      );
      // 4/10 -> 1 star
      expect(
        calculateQuestionGameResult(config: config, correctCount: 4, elapsedSeconds: 200).stars,
        1,
      );
      // 3/10 -> 0 stars
      expect(
        calculateQuestionGameResult(config: config, correctCount: 3, elapsedSeconds: 20).stars,
        0,
      );
    });

    test('autoEndedByIdle zeroes speedBonus, caps duration at 600s, and prevents 3 stars', () {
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
    });
  });
}
