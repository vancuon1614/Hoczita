import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:hoczita_app/features/auth/providers/auth_provider.dart';
import 'package:hoczita_app/features/auth/views/login_screen.dart';
import 'package:hoczita_app/main.dart';
import 'package:hoczita_app/core/widgets/auth_sync_listener.dart';

const _user = {
  'id': '00000000-0000-0000-0000-000000000001',
  'aud': 'authenticated',
  'email': 'student@example.com',
  'app_metadata': <String, dynamic>{},
  'user_metadata': {'username': 'Học sinh'},
  'created_at': '2026-12-16T00:00:00Z',
};

Map<String, dynamic> _session() => {
  'access_token': 'test-access-token',
  'refresh_token': 'test-refresh-token',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': _user,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var deleted = false;
  var offline = false;
  var expired = false;
  var refreshRevoked = false;
  var serverUnavailable = false;
  var userRequests = 0;
  Completer<http.Response>? pendingUser;

  setUp(() async {
    deleted = false;
    offline = false;
    expired = false;
    refreshRevoked = false;
    serverUnavailable = false;
    userRequests = 0;
    pendingUser = null;
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-key',
      httpClient: MockClient((request) async {
        if (offline) throw const SocketException('No connection');
        if (request.url.path.endsWith('/user')) {
          userRequests++;
          if (pendingUser != null) return pendingUser!.future;
          if (serverUnavailable) return http.Response('{}', 503);
          if (deleted) {
            return http.Response(
              jsonEncode({
                'error_code': 'user_not_found',
                'msg': 'User not found',
              }),
              403,
              headers: {'content-type': 'application/json'},
            );
          }
          if (expired) {
            return http.Response(
              jsonEncode({'error_code': 'bad_jwt', 'msg': 'JWT expired'}),
              401,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(_user),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path.endsWith('/token')) {
          if (refreshRevoked) {
            return http.Response(
              jsonEncode({
                'error_code': 'refresh_token_not_found',
                'msg': 'Refresh token not found',
              }),
              400,
              headers: {'content-type': 'application/json'},
            );
          }
          expired = false;
          return http.Response(
            jsonEncode(_session()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          '{}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
    );
    await Supabase.instance.client.auth.setInitialSession(
      jsonEncode(_session()),
    );
  });

  tearDown(() async => Supabase.instance.dispose());

  test(
    'a deleted account clears cached session and authenticated state',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(authProvider).status, AuthStatus.authenticated);
      deleted = true;
      await Future<void>.sync(
        container.read(authProvider.notifier).checkCurrentSession,
      );
      expect(container.read(authProvider).status, AuthStatus.unauthenticated);
      expect(container.read(authProvider).email, isNull);
      expect(Supabase.instance.client.auth.currentSession, isNull);
    },
  );

  test('a valid remote account retains its session', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await Future<void>.sync(
      container.read(authProvider.notifier).checkCurrentSession,
    );
    expect(container.read(authProvider).status, AuthStatus.authenticated);
    expect(container.read(authProvider).email, 'student@example.com');
    expect(Supabase.instance.client.auth.currentSession, isNotNull);
  });

  test('a network failure does not erase a valid cached session', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(authProvider);
    offline = true;
    await Future<void>.sync(
      container.read(authProvider.notifier).checkCurrentSession,
    );
    expect(container.read(authProvider).status, AuthStatus.authenticated);
    expect(Supabase.instance.client.auth.currentSession, isNotNull);
  });

  test(
    'an expired access token refreshes before deciding the account is deleted',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(authProvider);
      expired = true;
      await Future<void>.sync(
        container.read(authProvider.notifier).checkCurrentSession,
      );
      expect(expired, isFalse);
      expect(container.read(authProvider).status, AuthStatus.authenticated);
    },
  );

  test('a revoked refresh token ends the cached session', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(authProvider);
    expired = true;
    refreshRevoked = true;
    await Future<void>.sync(
      container.read(authProvider.notifier).checkCurrentSession,
    );
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
    expect(Supabase.instance.client.auth.currentSession, isNull);
  });

  test('server maintenance does not invalidate a cached session', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    serverUnavailable = true;
    await container.read(authProvider.notifier).checkCurrentSession();
    expect(container.read(authProvider).status, AuthStatus.authenticated);
    expect(container.read(authProvider).sessionInvalidated, isFalse);
  });

  test('manual logout does not request forced-login recovery', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).signOut();
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
    expect(container.read(authProvider).sessionInvalidated, isFalse);
  });

  test('concurrent checks share one remote validation', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    pendingUser = Completer<http.Response>();
    final notifier = container.read(authProvider.notifier);
    final first = notifier.checkCurrentSession();
    final second = notifier.checkCurrentSession();
    pendingUser!.complete(
      http.Response(
        jsonEncode(_user),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    await Future.wait([first, second]);
    expect(userRequests, 1);
  });

  test(
    'a late deleted-user response cannot sign out a different account',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      pendingUser = Completer<http.Response>();
      final validation = container
          .read(authProvider.notifier)
          .checkCurrentSession();
      final otherSession = _session();
      otherSession['user'] = {
        ..._user,
        'id': 'another-user',
        'email': 'other@example.com',
      };
      await Supabase.instance.client.auth.setInitialSession(
        jsonEncode(otherSession),
      );
      pendingUser!.complete(
        http.Response(
          jsonEncode({'error_code': 'user_not_found', 'msg': 'User not found'}),
          403,
        ),
      );
      await validation;
      expect(Supabase.instance.client.auth.currentUser?.id, 'another-user');
      expect(container.read(authProvider).sessionInvalidated, isFalse);
    },
  );

  testWidgets('authentication after forced logout resumes the main app', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    var restored = 0;
    var invalidated = 0;
    deleted = true;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: AuthSyncListener(
          onSessionInvalidated: () => invalidated++,
          onSessionRestored: () => restored++,
          child: const MaterialApp(home: SizedBox.shrink()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(invalidated, 1);
    deleted = false;
    await container
        .read(authProvider.notifier)
        .signIn('student@example.com', 'password');
    await tester.pumpAndSettle();
    expect(restored, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('reopening with a deleted account returns to login', (
    tester,
  ) async {
    deleted = true;
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(rootNavigatorKey.currentState!.canPop(), isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 11));
  });

  for (final resume in [false, true]) {
    testWidgets(
      resume
          ? 'resuming detects a deleted account'
          : 'foreground checks remove protected routes after account deletion',
      (tester) async {
        await tester.pumpWidget(const ProviderScope(child: MyApp()));
        await tester.pump(const Duration(milliseconds: 100));
        rootNavigatorKey.currentState!.pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Protected lesson')),
          ),
          (_) => false,
        );
        await tester.pumpAndSettle();
        if (resume) {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.hidden,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          deleted = true;
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.hidden,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pump(const Duration(milliseconds: 100));
        } else {
          deleted = true;
          await tester.pump(const Duration(seconds: 31));
        }
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Protected lesson'), findsNothing);
        expect(rootNavigatorKey.currentState!.canPop(), isFalse);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
      },
    );
  }
}
