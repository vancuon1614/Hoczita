import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'hocdi_avatar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/chat/views/chat_panel.dart';
import '../providers/chat_context_provider.dart';
import '../providers/game_interaction_provider.dart';
import '../../main.dart';

class GlobalChatOverlay extends ConsumerStatefulWidget {
  final Widget child;
  const GlobalChatOverlay({super.key, required this.child});

  @override
  ConsumerState<GlobalChatOverlay> createState() => _GlobalChatOverlayState();
}

class _GlobalChatOverlayState extends ConsumerState<GlobalChatOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Offset _position = const Offset(300, 500); // vị trí mặc định ban đầu
  bool _initializedPosition = false;
  bool _isDragging = false;
  bool _isPanelOpen = false;

  late AnimationController _attentionController;
  bool _sleeping = false;
  bool _reduceMotion = false;
  Timer? _attentionTimer;

  @override
  void initState() {
    super.initState();
    _attentionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    _recordActivity();
  }

  bool _onKey(KeyEvent event) {
    _recordActivity();
    return false;
  }

  void _recordActivity() {
    _attentionTimer?.cancel();
    if (_sleeping && mounted) setState(() => _sleeping = false);
    _attentionTimer = Timer(const Duration(seconds: 30), () {
      if (mounted) setState(() => _sleeping = true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_reduceMotion) _attentionController.repeat(reverse: true);
    } else {
      if (state == AppLifecycleState.paused) {
        _attentionTimer?.cancel();
        setState(() => _sleeping = true);
      }
      _attentionController.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _attentionController.stop();
    } else if (!_attentionController.isAnimating) {
      _attentionController.repeat(reverse: true);
    }
    if (!_initializedPosition) {
      final size = MediaQuery.of(context).size;
      // Vị trí mặc định: sát cạnh phải, ngay phía trên bottom navigation bar
      _position = Offset(size.width - 76.0, size.height - 180.0);
      _initializedPosition = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _attentionTimer?.cancel();
    _attentionController.dispose();
    super.dispose();
  }

  void _snapToEdge(Size screenSize) {
    final isLeft = _position.dx < screenSize.width / 2;
    final targetX = isLeft ? 16.0 : screenSize.width - 76.0;
    final clampedY = _position.dy.clamp(60.0, screenSize.height - 140.0);

    setState(() {
      _position = Offset(targetX, clampedY);
    });
  }

  void _openPanel() async {
    _recordActivity();
    final navContext = rootNavigatorKey.currentContext;
    if (navContext == null) return;

    setState(() => _isPanelOpen = true);
    ref.read(hasChatHintProvider.notifier).state = false; // clear badge khi mở
    try {
      await ChatPanel.show(navContext, ref);
    } catch (e, st) {
      debugPrint('Error opening ChatPanel: $e\n$st');
    } finally {
      if (mounted) {
        setState(() => _isPanelOpen = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    // AI chatbot chỉ được xuất hiện khi người dùng đã đăng nhập thành công
    final isLoggedIn =
        authState.status == AuthStatus.authenticated && authState.email != null;
    final isDraggingInGame = ref.watch(isGameDraggingProvider);
    final isGameActive = ref.watch(isGameActiveProvider);
    final isSuppressed = isDraggingInGame || isGameActive;
    final hasHint = ref.watch(hasChatHintProvider);
    final isPanelOpenGlobal = ref.watch(isChatPanelOpenProvider);
    final isPanelOpen = _isPanelOpen || isPanelOpenGlobal;
    final screenSize = MediaQuery.of(context).size;
    final animate =
        isLoggedIn && !isPanelOpen && !isSuppressed && !_reduceMotion;
    if (animate && !_attentionController.isAnimating) {
      _attentionController.repeat(reverse: true);
    } else if (!animate && _attentionController.isAnimating) {
      _attentionController.stop();
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _recordActivity(),
      onPointerMove: (event) {
        if (event.down) _recordActivity();
      },
      onPointerSignal: (_) => _recordActivity(),
      child: Stack(
        children: [
          widget.child,
          if (isLoggedIn && !isPanelOpen)
            AnimatedPositioned(
              duration: _isDragging
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              left: _position.dx,
              top: _position.dy,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: isSuppressed ? 0.0 : 1.0,
                child: IgnorePointer(
                  ignoring:
                      isSuppressed, // ẩn hoàn toàn và không nhận chạm khi đang thao tác mini-game
                  child: GestureDetector(
                    onPanStart: (_) => setState(() => _isDragging = true),
                    onPanUpdate: (details) {
                      setState(() {
                        _position += details.delta;
                      });
                    },
                    onPanEnd: (_) {
                      setState(() => _isDragging = false);
                      _snapToEdge(screenSize);
                    },
                    onTap: _openPanel,
                    child: Semantics(
                      button: true,
                      label: 'Mở trò chuyện với HocDi',
                      value: _sleeping ? 'Đang ngủ' : 'Đang suy ngẫm',
                      onTap: _openPanel,
                      child: ExcludeSemantics(
                        child: SizedBox(
                          width: 64,
                          height: 64,
                          child: TickerMode(
                            enabled: !isSuppressed,
                            child: AnimatedBuilder(
                              animation: _attentionController,
                              builder: (context, _) => HocdiAvatar(
                                key: ValueKey(
                                  _sleeping
                                      ? 'hocdi-sleeping'
                                      : 'hocdi-thinking',
                                ),
                                sleeping: _sleeping,
                                phase: _reduceMotion
                                    ? 0.5
                                    : _attentionController.value,
                                hasHint: hasHint,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
