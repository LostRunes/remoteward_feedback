import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../app/theme/app_palette.dart';

/// Overlapping, slightly tilted cards that preview the app's steps. They fly
/// in one after another, then float gently.
class StepCardStack extends StatelessWidget {
  const StepCardStack({super.key});

  static const _steps = [
    ('01', 'Who is reporting', Icons.person_outline_rounded),
    ('02', 'What went wrong', Icons.bug_report_outlined),
    ('03', 'Show us', Icons.photo_library_outlined),
    ('04', 'Export securely', Icons.fingerprint_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        const cardHeight = 118.0;
        final overlap =
            ((constraints.maxHeight - cardHeight) / (_steps.length - 1)).clamp(
              28.0,
              76.0,
            );
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, (number, title, icon)) in _steps.indexed)
              Positioned(
                top: i * overlap,
                left: 0,
                right: 0,
                height: cardHeight,
                child:
                    _StepCard(
                          number: number,
                          title: title,
                          icon: icon,
                          color: p.highlights[i % p.highlights.length],
                          palette: p,
                        )
                        .animate(delay: (250 + 140 * i).ms)
                        .fadeIn(duration: 350.ms)
                        .slideY(
                          begin: 0.9,
                          duration: 600.ms,
                          curve: Curves.easeOutBack,
                        )
                        .rotate(
                          begin: i.isEven ? -0.04 : 0.04,
                          end: i.isEven ? -0.012 : 0.012,
                          duration: 600.ms,
                          curve: Curves.easeOutCubic,
                        )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .moveY(
                          begin: 0,
                          end: -6,
                          duration: (1800 + 260 * i).ms,
                          curve: Curves.easeInOut,
                        ),
              ),
          ],
        );
      },
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.number,
    required this.title,
    required this.icon,
    required this.color,
    required this.palette,
  });

  final String number;
  final String title;
  final IconData icon;
  final Color color;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final fg = AppPalette.onColor(color);
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(palette.radius),
        border: palette.outlineWidth > 0
            ? Border.all(color: palette.outline, width: palette.outlineWidth)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STEP $number',
                    style: text.labelMedium?.copyWith(
                      color: fg.withValues(alpha: 0.7),
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: text.titleLarge?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fg.withValues(alpha: 0.12),
                border: palette.outlineWidth > 0
                    ? Border.all(color: fg, width: 1.5)
                    : null,
              ),
              child: Icon(icon, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}
