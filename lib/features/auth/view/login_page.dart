import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/widgets/animated_backdrop.dart';
import '../../../app/widgets/app_logo.dart';
import '../../../app/widgets/pill_action_button.dart';
import '../../../app/widgets/theme_picker_sheet.dart';
import '../bloc/auth_bloc.dart';
import 'widgets/step_card_stack.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthFailure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      child: Scaffold(
        body: AnimatedBackdrop(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppLogo(size: 40),
                      const SizedBox(width: 10),
                      Text(
                        'RemoteWard',
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      IconButton.outlined(
                        tooltip: 'Change theme',
                        onPressed: () => showThemePicker(context),
                        icon: const Icon(Icons.palette_outlined),
                        style: IconButton.styleFrom(
                          foregroundColor: p.text,
                          side: BorderSide(
                            color: p.text.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                    ],
                  ).animate().fadeIn(duration: 400.ms),
                  const SizedBox(height: 28),
                  Text(
                        'Every bug,\nheard.',
                        style: text.displayMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.02,
                          letterSpacing: -1.5,
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 500.ms, delay: 100.ms)
                      .slideX(begin: -0.08, curve: Curves.easeOutCubic),
                  const SizedBox(height: 10),
                  Text(
                    'Collect feedback, screenshots and videos from anyone, '
                    'right on this phone.',
                    style: text.bodyLarge?.copyWith(color: p.muted),
                  ).animate().fadeIn(duration: 500.ms, delay: 200.ms),
                  const SizedBox(height: 24),
                  const Expanded(child: StepCardStack()),
                  const SizedBox(height: 24),
                  BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) {
                          final loading = state is AuthLoading;
                          return PillActionButton(
                            label: loading
                                ? 'Signing in…'
                                : 'Continue with Google',
                            loading: loading,
                            onPressed: () => context.read<AuthBloc>().add(
                              const GoogleSignInRequested(),
                            ),
                          );
                        },
                      )
                      .animate()
                      .fadeIn(duration: 400.ms, delay: 900.ms)
                      .slideY(begin: 0.5, curve: Curves.easeOutCubic),
                  const SizedBox(height: 12),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: p.muted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Only the device owner can sign in',
                          style: text.bodySmall?.copyWith(color: p.muted),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 1100.ms),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
