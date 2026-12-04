import 'package:csv/csv.dart';
import 'package:intl/intl.dart';

import '../../data/models/device_owner.dart';
import '../../data/models/feedback_models.dart';

/// Builds the export CSV with the columns the brief asks for.
class CsvExportService {
  static const headers = [
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description and Media Links',
  ];

  static final _date = DateFormat('d MMM yyyy, HH:mm');

  /// UTF-8 BOM so Excel opens accents and ₹ correctly; CRLF line endings.
  String build(DeviceOwner owner, List<FeedbackEntry> entries) {
    final ownerCell = [
      if (owner.displayName?.isNotEmpty ?? false) owner.displayName!,
      owner.email,
    ].join('\n');

    final rows = <List<String>>[
      headers,
      for (final e in entries)
        [
          ownerCell,
          'Name: ${e.userName}\nEmail: ${e.userEmail}\nPhone: ${e.userPhone}',
          '[${e.category}] ${e.title}',
          '${e.device.model}\n${e.device.osVersion}\nApp ${e.device.appVersion}',
          [
            e.description,
            '',
            'Submitted: ${_date.format(e.createdAt)}',
            if (e.media.isNotEmpty) ...[
              'Media:',
              for (final m in e.media) m.displayPath,
            ],
          ].join('\n'),
        ].map(sanitize).toList(),
    ];
    return Csv(addBom: true).encode(rows);
  }

  /// Guards against CSV/formula injection: a cell that starts with = + - @
  /// (or a tab/CR) would run as a formula in Excel or Sheets.
  static String sanitize(String cell) {
    if (cell.isEmpty) return cell;
    const risky = {'=', '+', '-', '@', '\t', '\r'};
    return risky.contains(cell[0]) ? "'$cell" : cell;
  }

  static String fileName(DateTime now) =>
      'feedback_export_${DateFormat('yyyyMMdd_HHmmss').format(now)}.csv';
}
