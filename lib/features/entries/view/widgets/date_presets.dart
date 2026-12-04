import 'package:flutter/material.dart';

import '../../../../data/models/entry_filter.dart';

/// Quick date ranges for the entries list and exports.
enum DatePreset {
  all('All time'),
  today('Today'),
  yesterday('Yesterday'),
  week('Last 7 days'),
  month('Last 30 days'),
  thisMonth('This month');

  const DatePreset(this.label);
  final String label;

  /// (first day, last day), both inclusive; nulls for no bound.
  (DateTime?, DateTime?) range(DateTime now) {
    final today = DateUtils.dateOnly(now);
    DateTime daysAgo(int n) => DateTime(today.year, today.month, today.day - n);
    return switch (this) {
      DatePreset.all => (null, null),
      DatePreset.today => (today, today),
      DatePreset.yesterday => (daysAgo(1), daysAgo(1)),
      DatePreset.week => (daysAgo(6), today),
      DatePreset.month => (daysAgo(29), today),
      DatePreset.thisMonth => (DateTime(today.year, today.month), today),
    };
  }

  EntryFilter apply(EntryFilter f, [DateTime? now]) {
    final (from, to) = range(now ?? DateTime.now());
    return f.copyWith(from: () => from, to: () => to);
  }

  /// The preset [f]'s dates match, or null for a custom range.
  static DatePreset? of(EntryFilter f, [DateTime? now]) {
    final n = now ?? DateTime.now();
    DateTime? day(DateTime? d) => d == null ? null : DateUtils.dateOnly(d);
    for (final p in values) {
      final (from, to) = p.range(n);
      if (day(f.from) == from && day(f.to) == to) return p;
    }
    return null;
  }
}

/// Opens the date range picker, starting from [f]'s range.
Future<DateTimeRange?> pickDateRange(BuildContext context, EntryFilter f) {
  final today = DateUtils.dateOnly(DateTime.now());
  return showDateRangePicker(
    context: context,
    firstDate: DateTime(2020),
    lastDate: today,
    initialDateRange: f.from == null
        ? null
        : DateTimeRange(start: f.from!, end: f.to ?? today),
    helpText: 'Pick a date range',
    saveText: 'Apply',
  );
}
