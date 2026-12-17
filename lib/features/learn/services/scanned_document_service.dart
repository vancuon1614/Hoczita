import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/xp_service.dart';
import '../models/scanned_document.dart';

class DuplicateDocumentTitleException implements Exception {
  const DuplicateDocumentTitleException();

  @override
  String toString() => 'Tên tài liệu đã tồn tại. Vui lòng chọn tên khác.';
}

class ScannedDocumentService {
  ScannedDocumentService._();
  static final ScannedDocumentService instance = ScannedDocumentService._();

  static const _cacheKey = 'hoczita_scanned_documents_cache';
  static const _bucketName = 'scanned-docs';
  static int _localIdCounter = 0;
  Future<void> _saveQueue = Future<void>.value();
  static final _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool isValidUuid(String id) => _uuidRegex.hasMatch(id);

  String _scopedCacheKey() {
    final supabase = SupabaseService.instance;
    if (supabase.isOfflineDemoMode) return '${_cacheKey}_demo';
    if (supabase.isConfigured) {
      final uid = supabase.client.auth.currentUser?.id;
      if (uid != null && uid.isNotEmpty) return '${_cacheKey}_$uid';
    }
    return '${_cacheKey}_guest';
  }

  Future<List<ScannedDocument>> getDocuments() async {
    final supabase = SupabaseService.instance;
    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final userId = supabase.client.auth.currentUser?.id;
        if (userId != null) {
          final rows = await supabase.client
              .from('scanned_documents')
              .select()
              .eq('user_id', userId)
              .order('created_at', ascending: false);

          final docs = (rows as List)
              .map(
                (e) => ScannedDocument.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();

          await _saveCache(docs);
          return docs;
        }
      } catch (e) {
        debugPrint('ScannedDocumentService.getDocuments remote error: $e');
      }
    }

    return _loadCache();
  }

  Future<ScannedDocument> saveDocument({
    required String title,
    required String subject,
    required String rawText,
    File? imageFile,
  }) {
    final ownerCacheKey = _scopedCacheKey();
    // Tuần tự hóa cả kiểm tra tên và ghi cache để hai lần bấm không cùng vượt qua.
    final operation = _saveQueue.then((_) {
      if (_scopedCacheKey() != ownerCacheKey) {
        throw StateError('Tài khoản đã thay đổi. Vui lòng lưu lại tài liệu.');
      }
      return _saveDocument(
        title: title,
        subject: subject,
        rawText: rawText,
        imageFile: imageFile,
      );
    });
    _saveQueue = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  static String _normalizeTitle(String title) =>
      title.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();

  Future<ScannedDocument> _saveDocument({
    required String title,
    required String subject,
    required String rawText,
    File? imageFile,
  }) async {
    final normalizedTitle = _normalizeTitle(title);
    if (normalizedTitle.isEmpty) {
      throw ArgumentError('Tên tài liệu không được để trống.');
    }
    final localDocuments = await _loadCache();
    final documents = await getDocuments();
    if ([
      ...localDocuments,
      ...documents,
    ].any((doc) => _normalizeTitle(doc.title) == normalizedTitle)) {
      throw const DuplicateDocumentTitleException();
    }
    final supabase = SupabaseService.instance;
    final now = DateTime.now();
    final localId = 'doc_${now.microsecondsSinceEpoch}_${_localIdCounter++}';
    String userId = 'demo_student';
    String? remoteImagePath;

    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final uid = supabase.client.auth.currentUser?.id;
        if (uid != null) {
          userId = uid;
          if (imageFile != null && await imageFile.exists()) {
            final storagePath = '$uid/$localId.jpg';
            await supabase.client.storage
                .from(_bucketName)
                .upload(storagePath, imageFile);
            remoteImagePath = storagePath;
          }

          final inserted = await supabase.client
              .from('scanned_documents')
              .insert({
                'user_id': uid,
                'title': title.trim(),
                'subject': subject.trim(),
                'raw_text': rawText.trim(),
                'image_path': remoteImagePath,
              })
              .select()
              .single();

          final doc = ScannedDocument.fromJson({
            ...Map<String, dynamic>.from(inserted),
            'local_image_path': imageFile?.path,
          });

          final cached = await _loadCache();
          cached.insert(0, doc);
          await _saveCache(cached);
          await XpService.instance.addXp(15, reason: 'save_scanned_document');
          return doc;
        }
      } catch (e) {
        // Database chặn cả trường hợp hai thiết bị cùng lưu một tên.
        if (e is PostgrestException && e.code == '23505') {
          if (remoteImagePath != null) {
            try {
              await supabase.client.storage.from(_bucketName).remove([
                remoteImagePath,
              ]);
            } catch (cleanupError) {
              debugPrint(
                'Không thể dọn ảnh của tài liệu bị trùng: $cleanupError',
              );
            }
          }
          throw const DuplicateDocumentTitleException();
        }
        debugPrint('ScannedDocumentService.saveDocument remote error: $e');
      }
    }

    final offlineDoc = ScannedDocument(
      id: localId,
      userId: userId,
      title: title.trim(),
      subject: subject.trim(),
      rawText: rawText.trim(),
      imagePath: remoteImagePath,
      localImagePath: imageFile?.path,
      createdAt: now,
    );

    final cached = await _loadCache();
    cached.insert(0, offlineDoc);
    await _saveCache(cached);
    await XpService.instance.addXp(15, reason: 'save_scanned_document_offline');
    return offlineDoc;
  }

  Future<void> deleteDocument(ScannedDocument doc) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('${_scopedCacheKey()}_math_work_${doc.id}');
    final cached = await _loadCache();
    cached.removeWhere((d) => d.id == doc.id);
    await _saveCache(cached);

    final supabase = SupabaseService.instance;
    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final uid = supabase.client.auth.currentUser?.id;
        if (uid != null) {
          if (doc.imagePath != null && doc.imagePath!.isNotEmpty) {
            await supabase.client.storage.from(_bucketName).remove([
              doc.imagePath!,
            ]);
          }
          if (isValidUuid(doc.id)) {
            await supabase.client
                .from('scanned_documents')
                .delete()
                .eq('id', doc.id)
                .eq('user_id', uid);
          }
        }
      } catch (e) {
        debugPrint('ScannedDocumentService.deleteDocument error: $e');
      }
    }
  }

  Future<String?> getSignedImageUrl(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return null;
    final supabase = SupabaseService.instance;
    if (supabase.isOfflineDemoMode || !supabase.isConfigured) return null;
    try {
      return await supabase.client.storage
          .from(_bucketName)
          .createSignedUrl(imagePath, 3600);
    } catch (e) {
      debugPrint('getSignedImageUrl error: $e');
      return null;
    }
  }

  // Bài làm lưu trên thiết bị, tách theo tài khoản như cache tài liệu.
  Future<String> getMathWork(ScannedDocument doc) async {
    final key = '${_scopedCacheKey()}_math_work_${doc.id}';
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key) ?? '';
  }

  Future<void> saveMathWork(ScannedDocument doc, String work) async {
    final key = '${_scopedCacheKey()}_math_work_${doc.id}';
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(key, work)) {
      throw StateError('Chưa thể lưu bài làm trên thiết bị.');
    }
  }

  Future<List<ScannedDocument>> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scopedCacheKey());
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      final docs = list
          .map((e) => ScannedDocument.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return docs;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCache(List<ScannedDocument> docs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _scopedCacheKey(),
      jsonEncode(docs.map((e) => e.toJson()).toList()),
    );
  }
}
