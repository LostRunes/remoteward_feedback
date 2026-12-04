import '../../core/error/failures.dart';
import '../../core/logging/log.dart';
import '../../core/services/csv_export_service.dart';
import '../../core/services/storage_service.dart';
import '../models/device_owner.dart';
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
  ExportRepository(this._feedback, this._csv, this._storage);

  final FeedbackRepository _feedback;
  final CsvExportService _csv;
  final StorageService _storage;

  Future<ExportResult> exportAll(DeviceOwner owner, {DateTime? now}) async {
    final entries = await _feedback.all();
    if (entries.isEmpty) {
      throw const StorageFailure('There is no feedback to export yet.');
    }
    try {
      final (saved, localPath) = await _storage.saveText(
        fileName: CsvExportService.fileName(now ?? DateTime.now()),
        contents: _csv.build(owner, entries),
      );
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
}
