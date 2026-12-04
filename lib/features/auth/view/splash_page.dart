import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../app/theme/app_palette.dart';

/// Animated landing screen: four coloured cards fly in from the corners and
/// fan out, the logo bubble pops in with typing dots, then the name and
/// tagline rise in. Calls [onFinished] when the animation is done.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduled) return;
    _scheduled = true;
    final total = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 400)
        : const Duration(milliseconds: 2500);
    Future.delayed(total, () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    const word = 'RemoteWard';

    // (final offset, start offset, final rotation in turns)
    const cards = [
      (Offset(-62, 10), Offset(-420, -520), -0.07),
      (Offset(62, 10), Offset(420, -520), 0.07),
      (Offset(-26, -14), Offset(-420, 560), -0.025),
      (Offset(26, -14), Offset(420, 560), 0.025),
    ];

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 260,
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  for (final (i, (end, start, turns)) in cards.indexed)
                    Transform.translate(
                          offset: end,
                          child: Transform.rotate(
                            angle: turns * 6.283,
                            child: _SplashCard(
                              color: p.highlights[i % p.highlights.length],
                              palette: p,
                            ),
                          ),
                        )
                        .animate(delay: (80 * i).ms)
                        .move(
                          begin: start - end,
                          end: Offset.zero,
                          duration: 750.ms,
                          curve: Curves.easeOutBack,
                        )
                        .rotate(
                          begin: i.isEven ? -0.35 : 0.35,
                          end: 0,
                          duration: 750.ms,
                          curve: Curves.easeOutCubic,
                        )
                        .fadeIn(duration: 200.ms),
                  const _LogoBubble()
                      .animate(delay: 650.ms)
                      .scaleXY(
                        begin: 0,
                        end: 1,
                        duration: 650.ms,
                        curve: Curves.elasticOut,
                      ),
                ],
              ),
            ),
            const SizedBox(height: 36),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, ch) in word.split('').indexed)
                  Text(
                        ch,
                        style: text.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      )
                      .animate(delay: (1050 + 45 * i).ms)
                      .fadeIn(duration: 250.ms)
                      .slideY(begin: 0.8, curve: Curves.easeOutBack),
              ],
            ),
            const SizedBox(height: 8),
            Text(
                  'Feedback, heard.',
                  style: text.titleMedium?.copyWith(color: p.muted),
                )
                .animate(delay: 1600.ms)
                .fadeIn(duration: 400.ms)
                .then()
                .shimmer(duration: 900.ms, color: p.accent),
          ],
        ),
      ),
    );
  }
}

class _SplashCard extends StatelessWidget {
  const _SplashCard({required this.color, required this.palette});

  final Color color;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) => Container(
    width: 92,
    height: 120,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(22),
      border: palette.outlineWidth > 0
          ? Border.all(color: palette.outline, width: palette.outlineWidth)
          : null,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.15),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
  );
}

/// Speech bubble with three bouncing "typing" dots.
class _LogoBubble extends StatelessWidget {
  const _LogoBubble();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        color: p.accent,
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
                  width: 13,
                  height: 13,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: p.onAccent,
                    shape: BoxShape.circle,
                  ),
                )
                .animate(
                  delay: (1000 + 140 * i).ms,
                  onPlay: (c) => c.repeat(reverse: true),
                )
                .moveY(
                  begin: 4,
                  end: -6,
                  duration: 380.ms,
                  curve: Curves.easeInOut,
                ),
        ],
      ),
    );
  }
}
