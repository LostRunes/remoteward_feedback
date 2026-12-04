import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/di/injection.dart';
import '../../../data/models/export_record.dart';
import '../../lock/owner_gate.dart';
import '../bloc/export_history_cubit.dart';

/// Every CSV export so far, newest first, with share and remove.
class ExportHistoryPage extends StatelessWidget {
  const ExportHistoryPage({super.key});

  @override
  Widget build(BuildContext context) => OwnerGate(
    title: 'Export history is private',
    description: 'Confirm it’s you to see and share past exports.',
    child: BlocProvider(
      create: (_) => getIt<ExportHistoryCubit>()..load(),
      child: const _HistoryView(),
    ),
  );
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Export history')),
      body: BlocBuilder<ExportHistoryCubit, ExportHistoryState>(
        builder: (context, s) {
          if (s.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.records.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                          Icons.history_toggle_off_rounded,
                          size: 72,
                          color: p.muted,
                        )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .rotate(begin: -0.03, end: 0.03, duration: 1600.ms),
                    const SizedBox(height: 16),
                    Text(
                      'No exports yet',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'CSV files you export show up here, so you can share '
                      'them again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.muted),
                    ),
                  ],
                ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.95),
              ),
            );
          }
          final total = s.records.fold(0, (a, r) => a + r.entryCount);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text(
                '${s.records.length} '
                '${s.records.length == 1 ? 'export' : 'exports'} · '
                '$total rows in total',
                style: TextStyle(color: p.muted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              for (final (i, r) in s.records.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child:
                      _RecordCard(
                            record: r,
                            canShare: s.shareable.contains(r.id),
                          )
                          .animate(delay: (40 * i.clamp(0, 10)).ms)
                          .fadeIn(duration: 260.ms)
                          .slideX(begin: 0.08, curve: Curves.easeOutCubic),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record, required this.canShare});

  final ExportRecord record;
  final bool canShare;

  static final _date = DateFormat('EEE d MMM yyyy · HH:mm');

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remove from history?'),
        content: Text(
          'The CSV in ${record.displayPath} stays on the phone. Only this '
          'record and the app’s private copy are removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<ExportHistoryCubit>().delete(record);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final fg = AppPalette.onColor(p.card);
    final muted = fg.withValues(alpha: 0.65);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(p.radius * 0.75),
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: p.accent,
                child: Icon(Icons.table_view_rounded, color: p.onAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${record.entryCount} '
                      '${record.entryCount == 1 ? 'entry' : 'entries'}',
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      _date.format(record.createdAt),
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: canShare ? 'Share or open' : 'Private copy removed',
                color: fg,
                onPressed: canShare
                    ? () => SharePlus.instance.share(
                        ShareParams(
                          files: [
                            XFile(record.localPath, mimeType: 'text/csv'),
                          ],
                          subject: 'RemoteWard feedback export',
                        ),
                      )
                    : null,
                icon: const Icon(Icons.ios_share_rounded),
              ),
              IconButton(
                tooltip: 'Remove from history',
                color: muted,
                onPressed: () => _delete(context),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Pill(icon: Icons.filter_alt_outlined, text: record.filterLabel),
              _Pill(icon: Icons.folder_outlined, text: record.displayPath),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final fg = AppPalette.onColor(p.cardAlt);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: ShapeDecoration(
        color: p.cardAlt,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
