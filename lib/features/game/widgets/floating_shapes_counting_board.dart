import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';

enum CountingShapeKind {
  yellowStar('ngôi sao vàng', Color(0xFFF59E0B)),
  blueCircle('hình tròn xanh', Color(0xFF1D4ED8)),
  redTriangle('hình tam giác đỏ', Color(0xFFEF4444)),
  blueSquare('hình vuông xanh', Color(0xFF1D4ED8)),
  yellowCircle('hình tròn vàng', Color(0xFFFACC15)),
  redDiamond('hình thoi đỏ', Color(0xFFEF4444));

  final String viName;
  final Color color;
  const CountingShapeKind(this.viName, this.color);
}

class CountingShapeItem {
  final CountingShapeKind kind;
  final double nx; // 0.12 .. 0.88
  final double ny; // 0.14 .. 0.86
  final double phase; // 0 .. 2*pi

  const CountingShapeItem({
    required this.kind,
    required this.nx,
    required this.ny,
    required this.phase,
  });

  Map<String, dynamic> toJson() => {
        'k': kind.index,
        'x': double.parse(nx.toStringAsFixed(3)),
        'y': double.parse(ny.toStringAsFixed(3)),
        'p': double.parse(phase.toStringAsFixed(2)),
      };

  factory CountingShapeItem.fromJson(Map<String, dynamic> json) {
    final idx = (json['k'] as num?)?.toInt() ?? 0;
    return CountingShapeItem(
      kind: CountingShapeKind.values[idx.clamp(0, CountingShapeKind.values.length - 1)],
      nx: (json['x'] as num?)?.toDouble() ?? 0.5,
      ny: (json['y'] as num?)?.toDouble() ?? 0.5,
      phase: (json['p'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CountingSceneData {
  static const String prefix = 'shapes:';

  final bool isOverlap; // false = Đếm chọn lọc (Mẫu 1), true = Đếm chồng lớp (Mẫu 2)
  final CountingShapeKind targetKind;
  final int targetCount;
  final List<CountingShapeItem> items;

  const CountingSceneData({
    required this.isOverlap,
    required this.targetKind,
    required this.targetCount,
    required this.items,
  });

  String get tagLabel => isOverlap ? 'ĐẾM CHỒNG LỚP' : 'ĐẾM CHỌN LỌC';
  String get prompt => 'Đếm nhanh xem có bao nhiêu ${targetKind.viName}?';
  String get hintText => 'Chỉ đếm các ${targetKind.viName}, bỏ qua hình khác';

  String encode() => '$prefix${jsonEncode({
        'o': isOverlap,
        't': targetKind.index,
        'c': targetCount,
        'i': items.map((e) => e.toJson()).toList(),
      })}';

  static CountingSceneData? tryParse(String? raw) {
    if (raw == null || !raw.startsWith(prefix)) return null;
    try {
      final map = jsonDecode(raw.substring(prefix.length)) as Map<String, dynamic>;
      final tIdx = (map['t'] as num?)?.toInt() ?? 0;
      final list = (map['i'] as List? ?? [])
          .map((e) => CountingShapeItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return CountingSceneData(
        isOverlap: map['o'] == true,
        targetKind: CountingShapeKind
            .values[tIdx.clamp(0, CountingShapeKind.values.length - 1)],
        targetCount: (map['c'] as num?)?.toInt() ?? 0,
        items: list,
      );
    } catch (_) {
      return null;
    }
  }

  /// Sinh bộ hình mẫu 1 (Đếm chọn lọc - tách rời) hoặc mẫu 2 (Đếm chồng lớp).
  static CountingSceneData generate({
    required bool isOverlap,
    Random? random,
  }) {
    final rng = random ?? Random();
    final palette = isOverlap
        ? const [
            CountingShapeKind.blueSquare,
            CountingShapeKind.yellowCircle,
            CountingShapeKind.redDiamond,
          ]
        : const [
            CountingShapeKind.yellowStar,
            CountingShapeKind.blueCircle,
            CountingShapeKind.redTriangle,
          ];

    final targetKind = palette[rng.nextInt(palette.length)];
    final distractors = palette.where((k) => k != targetKind).toList();
    final targetCount = rng.nextInt(5) + 4; // 4..8
    final distractorCount = isOverlap ? (rng.nextInt(3) + 4) : (rng.nextInt(4) + 5);

    final kinds = <CountingShapeKind>[
      ...List.filled(targetCount, targetKind),
      for (int i = 0; i < distractorCount; i++)
        distractors[rng.nextInt(distractors.length)],
    ]..shuffle(rng);

    final items = <CountingShapeItem>[];

    if (!isOverlap) {
      // Mẫu 1: Đặt trên lưới có nhiễu nhẹ để tách rời hoàn toàn, không chồng lấn
      final cols = 5;
      final rows = (kinds.length / cols).ceil().clamp(3, 4);
      final slots = <Point<double>>[];
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          final bx = 0.14 + (c / (cols - 1)) * 0.72;
          final by = 0.18 + (r / (rows - 1)) * 0.64;
          final jx = (rng.nextDouble() - 0.5) * 0.05;
          final jy = (rng.nextDouble() - 0.5) * 0.06;
          slots.add(Point((bx + jx).clamp(0.10, 0.90), (by + jy).clamp(0.14, 0.86)));
        }
      }
      slots.shuffle(rng);
      for (int i = 0; i < kinds.length && i < slots.length; i++) {
        items.add(CountingShapeItem(
          kind: kinds[i],
          nx: slots[i].x,
          ny: slots[i].y,
          phase: rng.nextDouble() * pi * 2,
        ));
      }
    } else {
      // Mẫu 2: Đếm chồng lớp - các hình gây nhiễu đặt trước, một số hình mục tiêu chồng nhẹ
      final placed = <Point<double>>[];
      // Vẽ hình gây nhiễu trước, hình mục tiêu vẽ sau để luôn nhìn rõ viền trắng
      final ordered = [
        ...kinds.where((k) => k != targetKind),
        ...kinds.where((k) => k == targetKind),
      ];
      for (int i = 0; i < ordered.length; i++) {
        final k = ordered[i];
        Point<double> pos = Point(
          0.22 + rng.nextDouble() * 0.56,
          0.22 + rng.nextDouble() * 0.56,
        );
        if (k == targetKind && placed.isNotEmpty && rng.nextDouble() < 0.55) {
          // Chồng nhẹ một phần lên 1 hình đã có (cách 0.06..0.11)
          final anchor = placed[rng.nextInt(placed.length)];
          final angle = rng.nextDouble() * pi * 2;
          final dist = 0.07 + rng.nextDouble() * 0.04;
          pos = Point(
            (anchor.x + cos(angle) * dist).clamp(0.16, 0.84),
            (anchor.y + sin(angle) * dist).clamp(0.18, 0.82),
          );
        } else {
          // Tìm vị trí tương đối thoáng
          for (int attempt = 0; attempt < 20; attempt++) {
            final cand = Point(
              0.18 + rng.nextDouble() * 0.64,
              0.20 + rng.nextDouble() * 0.60,
            );
            final tooClose = placed.any(
              (p) => (p.x - cand.x).abs() < 0.13 && (p.y - cand.y).abs() < 0.14,
            );
            if (!tooClose) {
              pos = cand;
              break;
            }
          }
        }
        placed.add(pos);
        items.add(CountingShapeItem(
          kind: k,
          nx: pos.x,
          ny: pos.y,
          phase: rng.nextDouble() * pi * 2,
        ));
      }
    }

    return CountingSceneData(
      isOverlap: isOverlap,
      targetKind: targetKind,
      targetCount: targetCount,
      items: items,
    );
  }
}

/// Khung hiển thị các hình học có hiệu ứng lơ lửng nhẹ (xê dịch tối đa 1.5–2px).
class FloatingShapesCountingBoard extends StatefulWidget {
  final CountingSceneData scene;

  const FloatingShapesCountingBoard({super.key, required this.scene});

  @override
  State<FloatingShapesCountingBoard> createState() =>
      _FloatingShapesCountingBoardState();
}

class _FloatingShapesCountingBoardState
    extends State<FloatingShapesCountingBoard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('math-template-visual'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FD),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE6F4)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _FloatingShapesPainter(
                scene: widget.scene,
                t: _controller.value,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _FloatingShapesPainter extends CustomPainter {
  final CountingSceneData scene;
  final double t;

  _FloatingShapesPainter({required this.scene, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (min(size.width, size.height) * 0.085).clamp(15.0, 24.0);
    final angle = t * 2 * pi;

    for (final item in scene.items) {
      // Xê dịch lơ lửng rất ngắn: ±1.6px theo cả trục ngang và dọc
      final dx = cos(angle + item.phase) * 1.6;
      final dy = sin(angle + item.phase * 1.3) * 1.8;
      final center = Offset(item.nx * size.width + dx, item.ny * size.height + dy);
      _drawShape(canvas, center, radius, item.kind, withOutline: scene.isOverlap);
    }
  }

  void _drawShape(
    Canvas canvas,
    Offset c,
    double r,
    CountingShapeKind kind, {
    required bool withOutline,
  }) {
    final fill = Paint()
      ..color = kind.color
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case CountingShapeKind.blueCircle:
      case CountingShapeKind.yellowCircle:
        canvas.drawCircle(c, r * 0.88, fill);
        if (withOutline) canvas.drawCircle(c, r * 0.88, stroke);
        break;
      case CountingShapeKind.blueSquare:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: r * 1.68, height: r * 1.68),
          Radius.circular(r * 0.28),
        );
        canvas.drawRRect(rect, fill);
        if (withOutline) canvas.drawRRect(rect, stroke);
        break;
      case CountingShapeKind.redTriangle:
        final path = Path()
          ..moveTo(c.dx, c.dy - r * 0.95)
          ..lineTo(c.dx + r * 0.95, c.dy + r * 0.78)
          ..lineTo(c.dx - r * 0.95, c.dy + r * 0.78)
          ..close();
        canvas.drawPath(path, fill);
        if (withOutline) canvas.drawPath(path, stroke);
        break;
      case CountingShapeKind.redDiamond:
        final path = Path()
          ..moveTo(c.dx, c.dy - r * 0.98)
          ..lineTo(c.dx + r * 0.88, c.dy)
          ..lineTo(c.dx, c.dy + r * 0.98)
          ..lineTo(c.dx - r * 0.88, c.dy)
          ..close();
        canvas.drawPath(path, fill);
        if (withOutline) canvas.drawPath(path, stroke);
        break;
      case CountingShapeKind.yellowStar:
        final path = _buildStarPath(c, r * 1.05, r * 0.46);
        canvas.drawPath(path, fill);
        if (withOutline) canvas.drawPath(path, stroke);
        break;
    }
  }

  Path _buildStarPath(Offset center, double outerR, double innerR) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final a = -pi / 2 + i * pi / 5;
      final pt = Offset(center.dx + cos(a) * r, center.dy + sin(a) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _FloatingShapesPainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.scene != scene;
  }
}
