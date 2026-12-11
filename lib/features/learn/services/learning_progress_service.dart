import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/supabase_service.dart';
import '../../game/constants/game_content.dart';

class LearningProgressService {
  static final LearningProgressService instance = LearningProgressService._internal();
  LearningProgressService._internal();

  static const String _keyMathCorrectToday = 'lp_math_correct_today';
  static const String _keyMathDate = 'lp_math_date';
  static const String _keyEnglishLearnedWords = 'lp_english_learned_words';
  static const String _keyAdvancedViewedCount = 'lp_advanced_viewed_count';

  /// Tăng mỗi khi tiến độ học thay đổi để UI (`LearnTab`) tự làm mới.
  final ValueNotifier<int> progressVersion = ValueNotifier<int>(0);

  String _scopedKey(String base) {
    final supa = SupabaseService.instance;
    if (supa.isOfflineDemoMode) return '${base}_demo';
    if (supa.isConfigured) {
      final uid = supa.client.auth.currentUser?.id;
      if (uid != null && uid.isNotEmpty) return '${base}_$uid';
    }
    return '${base}_guest';
  }

  /// Tính `correct_count` theo ngày mới: reset khi sang ngày khác (tránh cộng dồn nhiều ngày).
  @visibleForTesting
  static int computeDailyCorrectCount({
    required int? previousCorrectCount,
    required String? lastPracticedDate,
    required String todayStr,
    required int incrementCorrect,
  }) {
    if (lastPracticedDate == todayStr) {
      return (previousCorrectCount ?? 0) + incrementCorrect;
    }
    return incrementCorrect;
  }

  static const int dailyMathTarget = 20;
  static int get totalBasicVocabCount {
    try {
      final total = GameContent.allVocab.length;
      if (total > 0) return total;
    } catch (_) {}
    return 120;
  }

  /// Ghi nhận 1 câu toán làm đúng
  Future<void> recordMathCorrect({required String subject}) async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final mathDateKey = _scopedKey(_keyMathDate);
    final mathCountKey = _scopedKey(_keyMathCorrectToday);
    final lastDate = prefs.getString(mathDateKey) ?? '';

    int currentToday = 0;
    if (lastDate == todayStr) {
      currentToday = prefs.getInt(mathCountKey) ?? 0;
    }
    currentToday++;
    await prefs.setString(mathDateKey, todayStr);
    await prefs.setInt(mathCountKey, currentToday);
    progressVersion.value++;

    // Đồng bộ lên Supabase nếu có bảng
    _syncToSupabase(
      subject: subject,
      topic: 'all',
      incrementCorrect: 1,
      incrementPracticed: 1,
      resetDailyCorrect: true,
    );
  }

  /// Lấy tiến độ toán hôm nay (0.0 -> 1.0) và số câu đã làm đúng
  Future<Map<String, dynamic>> getMathTodayProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final mathDateKey = _scopedKey(_keyMathDate);
    final mathCountKey = _scopedKey(_keyMathCorrectToday);
    final lastDate = prefs.getString(mathDateKey) ?? '';

    int count = 0;
    if (lastDate == todayStr) {
      count = prefs.getInt(mathCountKey) ?? 0;
    }

    // Ưu tiên đọc từ Supabase nếu online
    final supaCount = await _fetchSupabaseMathToday(todayStr);
    if (supaCount != null && supaCount > count) {
      count = supaCount;
      await prefs.setInt(mathCountKey, count);
      await prefs.setString(mathDateKey, todayStr);
    }

    final double ratio = (count / dailyMathTarget).clamp(0.0, 1.0);
    return {
      'count': count,
      'target': dailyMathTarget,
      'ratio': ratio,
      'percent': (ratio * 100).round(),
    };
  }

  /// Ghi nhận 1 từ vựng cơ bản đã học
  Future<void> recordBasicVocabLearned(String wordEn, {String? category}) async {
    final prefs = await SharedPreferences.getInstance();
    final vocabKey = _scopedKey(_keyEnglishLearnedWords);
    final List<String> list = prefs.getStringList(vocabKey) ?? [];
    if (!list.contains(wordEn)) {
      list.add(wordEn);
      await prefs.setStringList(vocabKey, list);
      progressVersion.value++;
    }

    _syncToSupabase(
      subject: 'english_basic_flashcard',
      topic: category ?? 'all',
      incrementPracticed: 1,
      learnedItem: wordEn,
    );
  }

  /// Lấy tiến độ tiếng Anh cơ bản (0.0 -> 1.0)
  Future<Map<String, dynamic>> getEnglishBasicProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final vocabKey = _scopedKey(_keyEnglishLearnedWords);
    final List<String> list = prefs.getStringList(vocabKey) ?? [];

    final supaList = await _fetchSupabaseLearnedItems('english_basic_flashcard');
    final Set<String> merged = {...list, ...?supaList};

    final int count = merged.length;
    final double ratio = (count / totalBasicVocabCount).clamp(0.0, 1.0);
    return {
      'count': count,
      'total': totalBasicVocabCount,
      'ratio': ratio,
      'percent': (ratio * 100).round(),
    };
  }

  /// Ghi nhận từ vựng nâng cao đã xem
  Future<void> recordAdvancedVocabViewed(String wordTitle) async {
    final prefs = await SharedPreferences.getInstance();
    final advKey = _scopedKey(_keyAdvancedViewedCount);
    int current = prefs.getInt(advKey) ?? 0;
    current++;
    await prefs.setInt(advKey, current);
    progressVersion.value++;

    _syncToSupabase(
      subject: 'english_advanced_flashcard',
      topic: 'advanced_vocab',
      incrementPracticed: 1,
      learnedItem: wordTitle,
    );
  }

  // ================= PRIVATE SUPABASE SYNC (GRACEFUL FALLBACK) =================

  Future<void> _syncToSupabase({
    required String subject,
    required String topic,
    int incrementPracticed = 1,
    int incrementCorrect = 0,
    String? learnedItem,
    bool resetDailyCorrect = false,
  }) async {
    try {
      final supa = SupabaseService.instance;
      if (supa.isOfflineDemoMode || !supa.isConfigured) return;

      final userId = supa.client.auth.currentUser?.id;
      if (userId == null) return;

      final todayStr = DateTime.now().toIso8601String().substring(0, 10);

      // Đọc hàng hiện tại nếu có
      final existing = await supa.client
          .from('learning_progress')
          .select()
          .eq('profile_id', userId)
          .eq('subject', subject)
          .eq('topic', topic)
          .maybeSingle();

      int totalPracticed = incrementPracticed;
      int correctCount = incrementCorrect;
      List<dynamic> items = [];

      if (existing != null) {
        totalPracticed += (existing['total_practiced'] as int? ?? 0);
        correctCount = resetDailyCorrect
            ? computeDailyCorrectCount(
                previousCorrectCount: existing['correct_count'] as int?,
                lastPracticedDate: existing['last_practiced_date']?.toString(),
                todayStr: todayStr,
                incrementCorrect: incrementCorrect,
              )
            : (existing['correct_count'] as int? ?? 0) + incrementCorrect;
        if (existing['learned_items'] is List) {
          items = List.from(existing['learned_items']);
        }
      }

      if (learnedItem != null && !items.contains(learnedItem)) {
        items.add(learnedItem);
      }

      await supa.client.from('learning_progress').upsert({
        'profile_id': userId,
        'subject': subject,
        'topic': topic,
        'total_practiced': totalPracticed,
        'correct_count': correctCount,
        'learned_items': items,
        'last_practiced_date': todayStr,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'profile_id, subject, topic');
    } catch (e) {
      // Graceful fallback: nếu bảng chưa tạo trên Supabase hoặc mất mạng -> không throw lỗi
      debugPrint('LearningProgressService sync ignored (Table may not exist yet or offline): $e');
    }
  }

  Future<int?> _fetchSupabaseMathToday(String todayStr) async {
    try {
      final supa = SupabaseService.instance;
      if (supa.isOfflineDemoMode || !supa.isConfigured) return null;
      final userId = supa.client.auth.currentUser?.id;
      if (userId == null) return null;

      final res = await supa.client
          .from('learning_progress')
          .select('correct_count, last_practiced_date')
          .eq('profile_id', userId)
          .inFilter('subject', ['math_counting', 'math_ops']);

      if (res.isNotEmpty) {
        int sum = 0;
        for (var row in res) {
          if (row['last_practiced_date'] == todayStr) {
            sum += (row['correct_count'] as int? ?? 0);
          }
        }
        return sum;
      }
    } catch (_) {}
    return null;
  }

  Future<List<String>?> _fetchSupabaseLearnedItems(String subject) async {
    try {
      final supa = SupabaseService.instance;
      if (supa.isOfflineDemoMode || !supa.isConfigured) return null;
      final userId = supa.client.auth.currentUser?.id;
      if (userId == null) return null;

      final res = await supa.client
          .from('learning_progress')
          .select('learned_items')
          .eq('profile_id', userId)
          .eq('subject', subject);

      if (res.isNotEmpty) {
        final Set<String> items = {};
        for (var row in res) {
          if (row['learned_items'] is List) {
            for (var item in row['learned_items']) {
              items.add(item.toString());
            }
          }
        }
        return items.toList();
      }
    } catch (_) {}
    return null;
  }
}
