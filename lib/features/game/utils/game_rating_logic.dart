enum GameType { zip, wend }

class ZipStarThresholds {
  static const double parTimeMultiplier3Star = 1.0;
  static const double parTimeMultiplier2Star = 1.5;
  static const int maxHintFor3Star = 0;
}

class WendStarThresholds {
  static const int maxWrongFor3Star = 1;
  static const int maxHintFor3Star = 0;
  static const int maxWrongFor2Star = 4;
  static const int maxHintFor2Star = 1;
}

int resolveZipStarRating(
  Duration elapsedTime,
  Duration parTime,
  int hintUsedCount,
) {
  int stars = 1;
  if (elapsedTime <= parTime * ZipStarThresholds.parTimeMultiplier3Star) {
    stars = 3;
  } else if (elapsedTime <=
      parTime * ZipStarThresholds.parTimeMultiplier2Star) {
    stars = 2;
  }

  if (hintUsedCount > ZipStarThresholds.maxHintFor3Star) {
    stars = (stars - 1).clamp(1, 3);
  }

  return stars;
}

int resolveWendStarRating(int wrongAttempts, int hintUsedCount) {
  if (wrongAttempts <= WendStarThresholds.maxWrongFor3Star &&
      hintUsedCount <= WendStarThresholds.maxHintFor3Star) {
    return 3;
  }

  if (wrongAttempts <= WendStarThresholds.maxWrongFor2Star &&
      hintUsedCount <= WendStarThresholds.maxHintFor2Star) {
    return 2;
  }

  return 1;
}

/// Completed Memory Match rounds earn 1–3 stars by mismatched pair attempts.
int resolveMemoryMatchStarRating({
  required int pairCount,
  required int wrongFlips,
}) {
  if (pairCount <= 0) return 1;
  if (wrongFlips <= (pairCount * 0.5).floor()) return 3;
  if (wrongFlips <= (pairCount * 1.25).floor()) return 2;
  return 1;
}

/// A single three-star badge shows the best result, not modes mastered.
/// Match a complete key or its mode suffix; never a shared registry alias.
int resolveGameModeStarRating(Map<String, int> starsByGame, String baseName) {
  var best = 0;
  for (final entry in starsByGame.entries) {
    if (entry.key == baseName || entry.key.startsWith('${baseName}_')) {
      final stars = entry.value.clamp(0, 3);
      if (stars > best) best = stars;
    }
  }
  return best;
}

String resolveReportTitle(int starCount) {
  switch (starCount) {
    case 3:
      return "Xuất Sắc!";
    case 2:
      return "Tốt Lắm!";
    case 1:
    default:
      return "Hoàn Thành!";
  }
}

String resolveReportSubtitle(GameType gameType) {
  switch (gameType) {
    case GameType.zip:
      return "Bạn đã nối đường thành công!";
    case GameType.wend:
      return "Bạn đã tìm ra tất cả các từ ẩn!";
  }
}

/// Ngưỡng treo không tương tác tối đa trong mini-game (10 phút = 600 giây — ADR-08).
const int kMiniGameIdleTimeoutSeconds = 600;

/// Cấu hình tính điểm & sao chống lạm phát cho các mini-game dạng 10 câu hỏi (ADR-08).
class QuestionGameScoringConfig {
  final int pointsPerCorrect;
  final int maxSpeedBonus;
  final int parTimeSeconds;

  const QuestionGameScoringConfig({
    required this.pointsPerCorrect,
    required this.maxSpeedBonus,
    required this.parTimeSeconds,
  });

  int get maxTotalScore => pointsPerCorrect * 10 + maxSpeedBonus;

  static QuestionGameScoringConfig forGame(
    String gameName, {
    String level = '1',
  }) {
    final normalized = gameName.trim().toLowerCase();
    switch (normalized) {
      case 'counting':
      case 'm01':
      case 'flashcard_speed':
      case 'e01':
        return const QuestionGameScoringConfig(
          pointsPerCorrect: 3,
          maxSpeedBonus: 5,
          parTimeSeconds: 45,
        );
      case 'comparison':
      case 'm03':
      case 'math_ops':
      case 'm02':
      case 'math_crossword':
      case 'm04':
      case 'picture_guess':
      case 'e03':
        return const QuestionGameScoringConfig(
          pointsPerCorrect: 4,
          maxSpeedBonus: 8,
          parTimeSeconds: 60,
        );
      case 'multiplication_table':
        if (level == '3' || level == 'hard') {
          return const QuestionGameScoringConfig(
            pointsPerCorrect: 5,
            maxSpeedBonus: 10,
            parTimeSeconds: 80,
          );
        }
        if (level == '2' || level == 'medium') {
          return const QuestionGameScoringConfig(
            pointsPerCorrect: 4,
            maxSpeedBonus: 8,
            parTimeSeconds: 65,
          );
        }
        return const QuestionGameScoringConfig(
          pointsPerCorrect: 3,
          maxSpeedBonus: 5,
          parTimeSeconds: 50,
        );
      case 'word_scramble':
      case 'e05':
        return const QuestionGameScoringConfig(
          pointsPerCorrect: 5,
          maxSpeedBonus: 10,
          parTimeSeconds: 90,
        );
      default:
        return const QuestionGameScoringConfig(
          pointsPerCorrect: 4,
          maxSpeedBonus: 8,
          parTimeSeconds: 60,
        );
    }
  }
}

class QuestionGameResult {
  final int baseScore;
  final int speedBonus;
  final int totalScore;
  final int stars;
  final int clampedDurationSeconds;

  const QuestionGameResult({
    required this.baseScore,
    required this.speedBonus,
    required this.totalScore,
    required this.stars,
    required this.clampedDurationSeconds,
  });
}

/// Tính điểm, bonus tốc độ và số sao theo ADR-08.
QuestionGameResult calculateQuestionGameResult({
  required QuestionGameScoringConfig config,
  required int correctCount,
  required int elapsedSeconds,
  bool autoEndedByIdle = false,
}) {
  final safeCorrect = correctCount.clamp(0, 10);
  final clampedDuration = elapsedSeconds.clamp(0, kMiniGameIdleTimeoutSeconds);
  final baseScore = safeCorrect * config.pointsPerCorrect;

  int speedBonus = 0;
  if (!autoEndedByIdle &&
      safeCorrect >= 6 &&
      clampedDuration <= config.parTimeSeconds &&
      config.parTimeSeconds > 0) {
    final ratio = 1.0 - (clampedDuration / config.parTimeSeconds);
    speedBonus = (ratio * config.maxSpeedBonus).round().clamp(
      0,
      config.maxSpeedBonus,
    );
  }

  final maxThreeStarTime = (config.parTimeSeconds * 1.2).round();
  int stars = 0;
  if (safeCorrect >= 9 &&
      !autoEndedByIdle &&
      clampedDuration <= maxThreeStarTime) {
    stars = 3;
  } else if (safeCorrect >= 7) {
    stars = 2;
  } else if (safeCorrect >= 4) {
    stars = 1;
  }

  return QuestionGameResult(
    baseScore: baseScore,
    speedBonus: speedBonus,
    totalScore: baseScore + speedBonus,
    stars: stars,
    clampedDurationSeconds: clampedDuration,
  );
}
