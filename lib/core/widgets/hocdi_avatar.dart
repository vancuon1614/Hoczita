import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Shared HocDi identity for the launcher, chat header and message avatars.
class HocdiAvatar extends StatelessWidget {
  const HocdiAvatar({
    super.key,
    this.size = 48,
    this.sleeping = false,
    this.phase = 0.5,
    this.hasHint = false,
  });

  final double size;
  final bool sleeping;
  final double phase;
  final bool hasHint;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: HocdiAvatarPainter(
        sleeping: sleeping,
        phase: phase,
        hasHint: hasHint,
      ),
    ),
  );
}

/// Transparent robot artwork. Its eyes and breathing share one animation clock.
class HocdiAvatarPainter extends CustomPainter {
  const HocdiAvatarPainter({
    required this.sleeping,
    required this.phase,
    required this.hasHint,
  });

  final bool sleeping;
  final double phase;
  final bool hasHint;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    canvas.translate(0, math.sin(phase * math.pi * 2) * (sleeping ? 1 : 1.5));
    final paint = Paint()..isAntiAlias = true;
    void shape(RRect rect, Color color) {
      canvas.drawRRect(
        rect,
        paint
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }

    if (sleeping) {
      shape(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(6, 43, 52, 8),
          const Radius.circular(3),
        ),
        AppColors.primary,
      );
      shape(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(9, 49, 4, 9),
          const Radius.circular(2),
        ),
        AppColors.secondary,
      );
      shape(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(51, 49, 4, 9),
          const Radius.circular(2),
        ),
        AppColors.secondary,
      );
      shape(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(9, 34, 19, 10),
          const Radius.circular(4),
        ),
        AppColors.surface,
      );
      canvas.save();
      canvas.translate(32, 31);
      canvas.rotate(-math.pi / 2);
      canvas.scale(0.62);
      canvas.translate(-32, -32);
    }
    // Antenna, ears and shoulders belong to the character, with no outer badge.
    canvas.drawLine(
      const Offset(30, 15),
      const Offset(30, 9),
      paint
        ..color = AppColors.primary
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      const Offset(30, 8),
      3,
      paint..color = AppColors.secondary,
    );
    shape(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(7, 27, 7, 14),
        const Radius.circular(4),
      ),
      AppColors.secondary,
    );
    shape(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(48, 27, 7, 14),
        const Radius.circular(4),
      ),
      AppColors.secondary,
    );
    shape(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(19, 45, 25, 13),
        const Radius.circular(7),
      ),
      AppColors.primaryLight,
    );
    shape(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(11, 16, 41, 33),
        const Radius.circular(14),
      ),
      AppColors.primaryLight,
    );
    shape(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(15, 21, 33, 23),
        const Radius.circular(10),
      ),
      AppColors.primary,
    );
    paint
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;
    if (sleeping) {
      for (final x in [24.0, 38.0]) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, 29), width: 8, height: 7),
          0,
          math.pi,
          false,
          paint,
        );
      }
      canvas.drawCircle(const Offset(31, 38), 1.5, paint);
    } else {
      final glance = (phase - 0.5) * 2;
      for (final x in [24.0, 38.0]) {
        canvas.drawCircle(
          Offset(x + glance, 29),
          2.1,
          paint..style = PaintingStyle.fill,
        );
      }
      canvas.drawArc(
        const Rect.fromLTWH(28, 34, 7, 4),
        0,
        math.pi,
        false,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    if (sleeping) {
      canvas.restore();
      // A cobalt blanket covers the body while the same face rests on a pillow.
      shape(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(30, 28 - phase, 26, 16 + phase),
          const Radius.circular(5),
        ),
        AppColors.secondary,
      );
      canvas.drawLine(
        const Offset(33, 30),
        const Offset(33, 43),
        paint
          ..color = AppColors.primaryLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    // Small drifting Zs convey sleep without a text label below the icon.
    if (sleeping) {
      final x = 47 + phase * 3;
      final y = 9 - phase * 5;
      final width = 5 + phase * 2;
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + width, y)
          ..lineTo(x, y + width)
          ..lineTo(x + width, y + width),
        paint
          ..color = AppColors.primary.withValues(alpha: 0.5 + phase * 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(
          Offset(49.0 + i * 4, 12 - i * 3),
          1 + (math.sin(phase * math.pi * 2 - i) + 1) * 0.4,
          paint
            ..style = PaintingStyle.fill
            ..color = AppColors.secondary.withValues(alpha: 0.6),
        );
      }
    }
    if (hasHint) {
      canvas.drawCircle(
        const Offset(51, 23),
        3,
        paint
          ..color = AppColors.accent
          ..style = PaintingStyle.fill,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HocdiAvatarPainter oldDelegate) =>
      sleeping != oldDelegate.sleeping ||
      phase != oldDelegate.phase ||
      hasHint != oldDelegate.hasHint;
}
