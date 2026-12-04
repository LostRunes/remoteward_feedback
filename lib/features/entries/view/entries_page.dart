import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/widgets/pill_action_button.dart';
import '../../../core/di/injection.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../export/bloc/export_bloc.dart';
import '../../export/view/widgets/export_done_card.dart';
import '../../feedback/bloc/feedback_flow_bloc.dart' show feedbackCategories;
import '../bloc/entries_bloc.dart';
import 'widgets/entry_card.dart';
import 'widgets/locked_view.dart';

/// All saved feedback, newest first, with fuzzy search, category filters and
/// export. Locked behind fingerprint / PIN.
class EntriesPage extends StatelessWidget {
  const EntriesPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            getIt<EntriesBloc>()..add(const EntriesUnlockRequested()),
      ),
      BlocProvider(create: (_) => getIt<ExportBloc>()),
    ],
    child: const _EntriesView(),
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
    return BlocConsumer<EntriesBloc, EntriesState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, s) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.message!))),
      buildWhen: (a, b) => a.unlocked != b.unlocked || a.status != b.status,
      builder: (context, state) {
        if (!state.unlocked) {
          return LockedView(
            unlocking: state.status == EntriesStatus.unlocking,
            onUnlock: () =>
                context.read<EntriesBloc>().add(const EntriesUnlockRequested()),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const _Title()),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: _SearchField(controller: _search),
              ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.2),
              const _CategoryFilter().animate().fadeIn(
                delay: 100.ms,
                duration: 300.ms,
              ),
              const SizedBox(height: 6),
              Expanded(
                child: _EntryList(scroll: _scroll, search: _search),
              ),
            ],
          ),
          bottomNavigationBar: const _ExportBar(),
        );
      },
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
        hintText: 'Search names, issues, phone… typos are fine',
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

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final selected = context.select((EntriesBloc b) => b.state.category);
    final options = <String?>[null, ...feedbackCategories];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final c = options[i];
          final on = c == selected;
          return GestureDetector(
            onTap: () =>
                context.read<EntriesBloc>().add(EntriesCategoryChanged(c)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: on ? p.accent : p.cardAlt,
                shape: StadiumBorder(
                  side: p.outlineWidth > 0
                      ? BorderSide(color: p.outline, width: 1.5)
                      : BorderSide.none,
                ),
              ),
              child: Text(
                c ?? 'All',
                style: TextStyle(
                  color: on ? p.onAccent : p.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({required this.scroll, required this.search});

  final ScrollController scroll;
  final TextEditingController search;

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
        // Group by day when sorted by date; search results are sorted by
        // relevance, so they get no day headers.
        final grouped = s.query.trim().isEmpty;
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
                        query: s.query,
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
                  ? 'Try fewer words or another category.'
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

/// Export button pinned under the list. The owner is already verified on
/// this screen, so it exports without asking again.
class _ExportBar extends StatelessWidget {
  const _ExportBar();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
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
              builder: (_) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: ExportDoneCard(
                    path: s.result!.displayPath,
                    count: s.result!.count,
                    localPath: s.result!.localPath,
                  ),
                ),
              ),
            ),
          );
        }
      },
      builder: (context, s) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: PillActionButton(
            label: s.status == ExportStatus.exporting
                ? 'Exporting…'
                : filtering
                ? 'Export all entries to CSV'
                : 'Export to CSV',
            icon: Icons.file_download_outlined,
            loading: s.busy,
            onPressed: auth is! Authenticated || (total == 0 && !filtering)
                ? null
                : () => context.read<ExportBloc>().add(
                    ExportRequested(auth.owner, alreadyVerified: true),
                  ),
          ),
        ),
      ),
    );
  }
}
