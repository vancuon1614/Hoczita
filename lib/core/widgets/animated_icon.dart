import 'dart:math' as math;
import 'package:flutter/material.dart';

enum GameAnimationType {
  pulse,    // Phù hợp cho Đếm số (Quả táo thở nhẹ)
  rotate,   // Phù hợp cho Thêm bớt/Trắc nghiệm (Xoay tròn nhẹ)
  bounce,   // Phù hợp cho Chạy nhanh/Flashcard/Tàu hỏa (Nhấp nhô)
  swing,    // Phù hợp cho So sánh/Ghép cặp (Lắc lư qua lại)
}

class AnimatedGameIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;
  final GameAnimationType animationType;
  final String? badgeLabel;

  const AnimatedGameIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 32,
    required this.animationType,
    this.badgeLabel,
  });

  @override
  State<AnimatedGameIcon> createState() => _AnimatedGameIconState();
}

class _AnimatedGameIconState extends State<AnimatedGameIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // Tạo AnimationController chạy lặp đi lặp lại vô hạn
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: widget.animationType != GameAnimationType.rotate);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildIconContent() {
    final iconWidget = Container(
      width: widget.size + 16,
      height: widget.size + 16,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            widget.color.withValues(alpha: 0.18),
            widget.color.withValues(alpha: 0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Icon(widget.icon, size: widget.size, color: widget.color),
    );

    if (widget.badgeLabel == null || widget.badgeLabel!.isEmpty) {
      return iconWidget;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        iconWidget,
        Positioned(
          right: -4,
          bottom: -4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: Text(
              widget.badgeLabel!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildIconContent();
    switch (widget.animationType) {
      case GameAnimationType.pulse:
        // Phóng to thu nhỏ nhẹ nhàng (breathing/pulse)
        return ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.12).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
          ),
          child: content,
        );

      case GameAnimationType.rotate:
        // Xoay tròn liên tục
        return RotationTransition(
          turns: _controller,
          child: content,
        );

      case GameAnimationType.bounce:
        // Nhấp nhô lên xuống
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double translation = Tween<double>(begin: 0, end: -6)
                .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut))
                .value;
            return Transform.translate(
              offset: Offset(0, translation),
              child: content,
            );
          },
        );

      case GameAnimationType.swing:
        // Lắc lư qua lại trái phải
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double rotation = Tween<double>(begin: -0.12, end: 0.12)
                .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut))
                .value;
            return Transform.rotate(
              angle: rotation * math.pi,
              child: content,
            );
          },
        );
    }
  }
}
