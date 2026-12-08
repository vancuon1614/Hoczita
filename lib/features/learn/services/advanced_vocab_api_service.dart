import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdvancedVocabItem {
  final int id;
  final String word;
  final String viWord;
  final String transcription;
  final String example;
  final String description;
  final String viDescription;
  final String level;

  const AdvancedVocabItem({
    required this.id,
    required this.word,
    required this.viWord,
    required this.transcription,
    required this.example,
    required this.description,
    required this.viDescription,
    required this.level,
  });

  factory AdvancedVocabItem.fromJson(Map<String, dynamic> json) {
    // API có thể trả fields ở root hoặc lồng trong acf
    final acf = json['acf'] is Map<String, dynamic> ? json['acf'] as Map<String, dynamic> : null;

    final String word = (json['title'] ?? acf?['title'] ?? '').toString().trim();
    final String viWord = (json['viword'] ?? acf?['viword'] ?? '').toString().trim();
    final String transcription = (json['transcription'] ?? acf?['transcription'] ?? '').toString().trim();
    final String example = (json['example'] ?? acf?['example'] ?? '').toString().trim();
    final String description = (json['description'] ?? acf?['description'] ?? '').toString().trim();
    final String viDescription = (json['videscription'] ?? acf?['videscription'] ?? '').toString().trim();
    final String level = (json['level'] ?? acf?['level'] ?? 'A1').toString().trim().toUpperCase();

    return AdvancedVocabItem(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      word: word.isNotEmpty ? word : 'Word',
      viWord: viWord.isNotEmpty ? viWord : 'Nghĩa từ vựng',
      transcription: transcription,
      example: example,
      description: description,
      viDescription: viDescription,
      level: level.isNotEmpty ? level : 'A1',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': word,
        'viword': viWord,
        'transcription': transcription,
        'example': example,
        'description': description,
        'videscription': viDescription,
        'level': level,
      };
}

class AdvancedVocabApiService {
  static final AdvancedVocabApiService instance = AdvancedVocabApiService._internal();
  AdvancedVocabApiService._internal();

  static const String _cacheKey = 'advanced_vocab_cache_v2';

  /// Suy luận cấp độ CEFR (A1..C1) khi kho từ vựng local chưa gắn nhãn `level`.
  @visibleForTesting
  static String inferCefrLevel(String word, String category) {
    final clean = word.trim().toLowerCase();
    final cat = category.trim().toLowerCase();
    final len = clean.replaceAll(RegExp(r'[^a-z]'), '').length;
    if (cat == 'space' || cat == 'science' || cat == 'technology') {
      return len >= 9 ? 'C1' : 'B2';
    }
    if (cat == 'jobs' || cat == 'nature' || cat == 'transportation') {
      if (len >= 9) return 'B2';
      return len >= 7 ? 'B1' : 'A2';
    }
    if (len >= 10) return 'C1';
    if (len >= 8) return 'B2';
    if (len >= 6) return 'B1';
    if (len >= 5) return 'A2';
    return 'A1';
  }

  List<AdvancedVocabItem> _cachedItems = [];
  bool _isLoading = false;

  List<AdvancedVocabItem> get cachedItems => _cachedItems;
  bool get isLoading => _isLoading;
  bool get hasData => _cachedItems.isNotEmpty;

  /// Tải danh sách từ vựng nâng cao từ API hoặc Cache
  Future<List<AdvancedVocabItem>> fetchAdvancedVocab({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Đọc từ local cache nếu đã có
    if (!forceRefresh && _cachedItems.isNotEmpty) {
      return _cachedItems;
    }

    final cachedJson = prefs.getString(_cacheKey);
    if (!forceRefresh && cachedJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(cachedJson) as List<dynamic>;
        _cachedItems = decoded.map((e) => AdvancedVocabItem.fromJson(e as Map<String, dynamic>)).toList();
        if (_cachedItems.isNotEmpty) {
          return _cachedItems;
        }
      } catch (e) {
        debugPrint('Error reading vocab cache: $e');
      }
    }

    // 2. Tự chủ 100%: Nạp kho từ vựng chuẩn từ Local Asset Bundle
    try {
      _isLoading = true;
      final jsonString = await rootBundle.loadString('assets/data/vocab_config.json');
      final Map<String, dynamic> data = jsonDecode(jsonString) as Map<String, dynamic>;
      final List<dynamic>? wordsList = data['words'] as List<dynamic>?;

      if (wordsList != null && wordsList.isNotEmpty) {
        _cachedItems = wordsList.asMap().entries.map((entry) {
          final idx = entry.key;
          final item = entry.value as Map<String, dynamic>;
          final String word = (item['en'] ?? '').toString().trim();
          final String viWord = (item['vi'] ?? '').toString().trim();
          final String transcription = (item['transcription'] ?? '').toString().trim();
          final String example = (item['example'] ?? '').toString().trim();
          final String category = (item['category'] ?? '').toString().trim();

          final String rawLevel = (item['level'] ?? '').toString().trim().toUpperCase();
          final String level =
              rawLevel.isNotEmpty ? rawLevel : inferCefrLevel(word, category);

          return AdvancedVocabItem(
            id: idx + 1,
            word: word.isNotEmpty ? word : 'Word',
            viWord: viWord.isNotEmpty ? viWord : 'Từ vựng',
            transcription: transcription,
            example: example,
            description: 'Topic: $category',
            viDescription: 'Chủ đề: $category',
            level: level,
          );
        }).where((item) => item.word.isNotEmpty).toList();

        // Lưu vào cache để nạp nhanh các lần sau
        await prefs.setString(_cacheKey, jsonEncode(_cachedItems.map((e) => e.toJson()).toList()));
        debugPrint('[AdvancedVocab] Đã nạp thành công ${_cachedItems.length} từ vựng từ Local Asset');
        return _cachedItems;
      }
    } catch (e) {
      debugPrint('Error loading vocab from local asset: $e');
    } finally {
      _isLoading = false;
    }

    // 3. Fallback tối thiểu nếu có sự cố
    if (_cachedItems.isEmpty) {
      _cachedItems = _getFallbackItems();
    }
    return _cachedItems;
  }

  List<AdvancedVocabItem> _getFallbackItems() {
    return const [
      AdvancedVocabItem(
        id: 767,
        word: 'Young',
        viWord: 'Trẻ, trẻ tuổi',
        transcription: '/jʌŋ/',
        example: 'She is very young. Young children learn quickly.',
        description: 'having lived for only a short time; not old',
        viDescription: 'chỉ mới sống trong một thời gian ngắn; không già',
        level: 'A1',
      ),
      AdvancedVocabItem(
        id: 766,
        word: 'Year',
        viWord: 'Năm',
        transcription: '/jɪə(r)/',
        example: 'I was born in this year. Next year we will travel to Japan.',
        description: 'a period of twelve months',
        viDescription: 'một khoảng thời gian mười hai tháng',
        level: 'A1',
      ),
      AdvancedVocabItem(
        id: 775,
        word: 'Accessible',
        viWord: 'Có thể tiếp cận được',
        transcription: '/əkˈsesəbl/',
        example: 'The library is accessible to all students.',
        description: 'able to be reached, entered, or used',
        viDescription: 'có thể đến được, vào được hoặc sử dụng được',
        level: 'B1',
      ),
    ];
  }
}
