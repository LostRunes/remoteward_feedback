import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// A one-shot burst of confetti in the theme's highlight colours.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.particles = 70});

  final int particles;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    _particles = List.generate(widget.particles, (i) {
      final angle = -math.pi / 2 + (rnd.nextDouble() - 0.5) * math.pi * 1.3;
      return _Particle(
        angle: angle,
        speed: 0.45 + rnd.nextDouble() * 0.55,
        spin: (rnd.nextDouble() - 0.5) * 14,
        size: 6 + rnd.nextDouble() * 7,
        colorIndex: i,
        isCircle: rnd.nextBool(),
      );
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(
          _controller,
          _particles,
          AppPalette.of(context),
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.speed,
    required this.spin,
    required this.size,
    required this.colorIndex,
    required this.isCircle,
  });

  final double angle;
  final double speed;
  final double spin;
  final double size;
  final int colorIndex;
  final bool isCircle;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.animation, this.particles, this.palette)
    : super(repaint: animation);

  final Animation<double> animation;
  final List<_Particle> particles;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;
    final origin = Offset(size.width / 2, size.height * 0.32);
    final reach = size.shortestSide * 0.9;
    final colors = [...palette.highlights, palette.accent];
    final paint = Paint();
    for (final p in particles) {
      final d = reach * p.speed * Curves.easeOutCubic.transform(t);
      final gravity = 520 * t * t;
      final pos =
          origin +
          Offset(math.cos(p.angle) * d, math.sin(p.angle) * d + gravity);
      paint.color = colors[p.colorIndex % colors.length].withValues(
        alpha: (1 - t).clamp(0, 1),
      );
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin * t);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.5,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.palette != palette;
}
