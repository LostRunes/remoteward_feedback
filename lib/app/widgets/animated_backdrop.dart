import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Slowly drifting soft shapes behind a page. Filled blurred blobs on
/// coloured themes; outlined circles on outlined (Ink) themes.
class AnimatedBackdrop extends StatefulWidget {
  const AnimatedBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<AnimatedBackdrop> createState() => _AnimatedBackdropState();
}

class _AnimatedBackdropState extends State<AnimatedBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return CustomPaint(
      painter: _BackdropPainter(
        palette: palette,
        animation: reduceMotion ? const AlwaysStoppedAnimation(0) : _controller,
      ),
      child: widget.child,
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({required this.palette, required this.animation})
    : super(repaint: animation);

  final AppPalette palette;
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * 2 * math.pi;
    final outlined = palette.outlineWidth > 0;
    final blobs = [
      (0.85, 0.12, 0.32, 0.0),
      (0.10, 0.45, 0.24, 2.1),
      (0.70, 0.88, 0.38, 4.2),
    ];
    for (final (i, (x, y, r, phase)) in blobs.indexed) {
      final center = Offset(
        size.width * (x + 0.04 * math.sin(t + phase)),
        size.height * (y + 0.03 * math.cos(t * 1.3 + phase)),
      );
      final radius = size.shortestSide * r;
      final color = palette.highlights[i % palette.highlights.length];
      final paint = outlined
          ? (Paint()
              ..color = palette.cardAlt
              ..style = PaintingStyle.fill)
          : (Paint()
              ..color = color.withValues(alpha: 0.28)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.palette != palette;
}
