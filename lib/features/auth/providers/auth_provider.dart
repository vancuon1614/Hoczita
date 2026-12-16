import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;
import '../../../core/services/supabase_service.dart';

enum AuthStatus { unauthenticated, authenticating, authenticated }

class AuthState {
  final AuthStatus status;
  final String? email;
  final String? username;
  final String? errorMessage;
  final bool sessionInvalidated;

  AuthState({
    required this.status,
    this.email,
    this.username,
    this.errorMessage,
    this.sessionInvalidated = false,
  });

  factory AuthState.initial() {
    final service = SupabaseService.instance;

    if (service.hasSession) {
      return AuthState(
        status: AuthStatus.authenticated,
        email: service.currentUserEmail,
        username: service.currentUsername,
      );
    }

    return AuthState(status: AuthStatus.unauthenticated);
  }

  AuthState copyWith({
    AuthStatus? status,
    String? email,
    String? username,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      email: email ?? this.email,
      username: username ?? this.username,
      errorMessage: errorMessage,
      sessionInvalidated: sessionInvalidated,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  final SupabaseService _service = SupabaseService.instance;
  Future<void>? _sessionCheck;
  bool _disposed = false;
  bool _signingOut = false;

  Future<void> _syncProfileName() async {
    final dbName = await _service.fetchProfileUsername();
    if (_disposed || dbName == null || dbName.isEmpty) return;
    if (state.status == AuthStatus.authenticated && state.username != dbName) {
      state = state.copyWith(username: dbName);
    }
    final email = state.email?.trim().toLowerCase();
    if (email != null && email.isNotEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_user_name_$email', dbName);
      } catch (_) {}
    }
  }

  Future<void> refreshProfileName() => _syncProfileName();

  @override
  AuthState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    if (!_service.isOfflineDemoMode && _service.isConfigured) {
      try {
        final StreamSubscription<supa.AuthState>
        sub = _service.client.auth.onAuthStateChange.listen(
          (data) {
            if (data.event == supa.AuthChangeEvent.signedIn ||
                data.event == supa.AuthChangeEvent.tokenRefreshed) {
              if (_service.hasSession) {
                state = AuthState(
                  status: AuthStatus.authenticated,
                  email: _service.currentUserEmail,
                  username: _service.currentUsername,
                );
                unawaited(_syncProfileName());
              }
            } else if (data.event == supa.AuthChangeEvent.signedOut) {
              state = AuthState(
                status: AuthStatus.unauthenticated,
                sessionInvalidated:
                    !_signingOut &&
                    (state.status == AuthStatus.authenticated ||
                        state.sessionInvalidated),
              );
            }
          },
          onError: (Object error, StackTrace stack) {
            // Offline token refresh errors must not discard a cached session.
            debugPrint('Auth session stream temporarily unavailable');
          },
        );
        ref.onDispose(sub.cancel);
      } catch (_) {}
    }
    return AuthState.initial();
  }

  Future<void> checkCurrentSession() {
    return _sessionCheck ??= _validateSession().whenComplete(
      () => _sessionCheck = null,
    );
  }

  Future<void> _validateSession() async {
    if (_service.isOfflineDemoMode || !_service.hasSession) return;
    final auth = _service.client.auth;
    final userId = auth.currentUser?.id;
    bool isCurrent() => !_disposed && auth.currentUser?.id == userId;
    try {
      try {
        await auth.getUser().timeout(const Duration(seconds: 10));
      } on supa.AuthException catch (error) {
        if (!isCurrent()) return;
        if (!_isRevokedSession(error) &&
            (error.statusCode == '401' ||
                error.code == 'bad_jwt' ||
                error.code == 'invalid_jwt')) {
          await auth.refreshSession().timeout(const Duration(seconds: 10));
          if (!isCurrent()) return;
          await auth.getUser().timeout(const Duration(seconds: 10));
        } else {
          rethrow;
        }
      }
    } on supa.AuthException catch (error) {
      if (!isCurrent()) return;
      if (_isRevokedSession(error) ||
          error.statusCode == '401' ||
          error.code == 'bad_jwt' ||
          error.code == 'invalid_jwt') {
        // Clear persisted tokens even when the deleted account cannot log out remotely.
        final logout = auth.signOut(scope: supa.SignOutScope.local);
        state = AuthState(
          status: AuthStatus.unauthenticated,
          sessionInvalidated: true,
        );
        try {
          await logout.timeout(const Duration(seconds: 10));
        } catch (_) {
          // GoTrue removes the local session before contacting the server.
        }
      }
    } catch (_) {
      // A timeout or unavailable network is not evidence of a deleted account.
    }
  }

  bool _isRevokedSession(supa.AuthException error) {
    return const {
      'user_not_found',
      'user_banned',
      'session_not_found',
      'session_expired',
      'refresh_token_not_found',
      'refresh_token_already_used',
    }.contains(error.code);
  }

  Future<void> syncUserDataToCache({
    required String name,
    required String avatar,
    required int point,
    required String email,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_user_name_$email', name);
      await prefs.setString('cached_user_avatar_$email', avatar);
      await prefs.setInt('cached_user_point_$email', point);
      debugPrint('Synced user data to cache for: $email');
    } catch (e) {
      debugPrint('Error syncing user data to cache: $e');
    }
  }

  Future<bool> signIn(String email, String password) async {
    state = state.copyWith(status: AuthStatus.authenticating);
    try {
      final success = await _service.signIn(email: email, password: password);
      if (success) {
        state = AuthState(
          status: AuthStatus.authenticated,
          email: _service.currentUserEmail,
          username: _service.currentUsername,
        );
        return true;
      }

      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage:
            'Email hoặc mật khẩu không chính xác. Vui lòng kiểm tra lại.',
      );
      return false;
    } catch (e) {
      String errMsg = e.toString().replaceFirst('Exception: ', '');
      final lowerMsg = errMsg.toLowerCase();
      if (lowerMsg.contains('invalid login credentials') ||
          lowerMsg.contains('invalid_credentials') ||
          lowerMsg.contains('user not found')) {
        errMsg = 'Email hoặc mật khẩu không chính xác. Vui lòng kiểm tra lại.';
      } else if (lowerMsg.contains('email_not_confirmed') ||
          lowerMsg.contains('email not confirmed')) {
        errMsg =
            'Tài khoản đã được tạo nhưng chưa xác nhận Email. Bạn hãy check hòm thư để xác nhận, hoặc tắt tính năng bắt buộc xác nhận Email trên Supabase Dashboard nhé!';
      } else if (lowerMsg.contains('timeout') ||
          lowerMsg.contains('time out') ||
          lowerMsg.contains('timed out')) {
        errMsg = 'Kết nối đến máy chủ thất bại (quá thời gian chờ).';
      } else if (lowerMsg.contains('socketexception') ||
          lowerMsg.contains('failed host lookup') ||
          lowerMsg.contains('network_error') ||
          lowerMsg.contains('503')) {
        errMsg = 'Không có kết nối mạng hoặc máy chủ hiện đang bảo trì (503).';
      }
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: errMsg,
      );
      return false;
    }
  }

  Future<bool> signUp(String email, String password, String username) async {
    state = state.copyWith(status: AuthStatus.authenticating);
    try {
      final success = await _service.signUp(
        email: email,
        password: password,
        username: username,
      );
      if (success) {
        state = AuthState(status: AuthStatus.unauthenticated);
        return true;
      } else {
        state = AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: 'Đăng ký không thành công.',
        );
        return false;
      }
    } catch (e) {
      String errMsg = e.toString().replaceFirst('Exception: ', '');
      if (errMsg.toLowerCase().contains('already exists') ||
          errMsg.toLowerCase().contains('already registered')) {
        errMsg = 'Email này đã được đăng ký bởi một tài khoản khác.';
      }
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: errMsg,
      );
      return false;
    }
  }

  Future<bool> signInWithGoogle({bool forceAccountPicker = false}) async {
    state = state.copyWith(status: AuthStatus.authenticating);
    try {
      final launched = await _service.signInWithGoogle(
        forceAccountPicker: forceAccountPicker,
      );
      if (_service.isOfflineDemoMode && launched) {
        state = AuthState(
          status: AuthStatus.authenticated,
          email: _service.currentUserEmail,
          username: _service.currentUsername,
        );
        return true;
      }
      if (!launched) {
        state = AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage:
              'Không thể mở trang đăng nhập Google. Vui lòng thử lại.',
        );
        return false;
      }
      // Trình duyệt OAuth đã mở; khi redirect về app, onAuthStateChange sẽ cập nhật authenticated.
      state = AuthState(status: AuthStatus.unauthenticated);
      return true;
    } catch (e) {
      final errMsg = e.toString().replaceFirst('Exception: ', '');
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Đăng nhập Google thất bại: $errMsg',
      );
      return false;
    }
  }

  Future<void> signOut() async {
    _signingOut = true;
    try {
      await _service.signOut();
      state = AuthState(status: AuthStatus.unauthenticated);
    } finally {
      _signingOut = false;
    }
  }

  void enterDemoMode() {
    _service.enableOfflineDemoMode();
    state = AuthState(
      status: AuthStatus.authenticated,
      email: _service.currentUserEmail,
      username: _service.currentUsername,
    );
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
