import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// "STEP 2 OF 3", a segmented progress bar that fills as you move on, and the
/// step title, which slides in when it changes.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.index,
    required this.total,
    required this.title,
    required this.subtitle,
  });

  final int index;
  final int total;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'STEP ${index + 1} OF $total',
              style: text.labelMedium?.copyWith(
                color: p.muted,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Row(
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          height: 6,
                          color: p.cardAlt,
                          alignment: Alignment.centerLeft,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: i <= index ? 1 : 0),
                            duration: Duration(milliseconds: 450 + 120 * i),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => FractionallySizedBox(
                              widthFactor: v,
                              child: Container(color: p.accent),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.25),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topLeft,
            children: [...previous, ?current],
          ),
          child: Column(
            key: ValueKey(title),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: text.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: text.bodyMedium?.copyWith(color: p.muted)),
            ],
          ),
        ),
      ],
    );
  }
}
