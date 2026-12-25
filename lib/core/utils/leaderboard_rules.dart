import '../constants/game_code_registry.dart';

class LeaderboardRules {
  static const modeGames = {
    'sudoku',
    'math_crossword',
    'english_crossword',
    'magic_words',
    'multiplication_table',
  };
  static const modes = {'easy': 'Dễ', 'medium': 'Trung bình', 'hard': 'Khó'};

  static String gameOf(String raw) {
    final name = raw.trim().toLowerCase();
    for (final game in [...modeGames, 'math_bubbles']) {
      if (name == game || name.startsWith('${game}_')) return game;
    }
    if (name.startsWith('bang_cuu_chuong')) return 'multiplication_table';
    if (name.startsWith('bong_bong_toan')) return 'math_bubbles';
    final code = GameCodeRegistry.getCodeFromInternalName(name).toUpperCase();
    return const {
          'M01': 'counting',
          'M02': 'math_ops',
          'M03': 'comparison',
          'M04': 'math_crossword',
          'M05': 'sudoku',
          'M06': 'magic_number_path',
          'E01': 'flashcard_speed',
          'E02': 'memory_match',
          'E03': 'picture_guess',
          'E04': 'english_crossword',
          'E05': 'word_scramble',
          'E06': 'magic_words',
        }[code] ??
        name;
  }

  static String? modeOf(String raw) {
    if (!modeGames.contains(gameOf(raw))) return null;
    final name = raw.trim().toLowerCase();
    final match = RegExp(
      r'(?:_|\s*-\s*)(easy|medium|hard|1|2|3)$',
    ).firstMatch(name);
    return const {'1': 'easy', '2': 'medium', '3': 'hard'}[match?.group(1)] ??
        match?.group(1);
  }

  static bool matches(String raw, String filter, {String? mode}) =>
      gameOf(raw) == gameOf(filter) &&
      ((mode ?? modeOf(filter)) == null ||
          modeOf(raw) == (mode ?? modeOf(filter)));

  static List<Map<String, dynamic>> bestScores(
    Iterable<Map<String, dynamic>> rows, {
    String? game,
    String? mode,
    String timePeriod = 'all',
    DateTime? now,
  }) {
    final date = now ?? DateTime.now();
    final start = timePeriod == 'month'
        ? DateTime(date.year, date.month)
        : timePeriod == 'year'
        ? DateTime(date.year)
        : null;
    final best = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      if (game != null &&
          !matches(row['game_name']?.toString() ?? '', game, mode: mode)) {
        continue;
      }
      final completed = DateTime.tryParse(
        row['completed_at']?.toString() ?? '',
      );
      if (start != null && (completed == null || completed.isBefore(start))) {
        continue;
      }
      final score = (row['score'] as num?)?.toInt() ?? 0;
      if (gameOf(row['game_name']?.toString() ?? '') ==
              'multiplication_table' &&
          score >= 300) {
        continue;
      }
      final profile = row['profiles'] as Map<String, dynamic>? ?? {};
      final id =
          (row['profile_id'] ??
                  profile['id'] ??
                  profile['username'] ??
                  'unknown')
              .toString();
      final scoreKey = game == null
          ? '$id|${gameOf(row['game_name']?.toString() ?? '')}'
          : id;
      if (best.containsKey(scoreKey) &&
          (best[scoreKey]!['total_score'] as int) >= score) {
        continue;
      }
      best[scoreKey] = {
        'profile_id': id,
        'username': profile['username'] ?? 'Ẩn danh',
        'avatar_url': profile['avatar_url'],
        'total_score': score,
      };
    }
    final totals = <String, Map<String, dynamic>>{};
    for (final entry in best.values) {
      final id = entry['profile_id'] as String;
      if (totals.containsKey(id)) {
        totals[id]!['total_score'] =
            (totals[id]!['total_score'] as int) + (entry['total_score'] as int);
      } else {
        totals[id] = Map<String, dynamic>.from(entry);
      }
    }
    final result = totals.values.toList()
      ..sort((a, b) {
        final scoreOrder = (b['total_score'] as int).compareTo(
          a['total_score'] as int,
        );
        return scoreOrder != 0
            ? scoreOrder
            : (a['profile_id'] as String).compareTo(b['profile_id'] as String);
      });
    return result.take(10).toList();
  }
}
