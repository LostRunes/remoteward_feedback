import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_palette.dart';
import '../../../core/di/injection.dart';
import '../../../data/models/entry_filter.dart';
import '../../../data/models/tag.dart' show tagColors;
import '../../auth/bloc/auth_bloc.dart';
import '../../export/bloc/export_bloc.dart';
import '../../export/view/widgets/export_done_card.dart';
import '../../lock/owner_gate.dart';
import '../../tags/cubit/tags_cubit.dart';
import '../bloc/entries_bloc.dart';
import 'widgets/date_presets.dart';
import 'widgets/entry_card.dart';
import 'widgets/filter_sheet.dart';

/// All saved feedback with fuzzy search, date ranges, tag and attachment
/// filters, sorting and export. Owner-only: locked behind fingerprint / PIN.
class EntriesPage extends StatelessWidget {
  const EntriesPage({super.key});

  @override
  Widget build(BuildContext context) => OwnerGate(
    title: 'Entries are private',
    description:
        'They hold other people’s names, emails and phone numbers. '
        'Confirm it’s you to see them.',
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => getIt<EntriesBloc>()..add(const EntriesStarted()),
        ),
        BlocProvider(create: (_) => getIt<ExportBloc>()),
      ],
      child: const _EntriesView(),
    ),
  );
}

class _EntriesView extends StatefulWidget {
  const _EntriesView();

  @override
  State<_EntriesView> createState() => _EntriesViewState();
}

class _EntriesViewState extends State<_EntriesView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) {
        context.read<EntriesBloc>().add(const EntriesNextPageRequested());
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EntriesBloc, EntriesState>(
      listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
      listener: (context, s) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.message!))),
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const _Title(),
          actions: [
            IconButton(
              tooltip: 'Export history',
              icon: const Icon(Icons.history_rounded),
              onPressed: () => context.push(Routes.exportHistory),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Row(
                children: [
                  Expanded(child: _SearchField(controller: _search)),
                  const SizedBox(width: 10),
                  const _FilterButton(),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.2),
            const _DateRow().animate().fadeIn(delay: 80.ms, duration: 300.ms),
            const _ActiveFilters(),
            const SizedBox(height: 6),
            Expanded(child: _EntryList(scroll: _scroll)),
          ],
        ),
        bottomNavigationBar: const _ExportBar(),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return BlocBuilder<EntriesBloc, EntriesState>(
      buildWhen: (a, b) => a.total != b.total || a.filtering != b.filtering,
      builder: (context, s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Feedback entries'),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              s.filtering
                  ? '${s.total} ${s.total == 1 ? 'match' : 'matches'}'
                  : '${s.total} saved on this phone',
              key: ValueKey('${s.filtering}${s.total}'),
              style: TextStyle(
                color: p.muted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.controller});

  final TextEditingController controller;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final c = widget.controller;
    return TextField(
      controller: c,
      textInputAction: TextInputAction.search,
      onChanged: (v) {
        setState(() {});
        context.read<EntriesBloc>().add(EntriesQueryChanged(v));
      },
      decoration: InputDecoration(
        hintText: 'Search… typos are fine',
        hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.8)),
        prefixIcon: Icon(Icons.search_rounded, color: p.muted),
        suffixIcon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 150),
          child: c.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    c.clear();
                    setState(() {});
                    context.read<EntriesBloc>().add(
                      const EntriesQueryChanged(''),
                    );
                  },
                ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }
}

/// Opens the filter sheet; the badge counts active filters.
class _FilterButton extends StatelessWidget {
  const _FilterButton();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final filter = context.select((EntriesBloc b) => b.state.filter);
    final count = filter.activeCount;
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      backgroundColor: tagColors[6], // coral stands out in every theme
      textColor: Colors.black,
      child: IconButton.filled(
        tooltip: 'Filter and sort',
        style: IconButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          minimumSize: const Size(52, 52),
        ),
        icon: const Icon(Icons.tune_rounded),
        onPressed: () async {
          final bloc = context.read<EntriesBloc>();
          final next = await showFilterSheet(context, bloc.state.filter);
          if (next != null) bloc.add(EntriesFilterChanged(next));
        },
      ),
    );
  }
}

/// Quick date ranges, plus "Pick dates…" for a custom range.
class _DateRow extends StatelessWidget {
  const _DateRow();

  @override
  Widget build(BuildContext context) {
    final filter = context.select((EntriesBloc b) => b.state.filter);
    final preset = DatePreset.of(filter);
    final bloc = context.read<EntriesBloc>();
    final options = [
      DatePreset.all,
      DatePreset.today,
      DatePreset.week,
      DatePreset.month,
    ];
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final d in options) ...[
            ChoicePill(
              label: d.label,
              selected: preset == d,
              onTap: () => bloc.add(EntriesFilterChanged(d.apply(filter))),
            ),
            const SizedBox(width: 8),
          ],
          ChoicePill(
            label: preset == null || !options.contains(preset)
                ? filter.dateLabel ?? 'Pick dates…'
                : 'Pick dates…',
            icon: Icons.date_range_rounded,
            selected: filter.hasDateRange && !options.contains(preset),
            onTap: () async {
              final range = await pickDateRange(context, filter);
              if (range == null) return;
              bloc.add(
                EntriesFilterChanged(
                  filter.copyWith(from: () => range.start, to: () => range.end),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Removable chips for the tags, attachment and sort filters in use.
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final f = context.select((EntriesBloc b) => b.state.filter);
    final tags = context.watch<TagsCubit>().state;
    final bloc = context.read<EntriesBloc>();
    void set(EntryFilter next) => bloc.add(EntriesFilterChanged(next));

    final chips = <Widget>[
      for (final t in f.tags)
        _RemovableChip(
          label: t,
          dot: tags.byName(t)?.color,
          onRemove: () => set(f.copyWith(tags: {...f.tags}..remove(t))),
        ),
      if (f.attachments != AttachmentFilter.any)
        _RemovableChip(
          label: f.attachments.label,
          icon: Icons.attach_file_rounded,
          onRemove: () => set(f.copyWith(attachments: AttachmentFilter.any)),
        ),
      if (f.sort != EntrySort.newest)
        _RemovableChip(
          label: f.sort.label,
          icon: Icons.sort_rounded,
          onRemove: () => set(f.copyWith(sort: EntrySort.newest)),
        ),
    ];
    final anything = chips.isNotEmpty || f.hasDateRange;

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: !anything
          ? const SizedBox(width: double.infinity)
          : SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                children: [
                  for (final c in chips) ...[c, const SizedBox(width: 6)],
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: p.muted,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => set(EntryFilter(query: f.query)),
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                    label: const Text('Clear filters'),
                  ),
                ],
              ),
            ),
    );
  }
}

class _RemovableChip extends StatelessWidget {
  const _RemovableChip({
    required this.label,
    required this.onRemove,
    this.icon,
    this.dot,
  });

  final String label;
  final VoidCallback onRemove;
  final IconData? icon;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.only(left: 10),
      decoration: ShapeDecoration(
        color: p.cardAlt,
        shape: StadiumBorder(
          side: p.outlineWidth > 0
              ? BorderSide(color: p.outline)
              : BorderSide.none,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null)
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
          if (icon != null) ...[
            Icon(icon, size: 15, color: p.text),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: p.text,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          InkResponse(
            onTap: onRemove,
            radius: 16,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(Icons.close_rounded, size: 16, color: p.muted),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).scaleXY(begin: 0.8);
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({required this.scroll});

  final ScrollController scroll;

  static String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat(
      d.year == now.year ? 'EEEE, d MMM' : 'd MMM yyyy',
    ).format(d);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return BlocBuilder<EntriesBloc, EntriesState>(
      builder: (context, s) {
        if (s.status == EntriesStatus.loading && s.entries.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.entries.isEmpty) {
          return _EmptyState(filtering: s.filtering);
        }
        // Day headers only make sense when sorted by date.
        final sort = s.filter.effectiveSort;
        final grouped = sort == EntrySort.newest || sort == EntrySort.oldest;
        final query = s.filter.query;
        final items = <Widget>[];
        String? lastDay;
        for (final (i, e) in s.entries.indexed) {
          final day = _dayLabel(e.createdAt);
          if (grouped && day != lastDay) {
            lastDay = day;
            items.add(
              Padding(
                padding: EdgeInsets.fromLTRB(4, items.isEmpty ? 4 : 18, 4, 8),
                child: Text(
                  day.toUpperCase(),
                  style: TextStyle(
                    color: p.muted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    fontSize: 12,
                  ),
                ),
              ),
            );
          }
          items.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child:
                  EntryCard(
                        entry: e,
                        query: query,
                        showDate: !grouped,
                        onChanged: () => context.read<EntriesBloc>().add(
                          const EntriesRefreshed(),
                        ),
                      )
                      .animate(delay: (40 * (i % EntriesBloc.pageSize)).ms)
                      .fadeIn(duration: 280.ms)
                      .slideY(begin: 0.12, curve: Curves.easeOutCubic),
            ),
          );
        }
        if (s.loadingMore) {
          items.add(
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            final bloc = context.read<EntriesBloc>();
            final next = bloc.stream.first;
            bloc.add(const EntriesRefreshed());
            // No new state is emitted when nothing changed, so don't wait
            // forever for one.
            await next.timeout(
              const Duration(seconds: 2),
              onTimeout: () => bloc.state,
            );
          },
          child: AnimatedOpacity(
            opacity: s.status == EntriesStatus.loading ? 0.5 : 1,
            duration: const Duration(milliseconds: 150),
            child: ListView(
              controller: scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: items,
            ),
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtering});

  final bool filtering;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
                  filtering ? Icons.search_off_rounded : Icons.inbox_outlined,
                  size: 72,
                  color: p.muted,
                )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveY(
                  begin: 0,
                  end: -8,
                  duration: 1400.ms,
                  curve: Curves.easeInOut,
                ),
            const SizedBox(height: 16),
            Text(
              filtering ? 'Nothing matches' : 'No feedback yet',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              filtering
                  ? 'Try fewer words, another date range or fewer tags.'
                  : 'Entries show up here after the first submission.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted),
            ),
          ],
        ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.95),
      ),
    );
  }
}

/// What to export, picked in [_ExportBar]'s sheet.
enum _ExportScope { current, all, range }

/// Export button under the list. The owner already unlocked this tab, so it
/// exports without asking again.
class _ExportBar extends StatelessWidget {
  const _ExportBar();

  Future<void> _choose(BuildContext context) async {
    final auth = context.read<AuthBloc>().state;
    if (auth is! Authenticated) return;
    final entries = context.read<EntriesBloc>().state;
    final exporter = context.read<ExportBloc>();

    final scope = await showModalBottomSheet<_ExportScope>(
      context: context,
      builder: (c) => _ExportScopeSheet(
        filtering: entries.filtering,
        matches: entries.total,
        description: entries.filter.describe(),
      ),
    );
    if (scope == null || !context.mounted) return;

    EntryFilter filter;
    switch (scope) {
      case _ExportScope.current:
        filter = entries.filter;
      case _ExportScope.all:
        filter = const EntryFilter();
      case _ExportScope.range:
        final range = await pickDateRange(context, const EntryFilter());
        if (range == null) return;
        filter = EntryFilter(from: range.start, to: range.end);
    }
    exporter.add(
      ExportRequested(auth.owner, alreadyVerified: true, filter: filter),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final total = context.select((EntriesBloc b) => b.state.total);
    final filtering = context.select((EntriesBloc b) => b.state.filtering);
    return BlocConsumer<ExportBloc, ExportState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, s) {
        if (s.status == ExportStatus.failure && s.message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(s.message!)));
        }
        if (s.status == ExportStatus.success && s.result != null) {
          unawaited(
            showModalBottomSheet<void>(
              context: context,
              builder: (sheet) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExportDoneCard(
                        path: s.result!.displayPath,
                        count: s.result!.count,
                        localPath: s.result!.localPath,
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(sheet);
                          context.push(Routes.exportHistory);
                        },
                        icon: const Icon(Icons.history_rounded),
                        label: const Text('See all exports'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
      },
      builder: (context, s) => Container(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
        decoration: BoxDecoration(
          color: p.canvas,
          border: Border(
            top: BorderSide(color: p.outline.withValues(alpha: 0.4)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                filtering
                    ? '$total shown'
                    : '$total ${total == 1 ? 'entry' : 'entries'}',
                style: TextStyle(color: p.muted, fontWeight: FontWeight.w600),
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
                minimumSize: const Size(0, 48),
              ),
              onPressed: s.busy ? null : () => _choose(context),
              icon: s.busy
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.onAccent,
                      ),
                    )
                  : const Icon(Icons.file_download_outlined),
              label: Text(s.busy ? 'Exporting…' : 'Export CSV'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExportScopeSheet extends StatelessWidget {
  const _ExportScopeSheet({
    required this.filtering,
    required this.matches,
    required this.description,
  });

  final bool filtering;
  final int matches;
  final String description;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    Widget option(
      _ExportScope scope,
      IconData icon,
      String title,
      String subtitle, {
      bool enabled = true,
    }) => ListTile(
      enabled: enabled,
      leading: CircleAvatar(
        backgroundColor: p.cardAlt,
        foregroundColor: p.text,
        child: Icon(icon),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: TextStyle(color: p.muted)),
      onTap: () => Navigator.pop(context, scope),
    );

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              'Export to CSV',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (filtering)
            option(
              _ExportScope.current,
              Icons.filter_alt_outlined,
              'What’s shown ($matches)',
              description,
              enabled: matches > 0,
            ),
          option(
            _ExportScope.all,
            Icons.all_inbox_outlined,
            'All entries',
            'Everything saved on this phone',
          ),
          option(
            _ExportScope.range,
            Icons.date_range_rounded,
            'A date range…',
            'Pick the first and last day',
          ),
          const SizedBox(height: 8),
        ].animate(interval: 40.ms).fadeIn(duration: 200.ms).slideY(begin: 0.1),
      ),
    );
  }
}
