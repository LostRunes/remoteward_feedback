import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/widgets/pill_action_button.dart';

/// Shown until the owner confirms with fingerprint, face or PIN.
class LockedView extends StatelessWidget {
  const LockedView({
    super.key,
    required this.unlocking,
    required this.onUnlock,
    this.title = 'Entries are private',
    this.description =
        'They hold other people’s names, emails and phone numbers. '
        'Confirm it’s you to see them.',
  });

  final String title;
  final String description;

  final bool unlocking;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          children: [
            const Spacer(),
            SizedBox.square(
              dimension: 160,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  for (var i = 0; i < 2; i++)
                    Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: p.accent, width: 2),
                          ),
                        )
                        .animate(delay: (900 * i).ms, onPlay: (c) => c.repeat())
                        .scaleXY(begin: 0.55, end: 1, duration: 1800.ms)
                        .fadeOut(begin: 0.8, duration: 1800.ms),
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.fingerprint_rounded,
                      size: 52,
                      color: p.onAccent,
                    ),
                  ).animate().scaleXY(
                    begin: 0.6,
                    duration: 500.ms,
                    curve: Curves.easeOutBack,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              title,
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ).animate().fadeIn(delay: 150.ms),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: p.muted),
            ).animate().fadeIn(delay: 250.ms),
            const Spacer(),
            PillActionButton(
              label: unlocking ? 'Waiting for you…' : 'Unlock',
              icon: Icons.lock_open_rounded,
              loading: unlocking,
              onPressed: onUnlock,
            ),
          ],
        ),
      ),
    );
  }
}
