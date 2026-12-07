import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';

double _rnd(double seed) {
  final x = math.sin(seed * 999) * 10000;
  return x - x.floor();
}

class TreeIllustration extends StatefulWidget {
  final int stage;
  final double health;
  final bool wilted;
  final double height;

  const TreeIllustration({
    super.key,
    required this.stage,
    required this.health,
    this.wilted = false,
    this.height = 180,
  });

  @override
  State<TreeIllustration> createState() => _TreeIllustrationState();
}

class _TreeIllustrationState extends State<TreeIllustration> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => CustomPaint(
            painter: _TreePainter(
              stage: widget.stage,
              health: widget.health,
              wilted: widget.wilted,
              sway: math.sin(_ctrl.value * math.pi) * 0.028,
            ),
          ),
        ),
      ),
    );
  }
}

class _TreePainter extends CustomPainter {
  final int stage;
  final double health;
  final bool wilted;
  final double sway;

  _TreePainter({
    required this.stage,
    required this.health,
    required this.wilted,
    required this.sway,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 200.0;
    canvas.save();
    canvas.translate((size.width - 200 * s) / 2, size.height - 200 * s);
    canvas.scale(s, s);

    final leafC = health > 60
        ? [const Color(0xFF3FA34D), const Color(0xFF5CBF5E), const Color(0xFF2D8A43)]
        : health > 30
            ? [const Color(0xFF9DBB3E), const Color(0xFFB8C94A), const Color(0xFF7EA33A)]
            : [const Color(0xFFC9A13B), const Color(0xFFB88A2E), const Color(0xFFA07A2A)];

    // Ground shadow + hill + sun
    canvas.drawOval(
      const Rect.fromLTWH(20, 176, 160, 20),
      Paint()..color = const Color(0xFF7C5A3A).withValues(alpha: 0.25),
    );
    final hill = Path()
      ..moveTo(30, 186)
      ..quadraticBezierTo(100, 168, 170, 186)
      ..close();
    canvas.drawPath(hill, Paint()..color = const Color(0xFF8A6440));
    canvas.drawCircle(
      const Offset(160, 34),
      16,
      Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.55),
    );

    if (stage == 0) {
      canvas.drawOval(const Rect.fromLTWH(82, 166, 36, 20), Paint()..color = const Color(0xFF6B4A2D));
      canvas.drawOval(const Rect.fromLTWH(92, 165, 16, 12), Paint()..color = const Color(0xFFC49A62));
      final p = Path()
        ..moveTo(100, 166)
        ..quadraticBezierTo(98, 158, 104, 154);
      canvas.drawPath(
        p,
        Paint()
          ..color = const Color(0xFF5CBF5E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    } else if (stage == 1) {
      canvas.save();
      canvas.translate(100, 182);
      canvas.rotate(sway);
      canvas.translate(-100, -182);
      final stem = Path()
        ..moveTo(100, 182)
        ..quadraticBezierTo(99, 165, 100, 152);
      canvas.drawPath(
        stem,
        Paint()
          ..color = const Color(0xFF4E8F3A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      _drawRotatedOval(canvas, const Offset(91, 152), 9, 5, -0.43, leafC[0]);
      _drawRotatedOval(canvas, const Offset(109, 150), 9, 5, 0.43, leafC[1]);
      canvas.restore();
    } else {
      final h = [0.0, 0.0, 60.0, 90.0, 115.0, 135.0][stage.clamp(0, 5)];
      final w = [0.0, 0.0, 4.0, 7.0, 10.0, 13.0][stage.clamp(0, 5)];
      final top = 184 - h;
      final r = [0.0, 0.0, 22.0, 34.0, 46.0, 56.0][stage.clamp(0, 5)];

      canvas.save();
      canvas.translate(100, 184);
      canvas.rotate(sway);
      canvas.translate(-100, -184);

      final trunk = Path()
        ..moveTo(100 - w, 184)
        ..quadraticBezierTo(100 - w / 2, top + h / 2, 100 - w / 3, top + 10)
        ..lineTo(100 + w / 3, top + 10)
        ..quadraticBezierTo(100 + w / 2, top + h / 2, 100 + w, 184)
        ..close();
      canvas.drawPath(trunk, Paint()..color = const Color(0xFF7A5230));

      if (stage >= 3) {
        final bp = Paint()
          ..color = const Color(0xFF7A5230)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w / 2
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(Path()..moveTo(100, top + 30)..quadraticBezierTo(80, top + 20, 70, top + 8), bp);
        canvas.drawPath(Path()..moveTo(100, top + 24)..quadraticBezierTo(120, top + 14, 132, top + 4), bp);
      }

      if (!wilted) {
        final n = 6 + stage * 4;
        for (var i = 0; i < n; i++) {
          final a = _rnd(i + stage.toDouble()) * math.pi * 2;
          final d = math.sqrt(_rnd(i * 3 + 1)) * r * 0.75;
          final x = 100 + math.cos(a) * d * 1.2;
          final y = top + 5 + math.sin(a) * d * 0.8;
          final rad = r * 0.42 * (0.7 + _rnd(i * 7) * 0.5);
          canvas.drawCircle(Offset(x, y), rad, Paint()..color = leafC[i % 3].withValues(alpha: 0.95));
        }
      }
      canvas.restore();
    }

    canvas.restore();
  }

  void _drawRotatedOval(Canvas canvas, Offset center, double rx, double ry, double angle, Color c) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), Paint()..color = c);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TreePainter old) =>
      old.stage != stage || old.health != health || old.wilted != wilted || old.sway != sway;
}

class StreakSproutIllustration extends StatefulWidget {
  final int streak;
  final bool wilted;
  final double height;

  const StreakSproutIllustration({
    super.key,
    required this.streak,
    required this.wilted,
    this.height = 160,
  });

  @override
  State<StreakSproutIllustration> createState() => _StreakSproutIllustrationState();
}

class _StreakSproutIllustrationState extends State<StreakSproutIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => CustomPaint(
            painter: _StreakPainter(
              streak: widget.streak,
              wilted: widget.wilted,
              t: _ctrl.value,
            ),
          ),
        ),
      ),
    );
  }
}

class _StreakPainter extends CustomPainter {
  final int streak;
  final bool wilted;
  final double t;

  _StreakPainter({required this.streak, required this.wilted, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 200.0;
    canvas.save();
    canvas.translate((size.width - 200 * s) / 2, size.height - 200 * s);
    canvas.scale(s, s);

    final sz = math.min(1.0, 0.35 + math.log(streak + 1) / math.ln2 / 7.0);
    final h = 40 + sz * 90;
    final top = 190 - h;
    final leaves = math.min(46, 4 + streak * 2);

    canvas.drawOval(
      const Rect.fromLTWH(56, 185, 88, 14),
      Paint()..color = const Color(0xFF6B4A2D).withValues(alpha: 0.35),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(74, 178, 52, 16), const Radius.circular(5)),
      Paint()..color = const Color(0xFFC86B3C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(70, 174, 60, 8), const Radius.circular(4)),
      Paint()..color = const Color(0xFFDD7F4D),
    );

    canvas.save();
    if (!wilted) {
      final sway = math.sin(t * math.pi * 2) * 0.028;
      canvas.translate(100, 176);
      canvas.rotate(sway);
      canvas.translate(-100, -176);
    }
    canvas.drawPath(
      Path()..moveTo(100, 176)..quadraticBezierTo(97, top + h / 2, 100, top),
      Paint()
        ..color = const Color(0xFF7A5230)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + sz * 4
        ..strokeCap = StrokeCap.round,
    );
    for (final b in const [
      (0.35, -1.0),
      (0.50, 1.0),
      (0.65, -1.0),
      (0.80, 1.0),
    ]) {
      final y = 176 - h * b.$1;
      canvas.drawPath(
        Path()..moveTo(100, y)..quadraticBezierTo(100 + b.$2 * 14, y - 8, 100 + b.$2 * 24 * sz, y - 16),
        Paint()
          ..color = const Color(0xFF7A5230)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 + sz * 2
          ..strokeCap = StrokeCap.round,
      );
    }

    if (!wilted) {
      const cols = [Color(0xFF4CAF50), Color(0xFF7CC96A), Color(0xFF2E8B57)];
      for (var i = 0; i < leaves; i++) {
        final a = _rnd(i + 0.5) * math.pi * 2;
        final d = math.sqrt(_rnd(i * 5 + 2)) * h * 0.42;
        final x = 100 + math.cos(a) * d;
        final y = top + h * 0.25 + math.sin(a) * d * 0.7;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(a);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: (5 + sz * 4) * 2, height: (3 + sz * 2.5) * 2),
          Paint()..color = cols[i % 3],
        );
        canvas.restore();
      }
    }
    canvas.restore();

    if (wilted) {
      const wCols = [Color(0xFFC98B2E), Color(0xFFD9A441), Color(0xFFB5702A)];
      for (var i = 0; i < 9; i++) {
        final phase = (t + i * 0.11) % 1.0;
        final x0 = 60 + _rnd(i.toDouble()) * 80;
        final y0 = top + 10 + _rnd(i + 9) * h * 0.5;
        final x = x0 + 14 * phase;
        final y = y0 + 70 * phase;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(phase * 2.8);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 10, height: 6),
          Paint()..color = wCols[i % 3].withValues(alpha: (1 - phase).clamp(0.0, 1.0)),
        );
        canvas.restore();
      }
      for (var i = 0; i < 10; i++) {
        final x = 62 + _rnd(i + 40) * 76;
        final y = 172 + _rnd(i + 50) * 4;
        canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 10, height: 4.8), Paint()..color = wCols[i % 3]);
      }
    }

    final tp = TextPainter(
      text: TextSpan(
        text: '$streak',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: wilted ? const Color(0xFFB5702A) : AppColors.leaf,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(100 - tp.width / 2, math.max(10.0, top - 22)));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StreakPainter old) =>
      old.streak != streak || old.wilted != wilted || old.t != t;
}
