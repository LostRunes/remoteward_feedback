import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/widgets/app_text_field.dart';
import '../../../../app/widgets/pill_action_button.dart';
import '../../../../app/widgets/shake.dart';
import '../../../../core/utils/validators.dart';
import '../../bloc/feedback_flow_bloc.dart';
import '../widgets/step_scaffold.dart';

class BugDescriptionStep extends StatefulWidget {
  const BugDescriptionStep({super.key});

  @override
  State<BugDescriptionStep> createState() => _BugDescriptionStepState();
}

class _BugDescriptionStepState extends State<BugDescriptionStep> {
  static const _icons = {
    'Crash': Icons.warning_amber_rounded,
    'UI glitch': Icons.auto_awesome_mosaic_outlined,
    'Slow / laggy': Icons.hourglass_bottom_rounded,
    'Wrong data': Icons.rule_rounded,
    'Feature request': Icons.lightbulb_outline_rounded,
    'Other': Icons.more_horiz_rounded,
  };

  final _form = GlobalKey<FormState>();
  late final FeedbackFlowState _initial = context
      .read<FeedbackFlowBloc>()
      .state;
  late final _title = TextEditingController(text: _initial.title);
  late final _description = TextEditingController(text: _initial.description);
  late String _category = _initial.category;
  bool _categoryMissing = false;
  int _shakes = 0;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _next() {
    final formOk = _form.currentState!.validate();
    setState(() => _categoryMissing = _category.isEmpty);
    if (formOk && _category.isNotEmpty) {
      FocusScope.of(context).unfocus();
      context.read<FeedbackFlowBloc>().add(
        BugDescriptionSubmitted(
          category: _category,
          title: _title.text,
          description: _description.text,
        ),
      );
    } else {
      HapticFeedback.mediumImpact();
      setState(() => _shakes++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return StepScaffold(
      action: PillActionButton(label: 'Next: add media', onPressed: _next),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'What kind of issue?',
              style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Shake(
              trigger: _shakes,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (i, c) in feedbackCategories.indexed)
                    _CategoryChip(
                          label: c,
                          icon: _icons[c] ?? Icons.label_outline,
                          selected: c == _category,
                          onTap: () => setState(() {
                            _category = c;
                            _categoryMissing = false;
                          }),
                        )
                        .animate(delay: (40 * i).ms)
                        .fadeIn(duration: 250.ms)
                        .scaleXY(begin: 0.8, curve: Curves.easeOutBack),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _categoryMissing
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8, left: 4),
                      child: Text(
                        'Pick a category',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: 24),
            ...[
                  AppTextField(
                    controller: _title,
                    label: 'Short title',
                    hint: 'e.g. App closes when I tap “Save”',
                    icon: Icons.short_text_rounded,
                    validator: Validators.title,
                    maxLength: Validators.titleMax,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: _description,
                    label: 'What happened?',
                    hint:
                        'What were you doing, what did you expect, and what '
                        'happened instead?',
                    icon: Icons.notes_rounded,
                    validator: Validators.description,
                    maxLines: 8,
                    maxLength: Validators.descriptionMax,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ]
                .animate(interval: 80.ms)
                .fadeIn(duration: 350.ms, delay: 200.ms)
                .slideY(begin: 0.2, curve: Curves.easeOutCubic),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.tips_and_updates_outlined, size: 16, color: p.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Steps to reproduce help the most.',
                    style: text.bodySmall?.copyWith(color: p.muted),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 500.ms),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final bg = selected ? p.accent : p.cardAlt;
    final fg = selected ? p.onAccent : p.text;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedScale(
          scale: selected ? 1.05 : 1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: ShapeDecoration(
              color: bg,
              shape: StadiumBorder(
                side: p.outlineWidth > 0
                    ? BorderSide(color: p.outline, width: 1.5)
                    : BorderSide.none,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
