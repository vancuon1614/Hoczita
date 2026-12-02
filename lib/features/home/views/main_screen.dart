import 'package:flutter/material.dart';
import '../../learn/providers/checkin_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/views/login_screen.dart';
import '../../learn/views/learn_tab.dart';
import '../../game/views/game_tab.dart';
import '../../profile/views/profile_tab.dart';
import '../../../core/widgets/tts_setup_dialog.dart';
import 'package:google_fonts/google_fonts.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final List<bool> _isHovered = [false, false, false];

  final List<Widget> _tabs = [
    const LearnTab(),
    const GameTab(),
    const ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(checkinProvider.notifier).refreshStatus();
      TtsSetupDialog.checkAndShow(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(checkinProvider.notifier).refreshStatus();
    }
  }

  void _onItemTapped(int index) {
    final authState = ref.read(authProvider);
    final isLoggedIn = authState.status == AuthStatus.authenticated;

    // Phân quyền cho Guest (Chỉ được học, không được vào Game & Account)
    if (index > 0 && !isLoggedIn) {
      _showLoginRequirementDialog();
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  void _showLoginRequirementDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(32),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(32),
              topRight: Radius.circular(32),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: AppColors.sunsetGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Tính Năng Giới Hạn',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 21,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'Để tham gia chơi Game tích điểm và xuất hiện trên Bảng xếp hạng thành viên, bạn cần phải đăng nhập tài khoản.',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Text(
                        'Để sau',
                        style: GoogleFonts.baloo2(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const LoginScreen()),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(
                          'Đăng nhập',
                          style: GoogleFonts.baloo2(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated && previous?.status == AuthStatus.authenticated) {
        setState(() {
          _selectedIndex = 0;
        });
      }
    });

    final authState = ref.watch(authProvider);
    final isLoggedIn = authState.status == AuthStatus.authenticated;

    return Scaffold(
      extendBody: false,
      body: IndexedStack(
        index: _selectedIndex,
        children: _tabs,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: const Color(0xFFE2E8F0).withValues(alpha: 0.8),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                  spreadRadius: -2,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTabItem(
                  index: 0,
                  icon: Icons.menu_book_rounded,
                  label: 'Học tập',
                  isSelected: _selectedIndex == 0,
                  isHovered: _isHovered[0],
                  isLocked: false,
                ),
                _buildTabItem(
                  index: 1,
                  icon: Icons.sports_esports_rounded,
                  label: 'Trò chơi',
                  isSelected: _selectedIndex == 1,
                  isHovered: _isHovered[1],
                  isLocked: !isLoggedIn,
                  badge: !isLoggedIn
                      ? Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 8,
                            minHeight: 8,
                          ),
                        )
                      : null,
                ),
                _buildTabItem(
                  index: 2,
                  icon: Icons.person_rounded,
                  label: 'Tài khoản',
                  isSelected: _selectedIndex == 2,
                  isHovered: _isHovered[2],
                  isLocked: !isLoggedIn,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isSelected,
    required bool isHovered,
    required bool isLocked,
    Widget? badge,
  }) {
    final showWarning = isLocked && isHovered;
    final activeColor = showWarning 
        ? Colors.white 
        : (isSelected ? Colors.white : AppColors.textSecondary.withValues(alpha: 0.7));

    return Expanded(
      child: MouseRegion(
        cursor: isLocked ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered[index] = true),
        onExit: (_) => setState(() => _isHovered[index] = false),
        child: GestureDetector(
          onTap: () => _onItemTapped(index),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  transform: Matrix4.translationValues(
                    0,
                    isSelected ? -4 : (isHovered ? (isLocked ? -1 : -2) : 0),
                    0,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        width: isSelected ? 56 : (isHovered ? 44 : 0),
                        height: isSelected ? 34 : (isHovered ? 34 : 0),
                        decoration: BoxDecoration(
                          gradient: showWarning
                              ? const LinearGradient(colors: [Color(0xFFF43F5E), Color(0xFFE11D48)])
                              : (isSelected ? AppColors.primaryGradient : null),
                          color: (showWarning || isSelected)
                              ? null
                              : (isHovered ? AppColors.primary.withValues(alpha: 0.08) : Colors.transparent),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  )
                                ]
                              : (showWarning 
                                  ? [
                                      BoxShadow(
                                        color: AppColors.error.withValues(alpha: 0.25),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      )
                                    ]
                                  : null),
                        ),
                      ),
                      AnimatedScale(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutBack,
                        scale: isSelected ? 1.08 : (isHovered ? 1.05 : 1.0),
                        child: Icon(
                          showWarning ? Icons.lock_outline_rounded : icon,
                          color: activeColor,
                          size: 22,
                        ),
                      ),
                      if (badge != null && !showWarning)
                        Positioned(
                          right: -4,
                          top: -4,
                          child: badge,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: GoogleFonts.baloo2(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary.withValues(alpha: 0.7),
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
