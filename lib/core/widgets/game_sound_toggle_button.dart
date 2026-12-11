import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/tts_service.dart';

/// Nút công tắc bật / tắt giọng đọc phát âm (TTS) dùng chung cho tất cả mini-game & màn hình học tập.
/// Đồng bộ 1 kiểu thiết kế nút tròn tonal giống Word Scramble / Picture Guess / Đếm Số Nhanh:
/// - BẬT: nền xanh nhạt (AppColors.primaryLight), icon xanh Cobalt (Icons.volume_up_rounded)
/// - TẮT: nền đỏ nhạt (0xFFFEE2E2), icon đỏ (Icons.volume_off_rounded)
class GameSoundToggleButton extends StatelessWidget {
  final Color? color;
  final double size;
  final EdgeInsetsGeometry? padding;
  final bool showSnackbar;
  final bool isPlayScreen;
  final ValueChanged<bool>? onToggled;

  static DateTime _lastTapTime = DateTime.fromMillisecondsSinceEpoch(0);

  const GameSoundToggleButton({
    super.key,
    this.color,
    this.size = 38,
    this.padding,
    this.showSnackbar = true,
    this.isPlayScreen = true,
    this.onToggled,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: TtsService.instance.isEnabledNotifier,
      builder: (context, isEnabled, child) {
        return Padding(
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 4),
          child: Center(
            child: Tooltip(
              message: isEnabled ? 'Tắt giọng đọc' : 'Bật giọng đọc',
              child: GestureDetector(
                onTap: () async {
                  final now = DateTime.now();
                  if (now.difference(_lastTapTime).inMilliseconds < 450) {
                    return; // Chống spam click dồn dập
                  }
                  _lastTapTime = now;
                  Feedback.forTap(context);

                  await TtsService.instance.toggleEnabled();
                  final nowEnabled = TtsService.instance.isEnabled;
                  onToggled?.call(nowEnabled);

                  if (showSnackbar && context.mounted) {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        duration: const Duration(milliseconds: 1200),
                        behavior: SnackBarBehavior.floating,
                        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        backgroundColor: nowEnabled
                            ? AppColors.primary
                            : const Color(0xFF475569),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        content: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              nowEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              nowEnabled
                                  ? 'Đã bật giọng đọc phát âm 🔊'
                                  : 'Đã tắt giọng đọc phát âm 🔇',
                              style: GoogleFonts.baloo2(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                },
                child: _buildCandyButton(context, isEnabled),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Nút tròn tonal đồng bộ với các nút loa đã triển khai trong các mini-game mới.
  Widget _buildCandyButton(BuildContext context, bool isEnabled) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isEnabled ? AppColors.primaryLight : const Color(0xFFFEE2E2),
      ),
      alignment: Alignment.center,
      child: Icon(
        isEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        color: isEnabled ? AppColors.primary : const Color(0xFFDC2626),
        size: size * 0.54,
      ),
    );
  }
}
