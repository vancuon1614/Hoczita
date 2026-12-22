import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/xp_service.dart';
import '../models/custom_flashcard.dart';
import 'scanned_document_service.dart';

class CustomFlashcardService {
  CustomFlashcardService._();
  static final CustomFlashcardService instance = CustomFlashcardService._();

  static const _cacheKey = 'hoczita_custom_flashcards_cache';
  static const _bucketName = 'scanned-docs';
  final ValueNotifier<int> reviewVersion = ValueNotifier(0);
  Future<void> _reviewWrites = Future.value();

  /// A conservative offline suggestion, never a replacement for checking OCR.
  /// Only integer arithmetic and one comparison blank are accepted.
  static String? suggestMathAnswer(String line) {
    var input = line.trim();
    if (input.isEmpty ||
        input.length > 240 ||
        input.contains(RegExp(r'[\r\n]'))) {
      return null;
    }
    input = input
        .replaceAll(RegExp('[xX×]'), '*')
        .replaceAll(RegExp('[÷:]'), '/')
        .replaceAll(RegExp('[−–]'), '-')
        .replaceAll(RegExp(r'\.\s*\.\s*\.'), '…');
    // An unanswered result is allowed; a supplied equality is not reinterpreted.
    input = input.replaceFirst(RegExp(r'=\s*(?:\?|…)?\s*$'), '').trim();
    try {
      final comparison = RegExp(r'^([^?…]+)[?…]([^?…]+)$').firstMatch(input);
      if (comparison != null) {
        final left = _IntegerMathParser(comparison[1]!).parse();
        final right = _IntegerMathParser(comparison[2]!).parse();
        return left < right
            ? '<'
            : left > right
            ? '>'
            : '=';
      }
      final parser = _IntegerMathParser(input);
      final result = parser.parse();
      return parser.hasOperation ? result.toString() : null;
    } on FormatException {
      return null;
    }
  }

  Future<List<CustomFlashcard>> _withReviews(
    List<CustomFlashcard> cards,
    String key,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final reviews =
        jsonDecode(prefs.getString('${key}_srs') ?? '{}')
            as Map<String, dynamic>;
    return cards
        .map(
          (card) => CustomFlashcard.fromJson({
            ...card.toJson(),
            ...?reviews[card.id] as Map<String, dynamic>?,
          }),
        )
        .toList();
  }

  Future<CustomFlashcard> recordReviewResult(
    String cardId, {
    required bool remembered,
    DateTime? now,
    bool forceUnmasteredOnWrong = false,
  }) {
    final key = _scopedCacheKey();
    final operation = _reviewWrites.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key) ?? '[]';
      final cards = (jsonDecode(raw) as List)
          .map(
            (row) => CustomFlashcard.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList();
      final matches = (await _withReviews(
        cards,
        key,
      )).where((card) => card.id == cardId);
      final current = matches.isNotEmpty
          ? matches.first
          : CustomFlashcard(
              id: cardId,
              userId: '',
              documentId: '',
              word: '',
              meaning: '',
              createdAt: now ?? DateTime.now(),
            );
      final date = now ?? DateTime.now();
      final todayStr = _dayKey(date);
      final yesterdayStr = _dayKey(date.subtract(const Duration(days: 1)));

      bool isUnmastered = current.isUnmastered;
      int streak = current.unmasteredStreak;
      String? lastCorrectDate = current.unmasteredLastCorrectDate;
      int level;

      if (!remembered) {
        // Làm sai: luôn reset chuỗi ngày về 0; nếu từ màn ghép cặp hoặc đang chưa thuộc thì gắn nhãn "Chưa thuộc"
        if (forceUnmasteredOnWrong || isUnmastered) {
          isUnmastered = true;
        }
        streak = 0;
        lastCorrectDate = null;
        level = 1;
      } else if (isUnmastered) {
        // Làm đúng từ đang gắn nhãn "Chưa thuộc": đếm theo ngày liên tục, đủ 3 ngày liên tục sẽ gỡ nhãn
        if (lastCorrectDate == todayStr) {
          // Cùng ngày không cộng dồn thêm
        } else if (lastCorrectDate == yesterdayStr) {
          streak += 1;
          lastCorrectDate = todayStr;
        } else {
          streak = 1;
          lastCorrectDate = todayStr;
        }

        if (streak >= 3) {
          isUnmastered = false;
          streak = 0;
          lastCorrectDate = null;
          level = 3;
        } else {
          level = current.masteryLevel;
        }
      } else {
        level = (current.masteryLevel + 1).clamp(1, 3);
      }

      final next = remembered
          ? Duration(days: const [0, 1, 3, 7][level.clamp(0, 3)])
          : const Duration(hours: 4);
      final updated = current.copyWith(
        masteryLevel: level,
        reviewCount: current.reviewCount + 1,
        lastReviewedAt: date,
        nextReviewAt: date.add(next),
        isUnmastered: isUnmastered,
        unmasteredStreak: streak,
        unmasteredLastCorrectDate: lastCorrectDate,
        clearUnmasteredDate: lastCorrectDate == null,
      );
      final reviews =
          jsonDecode(prefs.getString('${key}_srs') ?? '{}')
              as Map<String, dynamic>;
      reviews[cardId] = {
        'mastery_level': level,
        'review_count': updated.reviewCount,
        'last_reviewed_at': date.toIso8601String(),
        'next_review_at': updated.nextReviewAt!.toIso8601String(),
        'is_unmastered': isUnmastered,
        'unmastered_streak': streak,
        'unmastered_last_correct_date': lastCorrectDate,
      };
      await prefs.setString('${key}_srs', jsonEncode(reviews));
      reviewVersion.value++;
      return updated;
    });
    _reviewWrites = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  String _dayKey(DateTime dt) {
    final l = dt.toLocal();
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }

  String _scopedCacheKey() {
    final supabase = SupabaseService.instance;
    if (supabase.isOfflineDemoMode) return '${_cacheKey}_demo';
    if (supabase.isConfigured) {
      final uid = supabase.client.auth.currentUser?.id;
      if (uid != null && uid.isNotEmpty) return '${_cacheKey}_$uid';
    }
    return '${_cacheKey}_guest';
  }

  /// Tiếng Anh tách từ; môn khác giữ dòng/biểu thức để bổ sung giải thích.
  List<String> extractCandidateWords(
    String rawText, {
    String subject = 'Tiếng Anh',
  }) {
    final isEnglish = subject == 'Tiếng Anh';
    final tokens = isEnglish
        ? rawText.split(RegExp(r'\s+'))
        : rawText.split(RegExp(r'[\r\n]+'));
    final seen = <String>{};
    final result = <String>[];

    for (final raw in tokens) {
      final cleaned = isEnglish
          ? raw.replaceAll(RegExp(r'[^\p{L}\p{M}]', unicode: true), '').trim()
          : raw.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (cleaned.isEmpty || (isEnglish && cleaned.length < 2)) continue;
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
    final key = _scopedCacheKey();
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
              .map(
                (e) => CustomFlashcard.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();
          if (_scopedCacheKey() != key) return [];
          await _saveCache(list);
          return await _withReviews(list, key);
        }
      } catch (e) {
        debugPrint('CustomFlashcardService.getAllFlashcards error: $e');
      }
    }
    return _withReviews(await _loadCache(), key);
  }

  Future<List<CustomFlashcard>> getFlashcardsByDocument(
    String documentId,
  ) async {
    final all = await getAllFlashcards();
    return all.where((c) => c.documentId == documentId).toList();
  }

  Future<List<CustomFlashcard>> saveFlashcards({
    required String documentId,
    required Map<String, String> wordMeanings,
    Map<String, String> wordNotes = const {},
    Map<String, String> wordExamples = const {},
    Map<String, File> wordImages = const {},
  }) async {
    final supabase = SupabaseService.instance;
    final now = DateTime.now();
    String userId = 'demo_student';
    final created = <CustomFlashcard>[];

    // Chống trùng từ đã lưu trước đó trong cùng tài liệu
    final existingForDoc = await getFlashcardsByDocument(documentId);
    final existingLower = existingForDoc
        .map((c) => c.word.trim().toLowerCase())
        .toSet();
    final filteredEntries = <MapEntry<String, String>>[];
    for (final entry in wordMeanings.entries) {
      final keyLower = entry.key.trim().toLowerCase();
      if (keyLower.isEmpty || !existingLower.add(keyLower)) continue;
      filteredEntries.add(entry);
    }
    if (filteredEntries.isEmpty) return [];

    final uploadedPaths = <String, String>{};
    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final uid = supabase.client.auth.currentUser?.id;
        if (uid != null) {
          userId = uid;
          int imgIdx = 0;
          for (final entry in filteredEntries) {
            final imgFile = wordImages[entry.key];
            if (imgFile != null && await imgFile.exists()) {
              try {
                final storagePath =
                    '$uid/fc_${now.millisecondsSinceEpoch}_${imgIdx++}.jpg';
                await supabase.client.storage
                    .from(_bucketName)
                    .upload(storagePath, imgFile);
                uploadedPaths[entry.key] = storagePath;
              } catch (e) {
                debugPrint('CustomFlashcardService upload image error: $e');
              }
            }
          }

          // Tài liệu lưu offline có id 'doc_...' không phải UUID: tránh lỗi FK khi đẩy lên Supabase
          final String? remoteDocId =
              ScannedDocumentService.isValidUuid(documentId)
              ? documentId
              : null;
          final payload = filteredEntries
              .map(
                (e) => {
                  'user_id': uid,
                  'document_id': remoteDocId,
                  'word': e.key.trim(),
                  'meaning': e.value.trim(),
                  'note': (wordNotes[e.key] ?? '').trim(),
                  'example': (wordExamples[e.key] ?? '').trim(),
                  'image_path': uploadedPaths[e.key],
                },
              )
              .toList();

          if (payload.isNotEmpty) {
            List<dynamic> rows;
            try {
              rows =
                  await supabase.client
                          .from('custom_flashcards')
                          .insert(payload)
                          .select()
                      as List;
            } catch (_) {
              // Fallback nếu DB chưa áp dụng migration thêm cột mới
              final legacyPayload = payload
                  .map(
                    (p) => {
                      'user_id': p['user_id'],
                      'document_id': p['document_id'],
                      'word': p['word'],
                      'meaning': p['meaning'],
                    },
                  )
                  .toList();
              rows =
                  await supabase.client
                          .from('custom_flashcards')
                          .insert(legacyPayload)
                          .select()
                      as List;
            }

            for (final r in rows) {
              final map = Map<String, dynamic>.from(r);
              final wordKey = map['word']?.toString() ?? '';
              map['note'] ??= (wordNotes[wordKey] ?? '').trim();
              map['example'] ??= (wordExamples[wordKey] ?? '').trim();
              map['image_path'] ??= uploadedPaths[wordKey];
              map['local_image_path'] = wordImages[wordKey]?.path;
              created.add(CustomFlashcard.fromJson(map));
            }
          }
        }
      } catch (e) {
        debugPrint('CustomFlashcardService.saveFlashcards remote error: $e');
      }
    }

    if (created.isEmpty) {
      int idx = 0;
      for (final entry in filteredEntries) {
        created.add(
          CustomFlashcard(
            id: 'fc_${now.millisecondsSinceEpoch}_${idx++}',
            userId: userId,
            documentId: documentId,
            word: entry.key.trim(),
            meaning: entry.value.trim(),
            note: (wordNotes[entry.key] ?? '').trim(),
            example: (wordExamples[entry.key] ?? '').trim(),
            imagePath: uploadedPaths[entry.key],
            localImagePath: wordImages[entry.key]?.path,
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

  Future<CustomFlashcard> updateFlashcard(
    CustomFlashcard card, {
    required String word,
    required String meaning,
    String note = '',
    String example = '',
    File? newImageFile,
    bool clearImage = false,
  }) async {
    final supabase = SupabaseService.instance;
    String? remoteImagePath = clearImage ? null : card.imagePath;
    String? localImagePath = clearImage
        ? null
        : (newImageFile?.path ?? card.localImagePath);

    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final uid = supabase.client.auth.currentUser?.id;
        if (uid != null) {
          if (newImageFile != null && await newImageFile.exists()) {
            final storagePath =
                '$uid/fc_${DateTime.now().millisecondsSinceEpoch}.jpg';
            await supabase.client.storage
                .from(_bucketName)
                .upload(storagePath, newImageFile);
            remoteImagePath = storagePath;
          }
          if (ScannedDocumentService.isValidUuid(card.id)) {
            await supabase.client
                .from('custom_flashcards')
                .update({
                  'word': word.trim(),
                  'meaning': meaning.trim(),
                  'note': note.trim(),
                  'example': example.trim(),
                  'image_path': remoteImagePath,
                })
                .eq('id', card.id)
                .eq('user_id', uid);
          }
        }
      } catch (e) {
        debugPrint('CustomFlashcardService.updateFlashcard error: $e');
      }
    }

    final updated = card.copyWith(
      word: word.trim(),
      meaning: meaning.trim(),
      note: note.trim(),
      example: example.trim(),
      imagePath: remoteImagePath,
      localImagePath: localImagePath,
      clearImage: clearImage && newImageFile == null,
    );

    final cached = await _loadCache();
    final idx = cached.indexWhere((c) => c.id == card.id);
    if (idx >= 0) {
      cached[idx] = updated;
    } else {
      cached.insert(0, updated);
    }
    await _saveCache(cached);
    return updated;
  }

  Future<void> deleteFlashcard(CustomFlashcard card) async {
    final cached = await _loadCache();
    cached.removeWhere((c) => c.id == card.id);
    await _saveCache(cached);

    final supabase = SupabaseService.instance;
    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final uid = supabase.client.auth.currentUser?.id;
        if (uid != null) {
          if (card.imagePath != null && card.imagePath!.isNotEmpty) {
            await supabase.client.storage.from(_bucketName).remove([
              card.imagePath!,
            ]);
          }
          if (ScannedDocumentService.isValidUuid(card.id)) {
            await supabase.client
                .from('custom_flashcards')
                .delete()
                .eq('id', card.id)
                .eq('user_id', uid);
          }
        }
      } catch (e) {
        debugPrint('CustomFlashcardService.deleteFlashcard error: $e');
      }
    }
  }

  Future<List<CustomFlashcard>> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scopedCacheKey());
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
      _scopedCacheKey(),
      jsonEncode(cards.map((e) => e.toJson()).toList()),
    );
  }
}

/// Small integer-only grammar: sums, products, signed numbers and parentheses.
/// BigInt avoids overflow; every division must be exact, including intermediate ones.
class _IntegerMathParser {
  _IntegerMathParser(String input) {
    final token = RegExp(r'\d+|[()+\-*/]');
    if (input.replaceAll(token, '').trim().isNotEmpty) {
      throw const FormatException('Unsupported expression');
    }
    _tokens = token.allMatches(input).map((match) => match[0]!).toList();
  }

  late final List<String> _tokens;
  int _position = 0;
  bool hasOperation = false;

  String? get _next => _position < _tokens.length ? _tokens[_position] : null;

  BigInt parse() {
    final value = _sum();
    if (_position != _tokens.length) {
      throw const FormatException('Extra tokens');
    }
    return value;
  }

  BigInt _sum() {
    var value = _product();
    while (_next == '+' || _next == '-') {
      final op = _tokens[_position++];
      hasOperation = true;
      final right = _product();
      value = op == '+' ? value + right : value - right;
    }
    return value;
  }

  BigInt _product() {
    var value = _factor();
    while (_next == '*' || _next == '/') {
      final op = _tokens[_position++];
      hasOperation = true;
      final right = _factor();
      if (op == '*') {
        value *= right;
      } else {
        if (right == BigInt.zero || value.remainder(right) != BigInt.zero) {
          throw const FormatException('Division must be exact and nonzero');
        }
        value ~/= right;
      }
    }
    return value;
  }

  BigInt _factor() {
    final token = _next;
    if (token == null) throw const FormatException('Missing operand');
    _position++;
    if (token == '+' || token == '-') {
      final value = _factor();
      return token == '-' ? -value : value;
    }
    if (token == '(') {
      final value = _sum();
      if (_next != ')') throw const FormatException('Unclosed parentheses');
      _position++;
      return value;
    }
    if (!RegExp(r'^\d+$').hasMatch(token)) {
      throw const FormatException('Expected integer');
    }
    return BigInt.parse(token);
  }
}
