import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_palette.dart';
import '../../../app/theme/theme_cubit.dart';
import '../../../app/widgets/app_logo.dart';
import '../../../app/widgets/owner_avatar.dart';
import '../../../app/widgets/theme_picker_sheet.dart';
import '../../../core/di/injection.dart';
import '../../../core/error/failures.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/settings/app_settings.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../entries/view/widgets/filter_sheet.dart' show ChoicePill;
import '../../lock/owner_gate.dart';
import '../../lock/owner_lock_cubit.dart';
import '../../tags/cubit/tags_cubit.dart';
import '../cubit/settings_cubit.dart';
import 'edit_name_dialog.dart';

/// Owner settings: profile, collection, tags, look, privacy, data, account.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => const OwnerGate(
    title: 'Settings are for the owner',
    description:
        'Tags, the daily goal and your data are changed here. Confirm '
        'it’s you to continue.',
    child: _SettingsView(),
  );
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final cubit = context.read<SettingsCubit>();
    final sections = <Widget>[
      const _ProfileCard(),
      const _Section('Collecting feedback'),
      _Tile(
        icon: Icons.flag_outlined,
        title: 'Daily goal',
        subtitle: 'Shown as a progress bar in your profile',
        trailing: _Stepper(
          value: settings.dailyGoal,
          min: AppSettings.goalRange.min,
          max: AppSettings.goalRange.max,
          onChanged: (v) => cubit.update((s) => s.copyWith(dailyGoal: v)),
        ),
      ),
      _Tile(
        icon: Icons.timer_outlined,
        title: 'Thank-you screen',
        subtitle: 'Seconds before the next entry starts',
        below: Wrap(
          spacing: 8,
          children: [
            for (final s in AppSettings.thankYouOptions)
              ChoicePill(
                label: '$s s',
                selected: settings.thankYouSeconds == s,
                onTap: () =>
                    cubit.update((x) => x.copyWith(thankYouSeconds: s)),
              ),
          ],
        ),
      ),
      const _TagsTile(),
      const _Section('Look & feel'),
      _Tile(
        icon: Icons.palette_outlined,
        title: 'Theme',
        subtitle: context.watch<ThemeCubit>().state.label,
        onTap: () => showThemePicker(context),
      ),
      _Tile(
        icon: Icons.vibration_rounded,
        title: 'Vibration',
        subtitle: 'Small taps on buttons and errors',
        trailing: Switch(
          value: settings.haptics,
          onChanged: (v) => cubit.update((s) => s.copyWith(haptics: v)),
        ),
      ),
      const _Section('Privacy'),
      _Tile(
        icon: Icons.lock_clock_outlined,
        title: 'Lock when collecting',
        subtitle:
            'Lock Entries and Settings when you switch back to Feedback. '
            'They also lock after 30 s in the background.',
        trailing: Switch(
          value: settings.lockOnFeedbackTab,
          onChanged: (v) =>
              cubit.update((s) => s.copyWith(lockOnFeedbackTab: v)),
        ),
      ),
      _Tile(
        icon: Icons.lock_outline_rounded,
        title: 'Lock now',
        onTap: () => context.read<OwnerLockCubit>().lock(),
      ),
      const _Section('Your data'),
      _Tile(
        icon: Icons.history_rounded,
        title: 'Export history',
        subtitle: 'Every CSV exported so far',
        onTap: () => context.go(Routes.exportHistory),
      ),
      const _DeleteAllTile(),
      const _Section('Account'),
      _Tile(
        icon: Icons.logout_rounded,
        title: 'Sign out',
        subtitle: 'Saved feedback stays on this phone',
        onTap: () => confirmSignOut(context),
      ),
      const _About(),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: sections
            .animate(interval: 30.ms)
            .fadeIn(duration: 260.ms)
            .slideY(begin: 0.08, curve: Curves.easeOutCubic),
      ),
    );
  }
}

/// Asks first; returns true if the owner signed out.
Future<bool> confirmSignOut(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text(
        'Saved feedback stays on this phone. Only this Google account can '
        'sign back in.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;
  context.read<AuthBloc>().add(const SignOutRequested());
  return true;
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final auth = context.watch<AuthBloc>().state;
    if (auth is! Authenticated) return const SizedBox.shrink();
    final owner = auth.owner;
    final fg = AppPalette.onColor(p.card);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(p.radius),
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: p.outlineWidth)
            : null,
      ),
      child: Row(
        children: [
          OwnerAvatar(owner: owner, radius: 28, hero: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  owner.name ?? 'Device owner',
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                Text(
                  owner.email,
                  style: TextStyle(color: fg.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit name',
            color: fg,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => editOwnerName(context, owner),
          ),
        ],
      ),
    );
  }
}

class _TagsTile extends StatelessWidget {
  const _TagsTile();

  @override
  Widget build(BuildContext context) {
    final tags = context.watch<TagsCubit>().state.tags;
    return _Tile(
      icon: Icons.sell_outlined,
      title: 'Tags',
      subtitle:
          '${tags.length} ${tags.length == 1 ? 'tag' : 'tags'} · '
          'add, rename, recolour, reorder',
      onTap: () => context.push(Routes.manageTags),
      below: tags.isEmpty
          ? null
          : SizedBox(
              height: 14,
              child: Row(
                children: [
                  for (final t in tags.take(12))
                    Container(
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: t.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _DeleteAllTile extends StatelessWidget {
  const _DeleteAllTile();

  Future<void> _run(BuildContext context) async {
    final repo = getIt<FeedbackRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final tags = context.read<TagsCubit>();
    final count = await repo.count();
    if (!context.mounted) return;
    if (count == 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('There is no feedback to delete.')),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: Text('Delete all $count entries?'),
        content: const Text(
          'This can’t be undone. Export them first if you need a copy. '
          'Media files and CSVs in Downloads stay where they are.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      // Destructive, so ask again even though Settings is unlocked.
      await getIt<BiometricService>().confirmOwner(
        'Confirm it’s you to delete all feedback',
      );
      final n = await repo.deleteAll();
      await tags.load(); // usage counts
      messenger.showSnackBar(
        SnackBar(content: Text('Deleted $n ${n == 1 ? 'entry' : 'entries'}.')),
      );
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return _Tile(
      icon: Icons.delete_forever_outlined,
      iconColor: error,
      title: 'Delete all feedback',
      subtitle: 'Asks for your fingerprint or PIN',
      onTap: () => _run(context),
    );
  }
}

class _About extends StatelessWidget {
  const _About();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        children: [
          const AppLogo(size: 52),
          const SizedBox(height: 10),
          const Text(
            'RemoteWard Feedback',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (_, snap) => Text(
              snap.hasData
                  ? 'Version ${snap.data!.version} (${snap.data!.buildNumber})'
                  : ' ',
              style: TextStyle(color: p.muted),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Feedback is stored only on this phone.',
            style: TextStyle(color: p.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
    child: Text(
      label.toUpperCase(),
      style: TextStyle(
        color: AppPalette.of(context).muted,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        fontSize: 12,
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.below,
    this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? below;
  final VoidCallback? onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: p.cardAlt,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(p.radius * 0.6),
          side: p.outlineWidth > 0
              ? BorderSide(color: p.outline, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: iconColor ?? p.text),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: iconColor ?? p.text,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: TextStyle(color: p.muted, fontSize: 13),
                            ),
                        ],
                      ),
                    ),
                    if (trailing != null)
                      trailing!
                    else if (onTap != null)
                      Icon(Icons.chevron_right_rounded, color: p.muted),
                  ],
                ),
                if (below != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 38, top: 10),
                    child: below,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Less',
          visualDensity: VisualDensity.compact,
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: SizedBox(
            key: ValueKey(value),
            width: 30,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.text,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'More',
          visualDensity: VisualDensity.compact,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }
}
