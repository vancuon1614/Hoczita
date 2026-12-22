import '../../../core/widgets/hocdi_avatar.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/services/supabase_service.dart';
import '../services/learning_progress_service.dart';
import 'widgets/week_checkin_row.dart';
import '../../game/views/daily_checkin_game_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../chat/views/chat_panel.dart';
import '../../../core/providers/game_interaction_provider.dart';
import 'ocr_study_scanner_screen.dart';
import 'scanned_documents_screen.dart';
import 'learning_dashboard_screen.dart';
import '../services/study_schedule_service.dart';

class LearnTab extends ConsumerWidget {
  const LearnTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    ref.listen(authProvider, (previous, next) {
      if (previous?.email != next.email) {
        StudyScheduleService.instance.syncNotifications();
      }
    });
    final username = authState.username ?? 'Chúc bạn học tập tốt';
    final isLoggedIn = authState.status == AuthStatus.authenticated;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. TOP HEADER CONTAINER (MATERIAL 3 VIBRANT COBALT GRADIENT)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF003B8E),
                    Color(0xFF0052D4),
                    Color(0xFF2563EB),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0047AB).withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -30,
                    right: -20,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -20,
                    left: 40,
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                      child: _buildGreetingHeader(
                        context,
                        username,
                        isLoggedIn,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. MAIN CONTENT (BELOW HEADER)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LearningDashboardScreen(
                    key: ValueKey('journey_${authState.email}'),
                    embedded: true,
                    studyTools: Column(
                      children: [
                        _buildDocumentTools(context),
                        if (isLoggedIn) ...[
                          const SizedBox(height: 12),
                          _buildCheckinCard(context, ref),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // HOCDI AI COMPANION CARD
                  if (isLoggedIn) ...[
                    _buildHocDiCard(context, ref),
                  ],

                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Header Greeting: Chào buổi sáng + Username + Point Badge
  Widget _buildGreetingHeader(
    BuildContext context,
    String username,
    bool isLoggedIn,
  ) {
    final hour = DateTime.now().hour;
    final greetingPrefix = hour < 12
        ? 'Chào buổi sáng,'
        : (hour < 18 ? 'Chào buổi chiều,' : 'Chào buổi tối,');

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                MediaQuery.textScalerOf(context).scale(15) > 18
                    ? 'Xin chào,'
                    : greetingPrefix,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.baloo2(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
              Text(
                '$username! 👋',
                style: GoogleFonts.baloo2(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: true,
              label: 'Mở thống kê học tập',
              child: Tooltip(
                message: 'Thống kê học tập',
                child: Material(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9999),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const LearningDashboardScreen(),
                      ),
                    ),
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        Icons.bar_chart_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (isLoggedIn) ...[
              const SizedBox(width: 8),
              const _HeaderScoreBadge(),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildCheckinCard(BuildContext context, WidgetRef ref) {
    return WeekCheckinRow(
      onPlayGame: () async {
        ref.read(isGameActiveProvider.notifier).state = true;
        try {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const DailyCheckinGameScreen(),
            ),
          );
        } finally {
          ref.read(isGameActiveProvider.notifier).state = false;
        }
      },
    );
  }

  /// HocDi AI Assistant Companion Card
  Widget _buildDocumentTools(BuildContext context) {
    Widget action(IconData icon, String label, Widget screen) {
      return Expanded(
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF0047AB),
            minimumSize: const Size(48, 72),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => screen),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFDBEAFE)),
      ),
      child: Row(
        children: [
          action(
            Icons.document_scanner_rounded,
            'Quét tài liệu',
            const OcrStudyScannerScreen(),
          ),
          Container(width: 1, height: 40, color: const Color(0xFFDBEAFE)),
          action(
            Icons.folder_open_rounded,
            'Kho tài liệu',
            const ScannedDocumentsScreen(),
          ),
        ],
      ),
    );
  }

  Widget _buildHocDiCard(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, AppColors.background],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HocdiAvatar(size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HocDi - Trợ Lý Học Tập',
                      style: GoogleFonts.baloo2(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF191C1E),
                      ),
                    ),
                    Text(
                      'Giải đáp bài học, gợi ý mẹo giải đố cho bạn!',
                      style: GoogleFonts.baloo2(
                        fontSize: 13,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Quick suggestion chips
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildQuickChip(
                context,
                ref,
                '📖 Hỏi từ vựng',
                initialPrompt: 'Nghĩa tiếng Anh của từ con mèo là gì?',
              ),
              _buildQuickChip(
                context,
                ref,
                '🧮 Gợi ý giải toán',
                initialPrompt: 'Phép cộng là gì?',
              ),
              _buildQuickChip(
                context,
                ref,
                '✨ Gửi lời động viên',
                initialPrompt: 'Gửi lời động viên cho mình nhé!',
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Modern Action Button to open ChatPanel
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9999),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0047AB),
                  Color(0xFF1E60D0),
                  Color(0xFF2563EB),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0047AB).withValues(alpha: 0.3),
                  offset: const Offset(0, 4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(9999),
                onTap: () => ChatPanel.show(context, ref),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.chat_bubble_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Trò chuyện với HocDi',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.baloo2(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChip(
    BuildContext context,
    WidgetRef ref,
    String text, {
    String? initialPrompt,
  }) {
    return InkWell(
      onTap: () => ChatPanel.show(context, ref, initialPrompt: initialPrompt),
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Text(
              text,
              style: GoogleFonts.baloo2(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0047AB),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Math Subject Card (from des.zip design)
}

class _HeaderScoreBadge extends StatefulWidget {
  const _HeaderScoreBadge();

  @override
  State<_HeaderScoreBadge> createState() => _HeaderScoreBadgeState();
}

class _HeaderScoreBadgeState extends State<_HeaderScoreBadge> {
  late Future<int> _scoreFuture;

  @override
  void initState() {
    super.initState();
    _scoreFuture = SupabaseService.instance.getTotalScore();
    LearningProgressService.instance.progressVersion.addListener(_refreshScore);
  }

  void _refreshScore() {
    if (!mounted) return;
    setState(() {
      _scoreFuture = SupabaseService.instance.getTotalScore();
    });
  }

  @override
  void dispose() {
    LearningProgressService.instance.progressVersion.removeListener(
      _refreshScore,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _scoreFuture,
      builder: (context, snapshot) {
        final points = snapshot.data ?? 0;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD97706).withValues(alpha: 0.15),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.stars_rounded,
                color: Color(0xFFF59E0B),
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                '$points',
                semanticsLabel: '$points điểm',
                style: GoogleFonts.baloo2(
                  color: const Color(0xFFB45309),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
