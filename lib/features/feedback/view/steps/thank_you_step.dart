import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/settings/haptics.dart';
import '../../../../app/widgets/confetti_burst.dart';
import '../../../../app/widgets/success_lottie.dart';
import '../../../settings/cubit/settings_cubit.dart';
import '../../bloc/feedback_flow_bloc.dart';

/// Lottie tick + confetti, then counts down and starts the next entry.
class ThankYouStep extends StatefulWidget {
  const ThankYouStep({super.key});

  @override
  State<ThankYouStep> createState() => _ThankYouStepState();
}

class _ThankYouStepState extends State<ThankYouStep>
    with SingleTickerProviderStateMixin {
  // From Settings; fixed for this screen once shown.
  late final int _seconds = context.read<SettingsCubit>().state.thankYouSeconds;
  late final AnimationController _timer = AnimationController(
    vsync: this,
    duration: Duration(seconds: _seconds),
  );
  late final String _firstName = context
      .read<FeedbackFlowBloc>()
      .state
      .name
      .split(' ')
      .first;

  @override
  void initState() {
    super.initState();
    Haptics.heavyImpact();
    _timer
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _next();
      })
      ..forward();
  }

  void _next() {
    if (!mounted) return;
    _timer.stop();
    context.read<FeedbackFlowBloc>().add(const FlowReset());
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Stack(
      children: [
        const Positioned.fill(child: ConfettiBurst()),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            children: [
              const Spacer(),
              const SuccessLottie(size: 190),
              const SizedBox(height: 12),
              Text(
                    'Thank you, $_firstName!',
                    textAlign: TextAlign.center,
                    style: text.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 450.ms, duration: 400.ms)
                  .slideY(begin: 0.3, curve: Curves.easeOutCubic),
              const SizedBox(height: 8),
              Text(
                'Your feedback is saved. The team will take it from here.',
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: p.muted),
              ).animate().fadeIn(delay: 650.ms, duration: 400.ms),
              const Spacer(),
              AnimatedBuilder(
                animation: _timer,
                builder: (context, _) {
                  final left = (_seconds * (1 - _timer.value)).ceil().clamp(
                    1,
                    _seconds,
                  );
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox.square(
                        dimension: 44,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: 1 - _timer.value,
                              strokeWidth: 4,
                              color: p.accent,
                              backgroundColor: p.cardAlt,
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              transitionBuilder: (c, a) =>
                                  ScaleTransition(scale: a, child: c),
                              child: Text(
                                '$left',
                                key: ValueKey(left),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Next entry starting…',
                        style: text.bodyMedium?.copyWith(color: p.muted),
                      ),
                    ],
                  );
                },
              ).animate().fadeIn(delay: 900.ms),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _next,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Start the next entry now'),
              ).animate().fadeIn(delay: 1000.ms),
            ],
          ),
        ),
      ],
    );
  }
}
