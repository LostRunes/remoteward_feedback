import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/widgets/pill_action_button.dart';
import '../../../../data/models/entry_filter.dart';
import '../../../tags/cubit/tags_cubit.dart';
import 'date_presets.dart';

/// Sort, date range, tags and attachments. Returns the new filter, or null
/// if dismissed.
Future<EntryFilter?> showFilterSheet(
  BuildContext context,
  EntryFilter current,
) => showModalBottomSheet<EntryFilter>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => BlocProvider.value(
    value: context.read<TagsCubit>(),
    child: _FilterSheet(initial: current),
  ),
);

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final EntryFilter initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late EntryFilter _f = widget.initial;

  Future<void> _custom() async {
    final range = await pickDateRange(context, _f);
    if (range == null) return;
    setState(
      () => _f = _f.copyWith(from: () => range.start, to: () => range.end),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final tags = context.watch<TagsCubit>().state.tags;
    final preset = DatePreset.of(_f);
    // Tags that are filtered on but were deleted since.
    final extraTags = _f.tags.where(
      (t) => !tags.any((x) => x.name.toLowerCase() == t.toLowerCase()),
    );

    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(
        label,
        style: text.labelLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: p.muted,
          letterSpacing: 0.6,
        ),
      ),
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Filter & sort',
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(
                    () => _f = EntryFilter(query: widget.initial.query),
                  ),
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                heading('SORT BY'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in EntrySort.values)
                      if (s != EntrySort.relevance || _f.hasQuery)
                        ChoicePill(
                          label: s.label,
                          selected: _f.effectiveSort == s,
                          onTap: () =>
                              setState(() => _f = _f.copyWith(sort: s)),
                        ),
                  ],
                ),
                heading('DATE'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in DatePreset.values)
                      ChoicePill(
                        label: d.label,
                        selected: preset == d,
                        onTap: () => setState(() => _f = d.apply(_f)),
                      ),
                    ChoicePill(
                      label: preset == null
                          ? _f.dateLabel ?? 'Pick dates…'
                          : 'Pick dates…',
                      icon: Icons.date_range_rounded,
                      selected: preset == null,
                      onTap: _custom,
                    ),
                  ],
                ),
                heading('TAGS · ANY OF'),
                if (tags.isEmpty && extraTags.isEmpty)
                  Text('No tags yet.', style: TextStyle(color: p.muted))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in [
                        for (final t in tags) (t.name, t.color),
                        for (final t in extraTags) (t, null),
                      ])
                        ChoicePill(
                          label: t.$1,
                          dot: t.$2,
                          selected: _f.tags.contains(t.$1),
                          onTap: () => setState(() {
                            final next = {..._f.tags};
                            if (!next.remove(t.$1)) next.add(t.$1);
                            _f = _f.copyWith(tags: next);
                          }),
                        ),
                    ],
                  ),
                heading('ATTACHMENTS'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final a in AttachmentFilter.values)
                      ChoicePill(
                        label: a.label,
                        selected: _f.attachments == a,
                        onTap: () =>
                            setState(() => _f = _f.copyWith(attachments: a)),
                      ),
                  ],
                ),
              ].animate(interval: 25.ms).fadeIn(duration: 220.ms),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: PillActionButton(
                label: 'Show results',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.pop(context, _f),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.dot,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final fg = selected ? p.onAccent : p.text;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: ShapeDecoration(
          color: selected ? p.accent : p.cardAlt,
          shape: StadiumBorder(
            side: p.outlineWidth > 0
                ? BorderSide(color: p.outline, width: 1.5)
                : BorderSide.none,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot != null) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            if (icon != null) ...[
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(color: fg, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
