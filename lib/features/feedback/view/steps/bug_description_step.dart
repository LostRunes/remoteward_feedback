import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/settings/haptics.dart';
import '../../../../app/widgets/app_text_field.dart';
import '../../../../app/widgets/pill_action_button.dart';
import '../../../../app/widgets/shake.dart';
import '../../../../core/utils/validators.dart';
import '../../../tags/cubit/tags_cubit.dart';
import '../../../tags/view/tag_name_dialog.dart';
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
  late final List<String> _tags = [..._initial.tags];
  bool _tagsMissing = false;

  static const maxTags = 5;
  int _shakes = 0;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _next() {
    final formOk = _form.currentState!.validate();
    setState(() => _tagsMissing = _tags.isEmpty);
    if (formOk && _tags.isNotEmpty) {
      FocusScope.of(context).unfocus();
      context.read<FeedbackFlowBloc>().add(
        BugDescriptionSubmitted(
          tags: List.unmodifiable(_tags),
          title: _title.text,
          description: _description.text,
        ),
      );
    } else {
      Haptics.mediumImpact();
      setState(() => _shakes++);
    }
  }

  void _toggle(String tag) {
    setState(() {
      _tagsMissing = false;
      if (_tags.remove(tag)) return;
      if (_tags.length >= maxTags) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Pick up to $maxTags tags.')),
          );
        return;
      }
      _tags.add(tag);
    });
  }

  Future<void> _newTag() async {
    final cubit = context.read<TagsCubit>();
    final name = await showTagNameDialog(context);
    if (name == null) return;
    final saved = await cubit.add(name);
    if (saved != null && mounted && !_tags.contains(saved)) _toggle(saved);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final tags = context.watch<TagsCubit>().state.tags;
    // Keep picked tags visible even if one was deleted meanwhile.
    final names = [
      for (final t in tags) t.name,
      for (final t in _tags)
        if (!tags.any((x) => x.name == t)) t,
    ];
    return StepScaffold(
      action: PillActionButton(label: 'Next: add media', onPressed: _next),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'What kind of issue?',
                    style: text.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'Pick one or more',
                  style: text.bodySmall?.copyWith(color: p.muted),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Shake(
              trigger: _shakes,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (i, name) in names.indexed)
                    _TagChoice(
                          key: ValueKey(name),
                          label: name,
                          icon: _icons[name] ?? Icons.sell_outlined,
                          selected: _tags.contains(name),
                          onTap: () => _toggle(name),
                        )
                        .animate(delay: (30 * i).ms)
                        .fadeIn(duration: 250.ms)
                        .scaleXY(begin: 0.8, curve: Curves.easeOutBack),
                  _NewTagChip(onTap: _newTag)
                      .animate(delay: (30 * names.length).ms)
                      .fadeIn(duration: 250.ms),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _tagsMissing
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8, left: 4),
                      child: Text(
                        'Pick at least one tag',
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

class _TagChoice extends StatelessWidget {
  const _TagChoice({
    super.key,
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
          Haptics.selectionClick();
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
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: a, child: c),
                  child: Icon(
                    selected ? Icons.check_rounded : icon,
                    key: ValueKey(selected),
                    size: 18,
                    color: fg,
                  ),
                ),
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

class _NewTagChip extends StatelessWidget {
  const _NewTagChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      label: 'Add a new tag',
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: ShapeDecoration(
            shape: StadiumBorder(
              side: BorderSide(
                color: p.muted.withValues(alpha: 0.6),
                width: 1.5,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 18, color: p.text),
              const SizedBox(width: 4),
              Text(
                'New tag',
                style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
