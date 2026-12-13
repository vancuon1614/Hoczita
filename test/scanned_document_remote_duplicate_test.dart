import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hoczita_app/features/learn/services/scanned_document_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const uid = '00000000-0000-0000-0000-000000000001';
  const jsonHeaders = {'content-type': 'application/json; charset=utf-8'};
  var existing = <Map<String, dynamic>>[];
  var uploads = 0;
  var inserts = 0;
  var removedPaths = <String>[];
  late Directory directory;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    existing = [];
    uploads = 0;
    inserts = 0;
    removedPaths = [];
    directory = await Directory.systemTemp.createTemp('document_duplicate_');
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-key',
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
      httpClient: MockClient((request) async {
        if (request.url.path == '/rest/v1/scanned_documents') {
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode(existing),
              200,
              headers: jsonHeaders,
              request: request,
            );
          }
          if (request.method == 'POST') {
            inserts++;
            return http.Response(
              jsonEncode({
                'code': '23505',
                'message': 'duplicate key value violates unique constraint',
                'details': 'idx_scanned_documents_user_normalized_title',
                'hint': null,
              }),
              409,
              headers: jsonHeaders,
              request: request,
            );
          }
        }
        if (request.method == 'POST' &&
            request.url.path.startsWith('/storage/v1/object/scanned-docs/')) {
          uploads++;
          return http.Response(
            '{"Key":"scanned-docs/image.jpg"}',
            200,
            headers: jsonHeaders,
            request: request,
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/storage/v1/object/scanned-docs') {
          removedPaths = List<String>.from(
            (jsonDecode(request.body) as Map)['prefixes'] as List,
          );
          return http.Response(
            '[]',
            200,
            headers: jsonHeaders,
            request: request,
          );
        }
        throw StateError(
          'Unexpected request: ${request.method} ${request.url.path}',
        );
      }),
    );
    await Supabase.instance.client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-access-token',
        'refresh_token': 'test-refresh-token',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': uid,
          'aud': 'authenticated',
          'email': 'student@example.com',
          'app_metadata': {},
          'user_metadata': {},
          'created_at': '2026-12-13T00:00:00Z',
        },
      }),
    );
  });
  tearDown(() async {
    await Supabase.instance.dispose();
    await directory.delete(recursive: true);
  });

  test(
    'server title conflict removes new upload and never saves offline fallback',
    () async {
      final image = File('${directory.path}/scan.jpg');
      await image.writeAsBytes([1, 2, 3]);
      await expectLater(
        ScannedDocumentService.instance.saveDocument(
          title: 'Unit 1',
          subject: 'Tiếng Anh',
          rawText: 'Apple',
          imageFile: image,
        ),
        throwsA(isA<DuplicateDocumentTitleException>()),
      );
      expect(uploads, 1);
      expect(inserts, 1);
      expect(removedPaths, hasLength(1));
      expect(removedPaths.single, startsWith('$uid/doc_'));
      final prefs = await SharedPreferences.getInstance();
      final cache = jsonDecode(
        prefs.getString('hoczita_scanned_documents_cache_$uid')!,
      );
      expect(cache, isEmpty);
      expect(prefs.getInt('hoczita_user_xp_$uid') ?? 0, 0);
    },
  );

  test('existing remote title is blocked before uploading an image', () async {
    existing = [
      {
        'id': '00000000-0000-0000-0000-000000000002',
        'user_id': uid,
        'title': 'Unit 1',
        'subject': 'Tiếng Anh',
        'raw_text': 'Apple',
        'created_at': '2026-12-13T00:00:00Z',
      },
    ];
    await expectLater(
      ScannedDocumentService.instance.saveDocument(
        title: ' UNIT  1 ',
        subject: 'Tiếng Anh',
        rawText: 'Cat',
      ),
      throwsA(isA<DuplicateDocumentTitleException>()),
    );
    expect(uploads, 0);
    expect(inserts, 0);
  });
}
