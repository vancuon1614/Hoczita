import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Service đọc danh mục địa giới hành chính Việt Nam (34 tỉnh/thành, 2 cấp) từ `vn-geo`.
class VietnamLocationService {
  static final VietnamLocationService instance =
      VietnamLocationService._internal();
  VietnamLocationService._internal();

  static const _assetPath = 'assets/data/vn_geo_tree.json';
  List<dynamic>? _cachedTree;

  Future<List<dynamic>> _loadTree() async {
    if (_cachedTree != null) return _cachedTree!;
    final jsonString = await rootBundle.loadString(_assetPath);
    _cachedTree = jsonDecode(jsonString) as List<dynamic>;
    return _cachedTree!;
  }

  /// Lấy danh sách 34 Tỉnh / Thành phố từ local asset `vn-geo`.
  Future<List<Map<String, dynamic>>> getProvinces() async {
    try {
      final list = await _loadTree();
      return list
          .map(
            (item) => <String, dynamic>{
              'id': item['code']?.toString() ?? '',
              'title': (item['fullName'] ?? item['name'])?.toString() ?? '',
            },
          )
          .toList();
    } catch (e) {
      debugPrint('Get Provinces (vn-geo) error: $e');
      return [
        {'id': '30', 'title': 'Thành phố Hồ Chí Minh'},
        {'id': '01', 'title': 'Thành phố Hà Nội'},
        {'id': '12', 'title': 'Thành phố Đà Nẵng'},
        {'id': '05', 'title': 'Thành phố Hải Phòng'},
        {'id': '32', 'title': 'Thành phố Cần Thơ'},
        {'id': '04', 'title': 'Thành phố Huế'},
        {'id': '22', 'title': 'Tỉnh Đồng Nai'},
      ];
    }
  }

  /// Lấy danh sách Phường / Xã / Đặc khu theo `provinceId` (mã hoặc tên tỉnh) từ `vn-geo`.
  Future<List<Map<String, dynamic>>> getAdministratives({
    String? provinceId,
  }) async {
    try {
      if (provinceId == null || provinceId.trim().isEmpty) return [];
      final query = provinceId.trim().toLowerCase();
      final list = await _loadTree();

      final prov = list.firstWhere(
        (item) =>
            item['code']?.toString().toLowerCase() == query ||
            item['name']?.toString().toLowerCase() == query ||
            item['fullName']?.toString().toLowerCase() == query ||
            item['slug']?.toString().toLowerCase() == query,
        orElse: () => null,
      );

      if (prov != null && prov['wards'] is List) {
        final List<dynamic> wards = prov['wards'] as List<dynamic>;
        return wards.map((w) {
          final fullName = w['fullName']?.toString() ?? '';
          final shortTitle = fullName.isNotEmpty
              ? fullName.split(',').first.trim()
              : (w['name']?.toString() ?? '');
          return <String, dynamic>{
            'id': w['code']?.toString() ?? '',
            'title': shortTitle,
          };
        }).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Get Administratives (vn-geo) error: $e');
      return [];
    }
  }
}
