import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/xp_service.dart';
import '../models/custom_flashcard.dart';

class CustomFlashcardService {
  CustomFlashcardService._();
  static final CustomFlashcardService instance = CustomFlashcardService._();

  static const _cacheKey = 'hoczita_custom_flashcards_cache';

  /// Tách từ vựng từ văn bản OCR: tách khoảng trắng, loại số & ký tự lạ, lọc trùng.
  List<String> extractCandidateWords(String rawText) {
    final tokens = rawText.split(RegExp(r'\s+'));
    final seen = <String>{};
    final result = <String>[];

    for (final raw in tokens) {
      final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z]'), '').trim();
      if (cleaned.length < 2) continue;
      final lower = cleaned.toLowerCase();
      if (seen.add(lower)) {
        result.add(cleaned);
      }
    }
    return result;
  }

  /// Dịch nghĩa nhanh từ tiếng Anh sang tiếng Việt.
  Future<String> translateWordToVi(String word) async {
    try {
      final uri = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=vi&dt=t&q=${Uri.encodeComponent(word)}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is List &&
            decoded.isNotEmpty &&
            decoded[0] is List &&
            (decoded[0] as List).isNotEmpty) {
          final translated = (decoded[0][0][0] ?? '').toString().trim();
          if (translated.isNotEmpty) return translated;
        }
      }
    } catch (e) {
      debugPrint('translateWordToVi error: $e');
    }
    return 'Nghĩa của $word';
  }

  Future<List<CustomFlashcard>> getAllFlashcards() async {
    final supabase = SupabaseService.instance;
    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final uid = supabase.client.auth.currentUser?.id;
        if (uid != null) {
          final rows = await supabase.client
              .from('custom_flashcards')
              .select()
              .eq('user_id', uid)
              .order('created_at', ascending: false);

          final list = (rows as List)
              .map((e) => CustomFlashcard.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          await _saveCache(list);
          return list;
        }
      } catch (e) {
        debugPrint('CustomFlashcardService.getAllFlashcards error: $e');
      }
    }
    return _loadCache();
  }

  Future<List<CustomFlashcard>> getFlashcardsByDocument(
      String documentId) async {
    final all = await getAllFlashcards();
    return all.where((c) => c.documentId == documentId).toList();
  }

  Future<List<CustomFlashcard>> saveFlashcards({
    required String documentId,
    required Map<String, String> wordMeanings,
  }) async {
    final supabase = SupabaseService.instance;
    final now = DateTime.now();
    String userId = 'demo_student';
    final created = <CustomFlashcard>[];

    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final uid = supabase.client.auth.currentUser?.id;
        if (uid != null) {
          userId = uid;
          final payload = wordMeanings.entries
              .map((e) => {
                    'user_id': uid,
                    'document_id': documentId,
                    'word': e.key.trim(),
                    'meaning': e.value.trim(),
                  })
              .toList();

          if (payload.isNotEmpty) {
            final rows = await supabase.client
                .from('custom_flashcards')
                .insert(payload)
                .select();

            for (final r in (rows as List)) {
              created.add(
                  CustomFlashcard.fromJson(Map<String, dynamic>.from(r)));
            }
          }
        }
      } catch (e) {
        debugPrint('CustomFlashcardService.saveFlashcards remote error: $e');
      }
    }

    if (created.isEmpty) {
      int idx = 0;
      for (final entry in wordMeanings.entries) {
        created.add(
          CustomFlashcard(
            id: 'fc_${now.millisecondsSinceEpoch}_${idx++}',
            userId: userId,
            documentId: documentId,
            word: entry.key.trim(),
            meaning: entry.value.trim(),
            createdAt: now,
          ),
        );
      }
    }

    final cached = await _loadCache();
    cached.insertAll(0, created);
    await _saveCache(cached);
    await XpService.instance.addXp(10, reason: 'create_custom_flashcards');
    return created;
  }

  Future<List<CustomFlashcard>> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => CustomFlashcard.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCache(List<CustomFlashcard> cards) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cacheKey,
      jsonEncode(cards.map((e) => e.toJson()).toList()),
    );
  }
}
