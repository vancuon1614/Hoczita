import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';

class TtsSetupDialog extends StatefulWidget {
  const TtsSetupDialog({super.key});

  /// Kiểm tra và tự động hiển thị hộp thoại nếu máy chưa có voice tiếng Việt
  static Future<void> checkAndShow(BuildContext context) async {
    // Nếu người dùng đã chọn không nhắc lại -> Bỏ qua
    final dismissed = await TtsService.isSetupDialogDismissed();
    if (dismissed) return;

    // Chờ TtsService khởi tạo engine & quét danh sách voice tiếng Việt thực tế trên máy
    await TtsService.instance.ensureInitialized();
    if (TtsService.instance.isVietnameseVoiceSupported) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const TtsSetupDialog(),
    );
  }

  @override
  State<TtsSetupDialog> createState() => _TtsSetupDialogState();
}

class _TtsSetupDialogState extends State<TtsSetupDialog> {
  bool _dontShowAgain = false;

  Future<void> _openGooglePlayTts() async {
    final uri = Uri.parse('https://play.google.com/store/apps/details?id=com.google.android.tts');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _openTtsSettings() async {
    // Thử mở cài đặt giọng nói Android qua Intent Scheme
    final settingsUri = Uri.parse('package:com.google.android.tts');
    final webHelpUri = Uri.parse('https://support.google.com/accessibility/android/answer/6006983');
    try {
      if (await canLaunchUrl(settingsUri)) {
        await launchUrl(settingsUri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(webHelpUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  void _onDismiss(BuildContext context) {
    if (_dontShowAgain) {
      TtsService.setSetupDialogDismissed(true);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 8,
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Icon & Tiêu đề
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.record_voice_over_rounded,
                    color: AppColors.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cài đặt Giọng đọc Tiếng Việt',
                        style: GoogleFonts.baloo2(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Hỗ trợ thiết bị nội địa & xách tay',
                        style: GoogleFonts.baloo2(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Nội dung mô tả
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Thiết bị của bạn chưa có sẵn gói giọng đọc Tiếng Việt chuẩn của Google. Ứng dụng đã kích hoạt sẵn chế độ đọc thông minh độc lập.',
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Nút 1: Tải Google TTS
            ElevatedButton.icon(
              onPressed: () {
                _openGooglePlayTts();
                _onDismiss(context);
              },
              icon: const Icon(Icons.download_rounded, size: 20),
              label: Text(
                'Tải Google Speech Services',
                style: GoogleFonts.baloo2(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
            const SizedBox(height: 8),

            // Nút 2: Mở cài đặt TTS của máy
            OutlinedButton.icon(
              onPressed: () {
                _openTtsSettings();
                _onDismiss(context);
              },
              icon: const Icon(Icons.settings_suggest_rounded, size: 20),
              label: Text(
                'Mở Cài đặt Giọng nói máy',
                style: GoogleFonts.baloo2(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 8),

            // Nút 3: Sử dụng giọng đọc tích hợp sẵn của App
            TextButton(
              onPressed: () => _onDismiss(context),
              child: Text(
                'Dùng giọng đọc tích hợp của App (Không cần cài)',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),

            // Checkbox Không nhắc lại
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Checkbox(
                  value: _dontShowAgain,
                  activeColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() {
                      _dontShowAgain = val ?? false;
                    });
                  },
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _dontShowAgain = !_dontShowAgain;
                    });
                  },
                  child: Text(
                    'Không hiển thị lại thông báo này',
                    style: GoogleFonts.baloo2(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
