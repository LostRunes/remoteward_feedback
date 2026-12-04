import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_palette.dart';
import '../../../app/widgets/owner_avatar.dart';
import '../../../app/widgets/pill_action_button.dart';
import '../../../app/widgets/theme_picker_sheet.dart';
import '../../../core/di/injection.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../lock/owner_lock_cubit.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../settings/view/edit_name_dialog.dart';
import '../../settings/view/settings_page.dart' show confirmSignOut;
import '../../tags/cubit/tags_cubit.dart';
import '../../tags/view/tag_chip.dart';
import '../bloc/export_bloc.dart';
import '../bloc/stats_cubit.dart';
import 'widgets/export_done_card.dart';

/// Owner menu: today's progress against the daily goal, the last 7 days,
/// top tags, the way into Entries, CSV export, name, theme and sign out.
/// It shows counts only, never other people's details, because anyone
/// holding the phone can open it.
Future<void> showOwnerSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: context.read<AuthBloc>()),
      BlocProvider(create: (_) => getIt<StatsCubit>()..load()),
      BlocProvider(create: (_) => getIt<ExportBloc>()),
    ],
    child: const _OwnerSheet(),
  ),
);

class _OwnerSheet extends StatelessWidget {
  const _OwnerSheet();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final auth = context.watch<AuthBloc>().state;
    if (auth is! Authenticated) return const SizedBox.shrink();
    final owner = auth.owner;
    final stats = context.watch<StatsCubit>().state;
    final goal = context.watch<SettingsCubit>().state.dailyGoal;

    return BlocConsumer<ExportBloc, ExportState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == ExportStatus.failure && state.message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      builder: (context, state) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.9,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: [
              Row(
                children: [
                  OwnerAvatar(owner: owner, radius: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                owner.name ?? 'Device owner',
                                overflow: TextOverflow.ellipsis,
                                style: text.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit name',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: p.muted,
                              ),
                              onPressed: () => editOwnerName(context, owner),
                            ),
                          ],
                        ),
                        Text(owner.email, style: TextStyle(color: p.muted)),
                      ],
                    ),
                  ),
                  const _OwnerBadge(),
                ],
              ),
              const SizedBox(height: 20),
              _GoalCard(
                    stats: stats,
                    goal: goal,
                    onOpen: () => _openEntries(context),
                  )
                  .animate()
                  .fadeIn(duration: 350.ms)
                  .slideY(begin: 0.2, curve: Curves.easeOutCubic),
              const SizedBox(height: 12),
              _WeekCard(stats: stats)
                  .animate()
                  .fadeIn(delay: 80.ms, duration: 350.ms)
                  .slideY(begin: 0.2, curve: Curves.easeOutCubic),
              const SizedBox(height: 16),
              PillActionButton(
                label: 'View entries',
                icon: Icons.view_agenda_outlined,
                onPressed: () => _openEntries(context),
              ).animate().fadeIn(delay: 120.ms),
              const SizedBox(height: 12),
              PillActionButton(
                label: switch (state.status) {
                  ExportStatus.authenticating => 'Confirm it’s you…',
                  ExportStatus.exporting => 'Exporting…',
                  _ => 'Export all to CSV',
                },
                icon: Icons.fingerprint_rounded,
                loading: state.busy,
                onPressed: (stats?.total ?? 0) == 0
                    ? null
                    : () => context.read<ExportBloc>().add(
                        ExportRequested(
                          owner,
                          alreadyVerified: context
                              .read<OwnerLockCubit>()
                              .state
                              .unlocked,
                        ),
                      ),
              ).animate().fadeIn(delay: 160.ms),
              const SizedBox(height: 8),
              Text(
                'Your fingerprint, face or screen lock is required.',
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                child:
                    state.status == ExportStatus.success && state.result != null
                    ? Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: ExportDoneCard(
                          path: state.result!.displayPath,
                          count: state.result!.count,
                          localPath: state.result!.localPath,
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => showThemePicker(context),
                      icon: const Icon(Icons.palette_outlined),
                      label: const Text('Theme'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        if (await confirmSignOut(context) && nav.mounted) {
                          nav.pop();
                        }
                      },
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign out'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openEntries(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.go(Routes.entries);
  }
}

class _OwnerBadge extends StatelessWidget {
  const _OwnerBadge();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: ShapeDecoration(
        color: p.accent,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_user_rounded, size: 14, color: p.onAccent),
          const SizedBox(width: 4),
          Text(
            'Owner',
            style: TextStyle(
              color: p.onAccent,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Today's count against the daily goal, as a number and a filling bar,
/// plus the all-time total.
class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.stats,
    required this.goal,
    required this.onOpen,
  });

  final FeedbackStats? stats;
  final int goal;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = p.highlights.first;
    final fg = AppPalette.onColor(color);
    final today = stats?.todayCount ?? 0;
    final progress = (today / goal).clamp(0.0, 1.0);
    final done = today >= goal;

    return GestureDetector(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(p.radius),
          border: p.outlineWidth > 0
              ? Border.all(color: p.outline, width: p.outlineWidth)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: today.toDouble()),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => Text(
                    stats == null ? '–' : v.round().toString(),
                    style: TextStyle(
                      color: fg,
                      fontSize: 56,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -2,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'of $goal collected today',
                      style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Icon(
                      done
                          ? Icons.emoji_events_rounded
                          : Icons.insights_rounded,
                      color: fg,
                      size: 32,
                    )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(begin: 2, end: -4, duration: 1200.ms),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 14,
                child: Stack(
                  children: [
                    Container(color: fg.withValues(alpha: 0.15)),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: progress),
                      duration: const Duration(milliseconds: 1100),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => FractionallySizedBox(
                        widthFactor: v,
                        child: Container(
                          decoration: BoxDecoration(
                            color: fg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    done
                        ? 'Goal reached — nice work!'
                        : '${goal - today} to go',
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  stats == null ? '' : '${stats!.total} all time',
                  style: TextStyle(color: fg.withValues(alpha: 0.75)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bar per day for the last 7 days, and the most used tags.
class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.stats});

  final FeedbackStats? stats;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = stats;
    final days = s?.lastSevenDays ?? List.filled(7, 0);
    final peak = days.fold(1, (a, b) => b > a ? b : a);
    final today = s?.today ?? DateUtils.dateOnly(DateTime.now());
    final tags = context.watch<TagsCubit>().state;
    const chartHeight = 84.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(p.radius),
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: p.outlineWidth)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Last 7 days',
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '${s?.weekCount ?? 0} entries',
                style: TextStyle(color: p.muted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: chartHeight + 34,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, n) in days.indexed)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          n == 0 ? '' : '$n',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        TweenAnimationBuilder<double>(
                          tween: Tween(end: n / peak),
                          duration: Duration(milliseconds: 600 + 70 * i),
                          curve: Curves.easeOutBack,
                          builder: (_, v, _) => Container(
                            width: 18,
                            height: 4 + (chartHeight - 4) * v.clamp(0.0, 1.1),
                            decoration: BoxDecoration(
                              color: i == 6
                                  ? p.accent
                                  : p.muted.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          DateFormat.E()
                              .format(
                                DateTime(
                                  today.year,
                                  today.month,
                                  today.day - 6 + i,
                                ),
                              )
                              .substring(0, 2),
                          style: TextStyle(
                            color: i == 6 ? p.text : p.muted,
                            fontSize: 11,
                            fontWeight: i == 6
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (s != null && s.topTags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Top tags',
              style: TextStyle(color: p.muted, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (name, n) in s.topTags)
                  TagLabel(name: '$name · $n', color: tagColorOf(tags, name)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
