import 'dart:io';

import '../../core/database/export_log_dao.dart';
import '../../core/error/failures.dart';
import '../../core/logging/log.dart';
import '../../core/services/csv_export_service.dart';
import '../../core/services/storage_service.dart';
import '../models/device_owner.dart';
import '../models/entry_filter.dart';
import '../models/export_record.dart';
import 'feedback_repository.dart';

class ExportResult {
  const ExportResult({
    required this.displayPath,
    required this.count,
    required this.localPath,
  });

  /// Where the owner can find it, e.g. Download/RemoteWardFeedback/x.csv.
  final String displayPath;
  final int count;

  /// Private copy used for the share sheet.
  final String localPath;
}

class ExportRepository {
  ExportRepository(this._feedback, this._csv, this._storage, this._log);

  final FeedbackRepository _feedback;
  final CsvExportService _csv;
  final StorageService _storage;
  final ExportLogDao _log;

  /// Writes the entries matching [filter] to a CSV in Downloads and records
  /// it in the export history.
  Future<ExportResult> export(
    DeviceOwner owner, {
    EntryFilter filter = const EntryFilter(),
    DateTime? now,
  }) async {
    final entries = await _feedback.matching(filter);
    if (entries.isEmpty) {
      throw StorageFailure(
        filter.narrowing
            ? 'No entries match these filters.'
            : 'There is no feedback to export yet.',
      );
    }
    final at = now ?? DateTime.now();
    final fileName = CsvExportService.fileName(at);
    try {
      final (saved, localPath) = await _storage.saveText(
        fileName: fileName,
        contents: _csv.build(owner, entries),
      );
      try {
        await _log.insert(
          ExportRecord(
            fileName: fileName,
            displayPath: saved.displayPath,
            localPath: localPath,
            entryCount: entries.length,
            filterLabel: filter.describe(),
            createdAt: at,
          ),
        );
      } catch (e, st) {
        // The file is saved; a missing history row shouldn't fail the export.
        log.w('Could not record the export', error: e, stackTrace: st);
      }
      return ExportResult(
        displayPath: saved.displayPath,
        count: entries.length,
        localPath: localPath,
      );
    } on StorageException catch (e) {
      throw StorageFailure(e.message);
    } catch (e, st) {
      log.e('CSV export failed', error: e, stackTrace: st);
      throw const StorageFailure('Could not save the CSV file.');
    }
  }

  Future<List<ExportRecord>> history() => _log.all();

  /// Removes the record and the app's private copy. The CSV in Downloads
  /// stays, because the app can't be sure it still owns it.
  Future<void> deleteRecord(ExportRecord record) async {
    await _log.delete(record.id!);
    try {
      final f = File(record.localPath);
      if (await f.exists()) await f.delete();
    } catch (e) {
      log.w('Could not delete ${record.localPath}: $e');
    }
  }

  /// Whether the private copy still exists, so it can be shared again.
  Future<bool> canShare(ExportRecord record) => File(record.localPath).exists();
}
