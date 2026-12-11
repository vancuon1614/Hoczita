import 'dart:async';
import 'dart:ui' show SemanticsActionEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/tts_service.dart';

/// Tự động thoát ứng dụng trên Android khi người dùng không tương tác quá [timeout]
/// (mặc định 15 phút — ADR-09, Android-only theo ADR-10).
class AppInactivityGuard extends StatefulWidget {
  final Widget child;
  final Duration timeout;
  final Duration checkInterval;
  final VoidCallback? onTimeout;
  final DateTime Function()? nowProvider;

  const AppInactivityGuard({
    super.key,
    required this.child,
    this.timeout = const Duration(minutes: 15),
    this.checkInterval = const Duration(seconds: 30),
    this.onTimeout,
    this.nowProvider,
  });

  @override
  State<AppInactivityGuard> createState() => _AppInactivityGuardState();
}

class _AppInactivityGuardState extends State<AppInactivityGuard>
    with WidgetsBindingObserver {
  late DateTime _lastActivityAt;
  Timer? _checkTimer;
  bool _hasTriggeredTimeout = false;

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastActivityAt = _now();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    FocusManager.instance.addListener(_recordActivity);
    WidgetsBinding.instance.addSemanticsActionListener(_handleSemanticsAction);
    _startPeriodicCheck();
  }

  void _startPeriodicCheck() {
    _checkTimer?.cancel();
    final interval = widget.checkInterval <= widget.timeout
        ? widget.checkInterval
        : widget.timeout;
    _checkTimer = Timer.periodic(interval, (_) => _checkInactivity());
  }

  void _recordActivity() {
    if (_hasTriggeredTimeout) return;
    _lastActivityAt = _now();
  }

  bool _handleKeyEvent(KeyEvent event) {
    _recordActivity();
    return false;
  }

  void _handleSemanticsAction(SemanticsActionEvent event) {
    _recordActivity();
  }

  void _checkInactivity() {
    if (_hasTriggeredTimeout || !mounted) return;
    if (_now().difference(_lastActivityAt) >= widget.timeout) {
      _hasTriggeredTimeout = true;
      _checkTimer?.cancel();
      if (widget.onTimeout != null) {
        widget.onTimeout!();
      } else {
        unawaited(TtsService.instance.stopAll());
        SystemNavigator.pop();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkInactivity();
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    FocusManager.instance.removeListener(_recordActivity);
    WidgetsBinding.instance.removeSemanticsActionListener(
      _handleSemanticsAction,
    );
    WidgetsBinding.instance.removeObserver(this);
    _checkTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _recordActivity(),
      onPointerMove: (_) => _recordActivity(),
      child: widget.child,
    );
  }
}
