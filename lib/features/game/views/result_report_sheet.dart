import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hoczita_app/core/theme/app_theme.dart';
import 'package:hoczita_app/features/game/utils/game_rating_logic.dart';
import 'common/mini_game_rank_banner.dart';

class ResultReportSheet extends StatelessWidget {
  final GameType gameType;
  final int starCount;
  final Duration elapsedTime;
  final VoidCallback onReplay;
  final VoidCallback onGoHome;
  final Widget? customMiddleWidget;
  final Color? accentColor;
  final bool showStars;
  final String? gameName;
  final String? gameTitle;
  final int? score;

  const ResultReportSheet({
    super.key,
    required this.gameType,
    required this.starCount,
    required this.elapsedTime,
    required this.onReplay,
    required this.onGoHome,
    this.customMiddleWidget,
    this.accentColor,
    this.showStars = true,
    this.gameName,
    this.gameTitle,
    this.score,
  });

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    // Tween animation for scaling and fading in
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.8 + (0.2 * value),
            child: child,
          ),
        );
      },
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F9FC),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Trophy Icon
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: Color.lerp(const Color(0xFFFFF9E6), accentColor ?? Colors.amber, 0.3)!,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    '🏆',
                    style: TextStyle(fontSize: 42),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Title
              Text(
                resolveReportTitle(starCount),
                style: GoogleFonts.baloo2(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              
              // Subtitle
              Text(
                resolveReportSubtitle(gameType),
                style: GoogleFonts.baloo2(
                  fontSize: 18,
                  color: const Color(0xFF334155),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              if (customMiddleWidget != null) ...[
                customMiddleWidget!,
                const SizedBox(height: 16),
              ],
              
              if (showStars) ...[
                // Stars
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    bool earned = index < starCount;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Icon(
                        earned ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: earned ? Colors.amber : Colors.grey.shade300,
                        size: 48,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
              ],

              if (gameName != null) ...[
                MiniGameRankBanner(
                  emphasized: true,
                  gameName: gameName!,
                  gameTitle: gameTitle ?? (gameType == GameType.zip ? 'Đường Số Diệu Kỳ' : 'Magic Words'),
                  currentScore: score,
                  isEnglish: gameType == GameType.wend,
                ),
                const SizedBox(height: 16),
              ],
              
              if (score != null && score! > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Điểm đạt được: +$score Điểm',
                        style: GoogleFonts.baloo2(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Time
              Text(
                "Thời gian hoàn thành: ${_formatDuration(elapsedTime)}",
                style: GoogleFonts.baloo2(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              
              // Buttons
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onReplay,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    "Chơi Lại",
                    style: GoogleFonts.baloo2(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onGoHome,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                child: Text(
                  "Về Trang Chủ",
                  style: GoogleFonts.baloo2(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
