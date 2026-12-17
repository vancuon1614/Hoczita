import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/learn/providers/checkin_provider.dart';
import '../../features/chat/services/chat_service.dart';

/// Bọc quanh MaterialApp (ở main.dart) để tự động reset các provider
/// phụ thuộc user (checkin, v.v...) mỗi khi tài khoản đăng nhập thay đổi.
class AuthSyncListener extends ConsumerStatefulWidget {
  final Widget child;
  final VoidCallback? onSessionInvalidated;
  final VoidCallback? onSessionRestored;
  const AuthSyncListener({
    super.key,
    required this.child,
    this.onSessionInvalidated,
    this.onSessionRestored,
  });

  @override
  ConsumerState<AuthSyncListener> createState() => _AuthSyncListenerState();
}

class _AuthSyncListenerState extends ConsumerState<AuthSyncListener>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _recovering = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startChecks();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkSession());
  }

  void _checkSession() {
    if (mounted) {
      unawaited(ref.read(authProvider.notifier).checkCurrentSession());
    }
  }

  void _startChecks() {
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkSession(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (state == AppLifecycleState.resumed) {
      _startChecks();
      _checkSession();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.email != next.email) {
        ref.invalidate(checkinProvider);
        ref.invalidate(chatHistoryProvider);
      }
      if (next.sessionInvalidated && !_recovering) {
        _recovering = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ref.read(authProvider).sessionInvalidated) {
            widget.onSessionInvalidated?.call();
          }
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      } else if (_recovering && next.status == AuthStatus.authenticated) {
        _recovering = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              ref.read(authProvider).status == AuthStatus.authenticated) {
            widget.onSessionRestored?.call();
          }
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    });
    return widget.child;
  }
}
