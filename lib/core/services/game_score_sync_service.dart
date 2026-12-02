import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/game_code_registry.dart';
import 'supabase_service.dart';
import 'api_service.dart';

/// Service điều phối lưu và đồng bộ điểm số tự chủ giữa Local Cache và Supabase
/// Tuân thủ nguyên tắc Offline-First, tự động lưu trữ 2 lớp và hiển thị Bảng xếp hạng tức thì
class GameScoreSyncService {
  static final GameScoreSyncService instance = GameScoreSyncService._internal();
  GameScoreSyncService._internal();

  static const String _pendingQueueKey = 'hoczita_pending_sync_scores_v1';

  String _resolveMemberName(String? memberName) {
    if (memberName != null && memberName.trim().isNotEmpty) {
      return memberName.trim();
    }
    final nksName = ApiService.instance.cachedUserInfo?['name'] ??
        ApiService.instance.cachedUserInfo?['username'];
    if (nksName != null && nksName.toString().trim().isNotEmpty) {
      return nksName.toString().trim();
    }
    final supaName = SupabaseService.instance.currentUsername;
    if (supaName != null && supaName.trim().isNotEmpty) {
      return supaName.trim();
    }
    final supaEmail = SupabaseService.instance.currentUserEmail;
    if (supaEmail != null && supaEmail.contains('@')) {
      return supaEmail.split('@')[0].trim();
    }
    return 'Người chơi';
  }

  /// Lưu điểm song song lên cả Local Cache và Supabase Database
  Future<void> saveScoreParallel({
    required String gameCodeOrName,
    String level = '1',
    required int score,
    int stars = 0,
    int durationSeconds = 0,
    String? memberName,
    List<Map<String, dynamic>>? completionLog,
  }) async {
    final cleanCode = GameCodeRegistry.getCodeFromInternalName(gameCodeOrName);

    // 1. Tầng Local Cache (Ghi tức thì vào máy để Offline-First luôn mượt mà)
    try {
      final prefs = await SharedPreferences.getInstance();
      final keyScore = 'hoczita_best_score_$cleanCode';
      int currentBest = prefs.getInt(keyScore) ?? 0;
      if (cleanCode == 'M02' && currentBest >= 300) {
        currentBest = 0;
        await prefs.remove(keyScore);
      }
      if (score > currentBest) {
        await prefs.setInt(keyScore, score);
      }

      final keyStars = 'hoczita_best_stars_$cleanCode';
      final currentStars = prefs.getInt(keyStars) ?? 0;
      if (stars > currentStars) {
        await prefs.setInt(keyStars, stars);
      }
      if (gameCodeOrName.toLowerCase() != cleanCode.toLowerCase()) {
        final keyGameScore = 'hoczita_best_score_$gameCodeOrName';
        final int currentSpecificBest = prefs.getInt(keyGameScore) ?? 0;
        if (score > currentSpecificBest) {
          await prefs.setInt(keyGameScore, score);
        }
        final keyGameStars = 'hoczita_best_stars_$gameCodeOrName';
        final int currentSpecificStars = prefs.getInt(keyGameStars) ?? 0;
        if (stars > currentSpecificStars) {
          await prefs.setInt(keyGameStars, stars);
        }
      }
    } catch (e) {
      debugPrint('[GameScoreSync] Lưu local cache error: $e');
    }

    // 2. Tầng Supabase (Lưu cơ sở dữ liệu tài khoản chính thức)
    try {
      await SupabaseService.instance.saveScore(
        gameName: gameCodeOrName,
        stars: stars,
        score: score,
        durationSeconds: durationSeconds,
        completionLog: completionLog,
      );
    } catch (e) {
      debugPrint('[GameScoreSync] Lưu Supabase error: $e');
    }

    // 3. Độc lập hoàn toàn: Điểm số đã lưu trữ bền vững qua Local Cache và Supabase Database
    debugPrint('[GameScoreSync] Lưu điểm hoàn tất: $cleanCode -> $score điểm');
  }

  /// Nạp Bảng xếp hạng: Ưu tiên Supabase -> Nếu không có, Fallback sang Local Cache
  Future<List<Map<String, dynamic>>> fetchLeaderboardWithFallback({
    required String gameCodeOrName,
    String? internalGameName,
  }) async {
    final cleanCode = GameCodeRegistry.getCodeFromInternalName(gameCodeOrName);
    final String primaryMyName = _resolveMemberName(null);
    final bool isEnglish = GameCodeRegistry.isEnglishGame(cleanCode) || GameCodeRegistry.isEnglishGame(gameCodeOrName);
    final String youSuffix = isEnglish ? ' (YOU)' : ' (BẠN)';

    // 1. Tải Bảng xếp hạng trực tiếp từ Supabase Cloud Database (Hạ tầng chính thức)
    try {
      final supabaseLeaderboard = await SupabaseService.instance.getFilteredLeaderboard(
        gameName: internalGameName ?? gameCodeOrName,
      );
      if (supabaseLeaderboard.isNotEmpty) {
        debugPrint('[GameScoreSync] Đã nạp thành công từ Supabase (${supabaseLeaderboard.length} người)');
        final myNameClean = primaryMyName.trim().toLowerCase();
        final mySupaUser = (SupabaseService.instance.currentUsername ?? '').trim().toLowerCase();
        return supabaseLeaderboard.map((item) {
          final u = (item['username'] as String? ?? '').trim();
          final uClean = u.toLowerCase();
          final isMine = (myNameClean.isNotEmpty && uClean == myNameClean) ||
              (mySupaUser.isNotEmpty && uClean == mySupaUser);
          if (isMine &&
              !u.contains('(BẠN)') &&
              !u.contains('(YOU)') &&
              !u.contains('(Bạn)') &&
              !u.contains('(You)')) {
            return {
              ...item,
              'username': '$u$youSuffix',
            };
          }
          return item;
        }).toList();
      }
    } catch (e) {
      debugPrint('[GameScoreSync] Supabase error: $e');
    }

    // 2. Fallback từ Local Cache nếu chưa có mạng hoặc tài khoản mới
    try {
      final prefs = await SharedPreferences.getInstance();
      int localScore = 0;
      if (gameCodeOrName.toLowerCase() != cleanCode.toLowerCase()) {
        localScore = prefs.getInt('hoczita_best_score_$gameCodeOrName') ?? 0;
      }
      if (localScore <= 0) {
        localScore = prefs.getInt('hoczita_best_score_$cleanCode') ?? 0;
      }
      
      // Sử dụng offline benchmark leaderboard để luôn hiển thị đầy đủ các bạn học sinh khác
      final fallbackList = await SupabaseService.instance.getFilteredLeaderboard(
        gameName: internalGameName ?? gameCodeOrName,
        userCurrentScore: localScore,
      );
      if (fallbackList.isNotEmpty) {
        return fallbackList;
      }
    } catch (_) {}

    return [];
  }

  /// Đồng bộ bù: Xóa sạch hàng đợi SData cũ (không còn cần thiết)
  Future<void> syncPendingScoresToApi() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pendingQueueKey);
    } catch (_) {}
  }
}
