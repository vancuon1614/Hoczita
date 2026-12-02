import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/eduword_model.dart';

class EduwordService {
  static Future<List<EduwordModel>> fetchWords({
    int page = 1,
    int limit = 10,
    int? length,
  }) async {
    try {
      final jsonStr = await rootBundle.loadString('assets/data/vocab_config.json');
      final decoded = jsonDecode(jsonStr);
      if (decoded['success'] == true && decoded['data'] != null) {
        final List<dynamic> dataList = decoded['data'];
        var words = dataList.map((item) => EduwordModel.fromJson(item)).toList();
        if (length != null) {
          words = words.where((w) => w.title.length == length).toList();
        }
        words.shuffle();
        return words.take(limit).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error loading local eduwords: $e');
      return [];
    }
  }
}
