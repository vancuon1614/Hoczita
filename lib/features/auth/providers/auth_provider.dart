import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/supabase_service.dart';

enum AuthStatus { unauthenticated, authenticating, authenticated }

class AuthState {
  final AuthStatus status;
  final String? email;
  final String? username;
  final String? errorMessage;

  AuthState({
    required this.status,
    this.email,
    this.username,
    this.errorMessage,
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
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  final SupabaseService _service = SupabaseService.instance;

  @override
  AuthState build() {
    return AuthState.initial();
  }

  void checkCurrentSession() {
    if (_service.hasSession) {
      state = AuthState(
        status: AuthStatus.authenticated,
        email: _service.currentUserEmail,
        username: _service.currentUsername,
      );
    } else {
      state = AuthState(status: AuthStatus.unauthenticated);
    }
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

  Future<void> signOut() async {
    await _service.signOut();
    state = AuthState(status: AuthStatus.unauthenticated);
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
