import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/settings/haptics.dart';
import '../theme/app_palette.dart';

class NotchNavItem {
  const NotchNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Floating bottom bar whose selected tab sits in a raised circle. The bar
/// has a curved notch under the circle, and both slide to the tapped tab
/// (the circle hops a little on the way).
class NotchNavBar extends StatelessWidget {
  const NotchNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });

  final List<NotchNavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  static const _barHeight = 64.0;
  static const _radius = 26.0; // selected circle
  static const _raise = _radius + 6; // room above the bar for the circle
  static const _sidePad = 16.0; // inside the bar, before the first slot

  @override
  Widget build(BuildContext context) {
    // Out of the way while typing, so the keyboard doesn't push it up.
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }
    final p = AppPalette.of(context);
    final dark = p.brightness == Brightness.dark;
    final barColor = dark ? p.cardAlt : p.text;
    final circleColor = dark ? p.accent : p.highlights.first;
    final idle = AppPalette.onColor(barColor).withValues(alpha: 0.6);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: SizedBox(
          height: _raise + _barHeight,
          child: LayoutBuilder(
            builder: (context, box) {
              final slot = (box.maxWidth - 2 * _sidePad) / items.length;
              double centerOf(double i) => _sidePad + slot * (i + 0.5);

              return TweenAnimationBuilder<double>(
                tween: Tween(end: index.toDouble()),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 520),
                curve: Curves.easeInOutCubic,
                builder: (context, pos, _) {
                  final cx = centerOf(pos);
                  // Hop while moving between tabs, flat when settled.
                  final frac = pos - pos.floorToDouble();
                  final lift = math.sin(frac * math.pi) * 12;
                  final shown = pos.round().clamp(0, items.length - 1);

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        top: _raise,
                        child: CustomPaint(
                          painter: _NotchBarPainter(
                            color: barColor,
                            notchX: cx,
                            circleRadius: _radius,
                            outline: p.outlineWidth > 0 ? p.outline : null,
                          ),
                        ),
                      ),
                      for (final (i, item) in items.indexed)
                        Positioned(
                          left: centerOf(i.toDouble()) - slot / 2,
                          width: slot,
                          top: _raise,
                          height: _barHeight,
                          child: _Slot(
                            item: item,
                            selected: i == index,
                            // Fades out as the circle arrives over it.
                            opacity: (pos - i).abs().clamp(0.0, 1.0),
                            color: idle,
                            onTap: () {
                              if (i != index) Haptics.selectionClick();
                              onTap(i);
                            },
                          ),
                        ),
                      Positioned(
                        left: cx - _radius,
                        top: _raise - _radius - lift,
                        child: IgnorePointer(
                          child: _Bubble(
                            radius: _radius,
                            color: circleColor,
                            border: p.outlineWidth > 0 ? p.outline : null,
                            icon: items[shown].activeIcon,
                            iconKey: shown,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.item,
    required this.selected,
    required this.opacity,
    required this.color,
    required this.onTap,
  });

  final NotchNavItem item;
  final bool selected;
  final double opacity;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: item.label,
    excludeSemantics: true,
    child: Tooltip(
      message: item.label,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Center(
          child: Opacity(
            opacity: opacity,
            child: Icon(item.icon, color: color, size: 26),
          ),
        ),
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.radius,
    required this.color,
    required this.border,
    required this.icon,
    required this.iconKey,
  });

  final double radius;
  final Color color;
  final Color? border;
  final IconData icon;
  final int iconKey;

  @override
  Widget build(BuildContext context) => Container(
    width: radius * 2,
    height: radius * 2,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: border == null ? null : Border.all(color: border!, width: 2),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.45),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, a) => ScaleTransition(
        scale: a,
        child: RotationTransition(
          turns: Tween(begin: -0.15, end: 0.0).animate(a),
          child: child,
        ),
      ),
      child: Icon(
        icon,
        key: ValueKey(iconKey),
        color: AppPalette.onColor(color),
        size: 26,
      ),
    ),
  );
}

/// Rounded bar with a smooth bowl cut out of its top edge at [notchX].
class _NotchBarPainter extends CustomPainter {
  _NotchBarPainter({
    required this.color,
    required this.notchX,
    required this.circleRadius,
    this.outline,
  });

  final Color color;
  final double notchX;
  final double circleRadius;
  final Color? outline;

  static const _corner = 20.0;

  @override
  void paint(Canvas canvas, Size size) {
    final path = notchPath(size, notchX, circleRadius);
    canvas.drawShadow(path, Colors.black, 10, false);
    canvas.drawPath(path, Paint()..color = color);
    if (outline != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = outline!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  /// The bar outline. The bowl is two cubic curves that start flat on the
  /// top edge and meet flat at the bottom, leaving a gap around the circle.
  static Path notchPath(Size size, double x, double r) {
    final w = size.width;
    final h = size.height;
    const c = _corner;
    final half = r + 18; // half the width of the notch opening
    final depth = r + 7; // how far the bowl dips below the top edge
    // Keep the bowl clear of the rounded corners.
    final cx = x.clamp(c + half, w - c - half);

    return Path()
      ..moveTo(0, c)
      ..quadraticBezierTo(0, 0, c, 0)
      ..lineTo(cx - half, 0)
      ..cubicTo(cx - half + 14, 0, cx - r - 8, depth, cx, depth)
      ..cubicTo(cx + r + 8, depth, cx + half - 14, 0, cx + half, 0)
      ..lineTo(w - c, 0)
      ..quadraticBezierTo(w, 0, w, c)
      ..lineTo(w, h - c)
      ..quadraticBezierTo(w, h, w - c, h)
      ..lineTo(c, h)
      ..quadraticBezierTo(0, h, 0, h - c)
      ..close();
  }

  @override
  bool shouldRepaint(_NotchBarPainter old) =>
      old.color != color ||
      old.notchX != notchX ||
      old.circleRadius != circleRadius ||
      old.outline != outline;
}
