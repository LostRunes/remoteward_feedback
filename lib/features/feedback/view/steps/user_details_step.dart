import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/settings/haptics.dart';
import '../../../../app/widgets/app_text_field.dart';
import '../../../../app/widgets/pill_action_button.dart';
import '../../../../app/widgets/shake.dart';
import '../../../../core/utils/validators.dart';
import '../../bloc/feedback_flow_bloc.dart';
import '../widgets/step_scaffold.dart';

class UserDetailsStep extends StatefulWidget {
  const UserDetailsStep({super.key});

  @override
  State<UserDetailsStep> createState() => _UserDetailsStepState();
}

class _UserDetailsStepState extends State<UserDetailsStep> {
  final _form = GlobalKey<FormState>();
  late final FeedbackFlowState _initial = context
      .read<FeedbackFlowBloc>()
      .state;
  late final _name = TextEditingController(text: _initial.name);
  late final _email = TextEditingController(text: _initial.email);
  late final _phone = TextEditingController(text: _initial.phone);
  int _shakes = 0;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _next() {
    if (_form.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      context.read<FeedbackFlowBloc>().add(
        UserDetailsSubmitted(
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
        ),
      );
    } else {
      Haptics.mediumImpact();
      setState(() => _shakes++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return StepScaffold(
      action: PillActionButton(label: 'Next: the issue', onPressed: _next),
      footnote: Text(
        'Details stay on this phone. Only the owner can export them.',
        textAlign: TextAlign.center,
        style: TextStyle(color: p.muted, fontSize: 12),
      ),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Shake(
            trigger: _shakes,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _HandOverCard(),
                const SizedBox(height: 24),
                ...[
                      AppTextField(
                        controller: _name,
                        label: 'Full name',
                        hint: 'e.g. Priya Shetty',
                        icon: Icons.person_outline_rounded,
                        validator: Validators.name,
                        maxLength: Validators.nameMax,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                      ),
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _email,
                        label: 'Email',
                        hint: 'name@example.com',
                        icon: Icons.alternate_email_rounded,
                        validator: Validators.email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                      ),
                      const SizedBox(height: 20),
                      AppTextField(
                        controller: _phone,
                        label: 'Contact number',
                        hint: '+91 98765 43210',
                        icon: Icons.phone_outlined,
                        validator: Validators.phone,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9+\s-]'),
                          ),
                          LengthLimitingTextInputFormatter(16),
                        ],
                        onSubmitted: (_) => _next(),
                      ),
                    ]
                    .animate(interval: 70.ms)
                    .fadeIn(duration: 350.ms, delay: 150.ms)
                    .slideY(begin: 0.25, curve: Curves.easeOutCubic),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Coloured card with a waving hand: "pass the phone over".
class _HandOverCard extends StatelessWidget {
  const _HandOverCard();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = p.highlights[1 % p.highlights.length];
    final fg = AppPalette.onColor(color);
    return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(p.radius),
            border: p.outlineWidth > 0
                ? Border.all(color: p.outline, width: p.outlineWidth)
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fg.withValues(alpha: 0.12),
                ),
                child: Icon(Icons.waving_hand_rounded, color: fg, size: 28)
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .rotate(
                      begin: -0.04,
                      end: 0.06,
                      duration: 450.ms,
                      alignment: Alignment.bottomRight,
                    ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hand the phone over',
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ask the person reporting the issue to fill this in.',
                      style: TextStyle(color: fg.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms)
        .scaleXY(begin: 0.94, curve: Curves.easeOutBack, duration: 500.ms);
  }
}
