import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/auth/providers/auth_provider.dart';
import 'package:hoczita_app/features/auth/views/login_screen.dart';
import 'package:hoczita_app/features/auth/views/register_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('SignUp duplicate email guard & email verification redirect', () {
    test('isDuplicateSignUpUser detects empty identities returned by Supabase anti-enumeration', () {
      expect(SupabaseService.isDuplicateSignUpUser(null), isFalse);

      final duplicateFakeUser = User(
        id: 'fake-id',
        appMetadata: const {},
        userMetadata: const {},
        aud: 'authenticated',
        createdAt: '2026-12-16T00:00:00.000Z',
        identities: const [],
      );
      expect(SupabaseService.isDuplicateSignUpUser(duplicateFakeUser), isTrue);

      final freshUser = User(
        id: 'real-id',
        appMetadata: const {},
        userMetadata: const {},
        aud: 'authenticated',
        createdAt: '2026-12-16T00:00:00.000Z',
        identities: [
          UserIdentity(
            id: 'ident-1',
            userId: 'real-id',
            identityData: const {'email': 'new@example.com'},
            identityId: 'ident-1',
            provider: 'email',
            createdAt: '2026-12-16T00:00:00.000Z',
            lastSignInAt: '2026-12-16T00:00:00.000Z',
          ),
        ],
      );
      expect(SupabaseService.isDuplicateSignUpUser(freshUser), isFalse);
    });

    test('AuthNotifier.signUp rejects duplicate email with Vietnamese message in offline mode', () async {
      SupabaseService.instance.enableOfflineDemoMode();
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authProvider.notifier);
      final first = await notifier.signUp('dup_check@example.com', '123456', 'Tester');
      expect(first, isTrue);

      final second = await notifier.signUp('dup_check@example.com', '123456', 'Tester');
      expect(second, isFalse);
      expect(
        container.read(authProvider).errorMessage,
        'Email này đã được đăng ký bởi một tài khoản khác.',
      );
    });

    testWidgets(
      'RegisterScreen stays on screen after signUp and auto-navigates to Login once email is confirmed',
      (tester) async {
        SupabaseService.instance.enableOfflineDemoMode();
        bool emailConfirmed = false;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RegisterScreen(
                              pollInterval: const Duration(milliseconds: 200),
                              emailConfirmedChecker: (_) async => emailConfirmed,
                            ),
                          ),
                        );
                      },
                      child: const Text('MockLoginScreen'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        // Navigate from MockLoginScreen -> RegisterScreen
        await tester.tap(find.text('MockLoginScreen'));
        await tester.pumpAndSettle();
        expect(find.byType(RegisterScreen), findsOneWidget);

        // Fill form
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'HocSinhMoi');
        await tester.enterText(fields.at(1), 'verify_flow@example.com');
        await tester.enterText(fields.at(2), '123456');
        await tester.enterText(fields.at(3), '123456');
        await tester.pump();

        // Tap Register
        final submitBtn = find.byKey(const Key('register-submit-button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump();

        // Must STILL stay on RegisterScreen showing awaiting verification banner
        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(
          find.byKey(const Key('register-awaiting-verification-banner')),
          findsOneWidget,
        );
        expect(find.text('Đang chờ xác nhận email'), findsOneWidget);
        expect(find.text('MockLoginScreen'), findsNothing);

        // Poll while still unconfirmed -> remains on RegisterScreen
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(RegisterScreen), findsOneWidget);

        // Simulate user confirming Supabase email -> next poll auto-redirects back to Login
        emailConfirmed = true;
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(RegisterScreen), findsNothing);
        expect(find.text('MockLoginScreen'), findsOneWidget);
        expect(
          find.text('Tài khoản đã được xác nhận! Mời bạn đăng nhập.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'LoginScreen and RegisterScreen render Google auth button and complete Google sign-in',
      (tester) async {
        SupabaseService.instance.enableOfflineDemoMode();
        await SupabaseService.instance.signOut();

        // 1. LoginScreen Google button
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      },
                      child: const Text('MockHome'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('MockHome'));
        await tester.pumpAndSettle();
        final loginGoogleBtn = find.byKey(const Key('google-auth-button'));
        expect(loginGoogleBtn, findsOneWidget);
        expect(find.text('Tiếp tục với Google'), findsOneWidget);

        await tester.ensureVisible(loginGoogleBtn);
        await tester.tap(loginGoogleBtn);
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsNothing);
        expect(find.text('MockHome'), findsOneWidget);

        // 2. RegisterScreen Google button with EXISTING Google account -> blocks & shows error, does NOT redirect
        await SupabaseService.instance.signOut();
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RegisterScreen(
                              existingGoogleAccountChecker: (_) => true,
                            ),
                          ),
                        );
                      },
                      child: const Text('MockHome2'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('MockHome2'));
        await tester.pumpAndSettle();
        final regGoogleBtn = find.byKey(const Key('google-auth-button'));
        expect(regGoogleBtn, findsOneWidget);
        expect(find.text('Đăng ký với Google'), findsOneWidget);

        await tester.ensureVisible(regGoogleBtn);
        await tester.tap(regGoogleBtn);
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(find.text('MockHome2'), findsNothing);
        expect(
          find.textContaining('Tài khoản Google này đã tồn tại trong hệ thống'),
          findsOneWidget,
        );
      },
    );

    test('isExistingAccountForSignUp distinguishes existing vs newly created Google user', () {
      final startedAt = DateTime.utc(2026, 12, 16, 10, 0, 0);

      final existingUser = User(
        id: 'old-id',
        appMetadata: const {},
        userMetadata: const {},
        aud: 'authenticated',
        createdAt: '2026-12-10T08:00:00.000Z',
        lastSignInAt: '2026-12-16T10:00:05.000Z',
      );
      expect(
        SupabaseService.isExistingAccountForSignUp(
          existingUser,
          signUpStartedAt: startedAt,
        ),
        isTrue,
      );

      final newUser = User(
        id: 'new-id',
        appMetadata: const {},
        userMetadata: const {},
        aud: 'authenticated',
        createdAt: '2026-12-16T10:00:05.000Z',
        lastSignInAt: '2026-12-16T10:00:05.000Z',
      );
      expect(
        SupabaseService.isExistingAccountForSignUp(
          newUser,
          signUpStartedAt: startedAt,
        ),
        isFalse,
      );
    });
  });
}
