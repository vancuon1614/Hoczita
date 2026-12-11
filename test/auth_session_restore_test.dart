import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:hoczita_app/features/auth/providers/auth_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-key',
      httpClient: MockClient((_) async => http.Response('{}', 200)),
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
    );
  });

  tearDown(() async => Supabase.instance.dispose());

  test('restores a Supabase-only account without signing it out', () async {
    await Supabase.instance.client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-access-token',
        'refresh_token': 'test-refresh-token',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': '00000000-0000-0000-0000-000000000001',
          'aud': 'authenticated',
          'email': 'student@example.com',
          'app_metadata': {},
          'user_metadata': {'name': 'Học sinh thử nghiệm'},
          'created_at': '2026-12-06T00:00:00Z',
        },
      }),
    );

    final state = AuthState.initial();

    expect(state.status, AuthStatus.authenticated);
    expect(state.email, 'student@example.com');
    expect(state.username, 'Học sinh thử nghiệm');
    expect(Supabase.instance.client.auth.currentSession, isNotNull);
  });

  test('starts signed out when neither provider has a session', () {
    expect(AuthState.initial().status, AuthStatus.unauthenticated);
  });
}
