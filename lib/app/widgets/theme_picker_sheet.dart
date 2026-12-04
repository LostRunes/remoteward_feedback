import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../theme/app_palette.dart';
import '../theme/theme_cubit.dart';

Future<void> showThemePicker(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<ThemeCubit>(),
        child: const _ThemePickerSheet(),
      ),
    );

class _ThemePickerSheet extends StatelessWidget {
  const _ThemePickerSheet();

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<ThemeCubit>().state;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose a look',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            for (final (i, v) in AppThemeVariant.values.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child:
                    _ThemeTile(
                          variant: v,
                          selected: v == selected,
                          onTap: () => context.read<ThemeCubit>().select(v),
                        )
                        .animate(delay: (60 * i).ms)
                        .fadeIn(duration: 250.ms)
                        .slideY(begin: 0.2, curve: Curves.easeOutCubic),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.variant,
    required this.selected,
    required this.onTap,
  });

  final AppThemeVariant variant;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = variant.palette;
    final current = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '${variant.label} theme',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: 250.ms,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.canvas,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? current.accent : current.outline,
              width: selected ? 3 : 1,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 44,
                child: Stack(
                  children: [
                    for (final (i, c) in p.highlights.take(3).indexed)
                      Positioned(
                        left: i * 16.0,
                        child: Container(
                          width: 32,
                          height: 44,
                          decoration: BoxDecoration(
                            color: c,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: p.outlineWidth > 0 ? p.outline : p.canvas,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      variant.label,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      variant.description,
                      style: TextStyle(color: p.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              AnimatedScale(
                scale: selected ? 1 : 0,
                duration: 250.ms,
                curve: Curves.easeOutBack,
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: p.accent,
                  child: Icon(Icons.check_rounded, size: 18, color: p.onAccent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
