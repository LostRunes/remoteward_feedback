import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

enum EntrySort {
  newest('Newest first'),
  oldest('Oldest first'),
  nameAz('Name A–Z'),
  nameZa('Name Z–A'),
  relevance('Best match');

  const EntrySort(this.label);
  final String label;
}

enum AttachmentFilter {
  any('Any'),
  withMedia('With media'),
  withoutMedia('No media');

  const AttachmentFilter(this.label);
  final String label;
}

/// What the entries list shows: search text, date range, tags, attachments
/// and sort order. Also decides what an export contains.
class EntryFilter extends Equatable {
  const EntryFilter({
    this.query = '',
    this.from,
    this.to,
    this.tags = const {},
    this.attachments = AttachmentFilter.any,
    this.sort = EntrySort.newest,
  });

  final String query;

  /// First day included (time ignored), or null for no lower bound.
  final DateTime? from;

  /// Last day included (time ignored), or null for no upper bound.
  final DateTime? to;

  /// Entries with any of these tags. Empty means every tag.
  final Set<String> tags;
  final AttachmentFilter attachments;
  final EntrySort sort;

  bool get hasQuery => query.trim().isNotEmpty;
  bool get hasDateRange => from != null || to != null;

  /// Anything narrowing the list (sort order doesn't count).
  bool get narrowing =>
      hasQuery ||
      hasDateRange ||
      tags.isNotEmpty ||
      attachments != AttachmentFilter.any;

  /// Filters set in the filter sheet, for the badge on its button.
  int get activeCount =>
      (hasDateRange ? 1 : 0) +
      tags.length +
      (attachments != AttachmentFilter.any ? 1 : 0) +
      (sort != EntrySort.newest ? 1 : 0);

  /// Sort actually used: "best match" needs a query.
  EntrySort get effectiveSort =>
      sort == EntrySort.relevance && !hasQuery ? EntrySort.newest : sort;

  /// Start of [from], in milliseconds, for SQL.
  int? get fromMillis => from == null
      ? null
      : DateTime(from!.year, from!.month, from!.day).millisecondsSinceEpoch;

  /// Start of the day after [to], in milliseconds, for SQL (exclusive).
  int? get toMillisExclusive => to == null
      ? null
      : DateTime(to!.year, to!.month, to!.day + 1).millisecondsSinceEpoch;

  static final _d = DateFormat('d MMM');
  static final _dy = DateFormat('d MMM yyyy');

  /// `5 Dec`, `1 – 5 Dec 2026`, `Since 1 Dec` …
  String? get dateLabel {
    if (!hasDateRange) return null;
    final now = DateTime.now();
    String fmt(DateTime d) => (d.year == now.year ? _d : _dy).format(d);
    if (from != null && to != null) {
      final same =
          from!.year == to!.year &&
          from!.month == to!.month &&
          from!.day == to!.day;
      return same ? fmt(from!) : '${fmt(from!)} – ${fmt(to!)}';
    }
    return from != null ? 'Since ${fmt(from!)}' : 'Until ${fmt(to!)}';
  }

  /// Short description for the export history, e.g. `1 – 5 Dec · Crash`.
  String describe() {
    final parts = [
      ?dateLabel,
      if (tags.isNotEmpty) tags.join(', '),
      if (attachments != AttachmentFilter.any) attachments.label,
      if (hasQuery) '“${query.trim()}”',
    ];
    return parts.isEmpty ? 'All entries' : parts.join(' · ');
  }

  EntryFilter copyWith({
    String? query,
    DateTime? Function()? from,
    DateTime? Function()? to,
    Set<String>? tags,
    AttachmentFilter? attachments,
    EntrySort? sort,
  }) => EntryFilter(
    query: query ?? this.query,
    from: from == null ? this.from : from(),
    to: to == null ? this.to : to(),
    tags: tags ?? this.tags,
    attachments: attachments ?? this.attachments,
    sort: sort ?? this.sort,
  );

  /// Same filter with the search text and sheet filters cleared, sort kept.
  EntryFilter cleared() => EntryFilter(query: query, sort: sort);

  @override
  List<Object?> get props => [query, from, to, tags, attachments, sort];
}
