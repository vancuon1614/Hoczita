import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/game_interaction_provider.dart';
import '../../../core/services/supabase_service.dart';
import '../providers/auth_provider.dart';
import '../widgets/google_auth_button.dart';
import 'login_screen.dart';
import 'package:google_fonts/google_fonts.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  final Future<bool> Function(String email)? emailConfirmedChecker;
  final Duration pollInterval;
  final bool Function(DateTime signUpStartedAt)? existingGoogleAccountChecker;

  const RegisterScreen({
    super.key,
    this.emailConfirmedChecker,
    this.pollInterval = const Duration(seconds: 3),
    this.existingGoogleAccountChecker,
  });

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isAwaitingVerification = false;
  bool _isCheckingVerification = false;
  bool _hasRedirectedToLogin = false;
  bool _isGoogleSignUpInProgress = false;
  DateTime? _googleSignUpStartedAt;
  String? _pendingVerificationEmail;
  Timer? _verificationPollTimer;
  StreamSubscription<supa.AuthState>? _authSubscription;
  DateTime? _verificationStartedAt;
  dynamic _gameActiveNotifier;

  static const Duration _maxVerificationWait = Duration(minutes: 15);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _gameActiveNotifier = ref.read(isGameActiveProvider.notifier);
        _gameActiveNotifier?.state = true;
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _isAwaitingVerification &&
        !_hasRedirectedToLogin) {
      unawaited(_checkEmailVerificationNow());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopVerificationWatch();
    final notifier = _gameActiveNotifier;
    Future.microtask(() {
      try {
        notifier?.state = false;
      } catch (_) {}
    });
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _stopVerificationWatch() {
    _verificationPollTimer?.cancel();
    _verificationPollTimer = null;
    _authSubscription?.cancel();
    _authSubscription = null;
  }

  void _startVerificationWatch(String email) {
    _stopVerificationWatch();
    _verificationStartedAt = DateTime.now();
    setState(() {
      _isAwaitingVerification = true;
      _pendingVerificationEmail = email;
      _hasRedirectedToLogin = false;
    });

    // 1. Lắng nghe onAuthStateChange (trường hợp deep link mở app sau khi bấm mail)
    final service = SupabaseService.instance;
    if (!service.isOfflineDemoMode && service.isConfigured) {
      try {
        _authSubscription = service.client.auth.onAuthStateChange.listen((data) {
          final user = data.session?.user;
          if (user != null &&
              user.email?.trim().toLowerCase() == email &&
              user.emailConfirmedAt != null) {
            unawaited(_onEmailVerified(signOutFirst: true));
          }
        });
      } catch (_) {}
    }

    // 2. Polling định kỳ RPC check_email_confirmed (hoạt động cả khi xác nhận trên thiết bị/trình duyệt khác)
    _verificationPollTimer = Timer.periodic(widget.pollInterval, (_) {
      unawaited(_checkEmailVerificationNow());
    });
  }

  Future<void> _checkEmailVerificationNow() async {
    final email = _pendingVerificationEmail;
    if (!_isAwaitingVerification ||
        _hasRedirectedToLogin ||
        _isCheckingVerification ||
        email == null) {
      return;
    }

    final startedAt = _verificationStartedAt;
    if (startedAt != null &&
        DateTime.now().difference(startedAt) >= _maxVerificationWait) {
      _stopVerificationWatch();
      return;
    }

    _isCheckingVerification = true;
    try {
      final checker = widget.emailConfirmedChecker ??
          SupabaseService.instance.isEmailConfirmed;
      final confirmed = await checker(email);
      if (confirmed && mounted && !_hasRedirectedToLogin) {
        await _onEmailVerified(signOutFirst: false);
      }
    } finally {
      _isCheckingVerification = false;
    }
  }

  Future<void> _onEmailVerified({required bool signOutFirst}) async {
    if (_hasRedirectedToLogin || !mounted) return;
    _hasRedirectedToLogin = true;
    _stopVerificationWatch();

    if (signOutFirst) {
      try {
        await SupabaseService.instance.signOut();
      } catch (_) {}
    }
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Tài khoản đã được xác nhận! Mời bạn đăng nhập.'),
        backgroundColor: Color(0xFF047857),
        duration: Duration(seconds: 4),
      ),
    );

    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  void _handleRegister() async {
    if (_isAwaitingVerification) return;
    if (_formKey.currentState!.validate()) {
      final email = _emailController.text.trim().toLowerCase();
      final username = _usernameController.text.trim();
      final success = await ref.read(authProvider.notifier).signUp(
            email,
            _passwordController.text.trim(),
            username,
          );
      if (mounted) {
        if (success) {
          final messenger = ScaffoldMessenger.of(context);

          // Ghi nhớ tài khoản vừa đăng ký thành công
          try {
            final prefs = await SharedPreferences.getInstance();
            final currentList = prefs.getStringList('saved_user_emails_list') ?? [];
            if (!currentList.contains(email)) {
              currentList.add(email);
              await prefs.setStringList('saved_user_emails_list', currentList);
            }
            await prefs.setString('saved_user_email', email);
            await prefs.setString('username_$email', username);
          } catch (e) {
            debugPrint('Error saving registered account info: $e');
          }

          if (!mounted) return;
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Đã gửi email xác nhận! Vui lòng mở hộp thư và bấm liên kết xác nhận để tự động chuyển sang màn hình đăng nhập.',
              ),
              duration: Duration(seconds: 5),
            ),
          );
          _startVerificationWatch(email);
        } else {
          final errorMessage = ref.read(authProvider).errorMessage ?? 'Đăng ký thất bại.';
          _showErrorDialog(errorMessage);
        }
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Lỗi Đăng Ký'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Đồng ý'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleGoogleSignUp() async {
    if (_isAwaitingVerification) return;
    _isGoogleSignUpInProgress = true;
    _googleSignUpStartedAt =
        DateTime.now().toUtc().subtract(const Duration(seconds: 10));
    final ok = await ref
        .read(authProvider.notifier)
        .signInWithGoogle(forceAccountPicker: true);
    if (!mounted) return;
    if (!ok) {
      _isGoogleSignUpInProgress = false;
      final errorMessage =
          ref.read(authProvider).errorMessage ?? 'Đăng ký Google thất bại.';
      _showErrorDialog(errorMessage);
    }
  }

  Future<void> _handleGoogleAuthResult() async {
    final startedAt = _googleSignUpStartedAt ?? DateTime.now().toUtc();
    _isGoogleSignUpInProgress = false;

    bool isExisting = false;
    if (widget.existingGoogleAccountChecker != null) {
      isExisting = widget.existingGoogleAccountChecker!(startedAt);
    } else if (!SupabaseService.instance.isOfflineDemoMode &&
        SupabaseService.instance.isConfigured) {
      isExisting = SupabaseService.isExistingAccountForSignUp(
        SupabaseService.instance.client.auth.currentUser,
        signUpStartedAt: startedAt,
      );
    }

    if (isExisting) {
      // Tài khoản Google đã tồn tại -> đăng xuất ngay, KHÔNG chuyển về màn hình học tập và báo lỗi rõ ràng
      await ref.read(authProvider.notifier).signOut();
      if (!mounted) return;
      _showErrorDialog(
        'Tài khoản Google này đã tồn tại trong hệ thống. Vui lòng chuyển sang màn hình Đăng nhập để tiếp tục.',
      );
      return;
    }

    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == AuthStatus.authenticating;

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (previous?.status != AuthStatus.authenticated &&
          next.status == AuthStatus.authenticated &&
          mounted) {
        if (_isGoogleSignUpInProgress) {
          unawaited(_handleGoogleAuthResult());
        } else if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    });

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background soft shapes / bubbles (pupple chìm màu xanh)
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryLight.withValues(alpha: 0.5),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryLight.withValues(alpha: 0.35),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 300,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        // Brand Title Logo "HocZiTa"
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'ImageFolder/hzt.png',
                                width: 72,
                                height: 72,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'HocZiTa',
                                style: GoogleFonts.baloo2(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primary,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                    Text(
                      'Tạo tài khoản mới',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Đăng ký tài khoản để học tập và tích lũy điểm số.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(color: AppColors.textSecondary, fontSize: 11),
                    ),
                    SizedBox(height: 24),

                    // Username Input
                    TextFormField(
                      controller: _usernameController,
                      decoration: InputDecoration(
                        labelText: 'Tên người dùng (Username)',
                        prefixIcon: Icon(Icons.person_outline_rounded, color: AppColors.textSecondary),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Vui lòng nhập tên người dùng';
                        }
                        if (value.trim().length < 3) {
                          return 'Tên người dùng phải dài ít nhất 3 ký tự';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 20),

                    // Email Input
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                      decoration: InputDecoration(
                        labelText: 'Địa chỉ Email',
                        prefixIcon: Icon(Icons.email_outlined, color: AppColors.textSecondary),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Vui lòng nhập địa chỉ email';
                        }
                        final trimmed = value.trim();
                        if (trimmed.isEmpty) {
                          return 'Email không được chỉ chứa khoảng trắng';
                        }
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[a-zA-Z]{2,}$').hasMatch(trimmed)) {
                          return 'Email không hợp lệ (ví dụ: hocsinh@domain.com)';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 20),

                    // Password Input
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Mật khẩu',
                        prefixIcon: Icon(Icons.lock_outlined, color: AppColors.textSecondary),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Vui lòng nhập mật khẩu';
                        }
                        if (value.startsWith(' ') || value.endsWith(' ')) {
                          return 'Mật khẩu không được bắt đầu hoặc kết thúc bằng khoảng trắng';
                        }
                        if (value.length < 6) {
                          return 'Mật khẩu phải dài ít nhất 6 ký tự';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 20),

                    // Confirm Password Input
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Xác nhận mật khẩu',
                        prefixIcon: Icon(Icons.lock_outline, color: AppColors.textSecondary),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Vui lòng xác nhận mật khẩu';
                        }
                        if (value.startsWith(' ') || value.endsWith(' ')) {
                          return 'Mật khẩu không được bắt đầu hoặc kết thúc bằng khoảng trắng';
                        }
                        if (value != _passwordController.text) {
                          return 'Mật khẩu xác nhận không khớp';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 32),

                    // Waiting for email confirmation banner
                    if (_isAwaitingVerification && _pendingVerificationEmail != null) ...[
                      Container(
                        key: const Key('register-awaiting-verification-banner'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF93C5FD)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Đang chờ xác nhận email',
                                    style: GoogleFonts.baloo2(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF002D77),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Vui lòng mở hộp thư $_pendingVerificationEmail và bấm liên kết xác nhận từ Supabase. Màn hình sẽ tự động chuyển sang Đăng nhập ngay sau khi xác nhận.',
                              style: GoogleFonts.baloo2(
                                fontSize: 12.5,
                                color: const Color(0xFF1E3A8A),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // Register Button (240px wide, centered inside the 280px form)
                    Center(
                      child: SizedBox(
                        width: 240,
                        height: 50,
                        child: ElevatedButton(
                          key: const Key('register-submit-button'),
                          onPressed: (isLoading || _isAwaitingVerification)
                              ? null
                              : _handleRegister,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFF94A3B8),
                            disabledForegroundColor: Colors.white,
                          ),
                          child: isLoading
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : Text(
                                  _isAwaitingVerification
                                      ? 'Đang chờ xác nhận mail...'
                                      : 'Đăng ký tài khoản',
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    GoogleAuthButton(
                      label: 'Đăng ký với Google',
                      isLoading: isLoading || _isAwaitingVerification,
                      onPressed: _handleGoogleSignUp,
                    ),
                    SizedBox(height: 24),

                    // Login redirect
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Đã có tài khoản? ', style: GoogleFonts.baloo2(color: AppColors.textSecondary)),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                            );
                          },
                          child: Text(
                            'Đăng nhập ngay',
                            style: GoogleFonts.baloo2(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                  ],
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
