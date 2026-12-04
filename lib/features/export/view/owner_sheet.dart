import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/widgets/owner_avatar.dart';
import '../../../app/widgets/pill_action_button.dart';
import '../../../app/widgets/success_lottie.dart';
import '../../../app/widgets/theme_picker_sheet.dart';
import '../../../core/di/injection.dart';
import '../../../data/models/device_owner.dart';
import '../../../data/models/feedback_models.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/export_bloc.dart';

/// Owner menu: entry count, biometric CSV export, recent entries, theme and
/// sign out.
Future<void> showOwnerSheet(BuildContext context, DeviceOwner owner) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<AuthBloc>()),
          BlocProvider(
            create: (_) =>
                getIt<ExportBloc>()..add(const ExportOverviewRequested()),
          ),
        ],
        child: _OwnerSheet(owner: owner),
      ),
    );

class _OwnerSheet extends StatelessWidget {
  const _OwnerSheet({required this.owner});

  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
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
          initialChildSize: 0.86,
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
                        Text(
                          owner.displayName ?? 'Device owner',
                          style: text.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(owner.email, style: TextStyle(color: p.muted)),
                      ],
                    ),
                  ),
                  const _OwnerBadge(),
                ],
              ),
              const SizedBox(height: 20),
              _StatCard(count: state.entryCount)
                  .animate()
                  .fadeIn(duration: 350.ms)
                  .slideY(begin: 0.2, curve: Curves.easeOutCubic),
              const SizedBox(height: 16),
              PillActionButton(
                label: switch (state.status) {
                  ExportStatus.authenticating => 'Confirm it’s you…',
                  ExportStatus.exporting => 'Exporting…',
                  _ => 'Export all to CSV',
                },
                icon: Icons.fingerprint_rounded,
                loading: state.busy,
                onPressed: (state.entryCount ?? 0) == 0
                    ? null
                    : () => context.read<ExportBloc>().add(
                        ExportRequested(owner),
                      ),
              ).animate().fadeIn(delay: 120.ms),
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
                        child: _ExportDoneCard(
                          path: state.result!.displayPath,
                          count: state.result!.count,
                          localPath: state.result!.localPath,
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 28),
              Text(
                'Latest entries',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (state.entryCount == 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No feedback yet. Entries appear here after the first '
                    'submission.',
                    style: TextStyle(color: p.muted),
                  ),
                ),
              for (final (i, e) in state.recent.indexed)
                _EntryTile(entry: e)
                    .animate(delay: (60 * i).ms)
                    .fadeIn(duration: 300.ms)
                    .slideX(begin: 0.1, curve: Curves.easeOutCubic),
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
                      onPressed: () => _confirmSignOut(context),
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

  Future<void> _confirmSignOut(BuildContext context) async {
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
    if (ok == true && context.mounted) {
      Navigator.pop(context);
      context.read<AuthBloc>().add(const SignOutRequested());
    }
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.count});

  final int? count;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = p.highlights.first;
    final fg = AppPalette.onColor(color);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(p.radius),
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: p.outlineWidth)
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: (count ?? 0).toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => Text(
              count == null ? '–' : v.round().toString(),
              style: TextStyle(
                color: fg,
                fontSize: 56,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -2,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                count == 1
                    ? 'feedback entry\non this phone'
                    : 'feedback entries\non this phone',
                style: TextStyle(color: fg, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Icon(Icons.insights_rounded, color: fg, size: 32)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(begin: 2, end: -4, duration: 1200.ms),
        ],
      ),
    );
  }
}

class _ExportDoneCard extends StatelessWidget {
  const _ExportDoneCard({
    required this.path,
    required this.count,
    required this.localPath,
  });

  final String path;
  final int count;
  final String localPath;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(p.radius),
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: p.outlineWidth)
            : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SuccessLottie(size: 64),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Exported $count ${count == 1 ? 'entry' : 'entries'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SelectableText(path, style: TextStyle(color: p.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                files: [XFile(localPath, mimeType: 'text/csv')],
                subject: 'RemoteWard feedback export',
              ),
            ),
            icon: const Icon(Icons.ios_share_rounded),
            label: const Text('Share or open'),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.95);
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});

  final FeedbackEntry entry;

  static final _date = DateFormat('d MMM, HH:mm');

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(p.radius * 0.7),
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppPalette.onColor(p.card),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.userName} · ${_date.format(entry.createdAt)}',
                  style: TextStyle(
                    color: AppPalette.onColor(p.card).withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: ShapeDecoration(
              color: p.accent,
              shape: const StadiumBorder(),
            ),
            child: Text(
              entry.category,
              style: TextStyle(
                color: p.onAccent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (entry.media.isNotEmpty) ...[
            const SizedBox(width: 6),
            Icon(
              Icons.attach_file_rounded,
              size: 18,
              color: AppPalette.onColor(p.card),
            ),
            Text(
              '${entry.media.length}',
              style: TextStyle(color: AppPalette.onColor(p.card)),
            ),
          ],
        ],
      ),
    );
  }
}
