import 'package:sqflite/sqflite.dart';

import '../../data/models/export_record.dart';
import 'app_database.dart';

/// History of CSV exports.
class ExportLogDao {
  ExportLogDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  Future<int> insert(ExportRecord r) => _db.insert('export_log', {
    'file_name': r.fileName,
    'display_path': r.displayPath,
    'local_path': r.localPath,
    'entry_count': r.entryCount,
    'filter_label': r.filterLabel,
    'created_at': r.createdAt.millisecondsSinceEpoch,
  });

  /// Newest first.
  Future<List<ExportRecord>> all() async {
    final rows = await _db.query(
      'export_log',
      orderBy: 'created_at DESC, id DESC',
    );
    return [
      for (final r in rows)
        ExportRecord(
          id: r['id']! as int,
          fileName: r['file_name']! as String,
          displayPath: r['display_path']! as String,
          localPath: r['local_path']! as String,
          entryCount: r['entry_count']! as int,
          filterLabel: r['filter_label']! as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            r['created_at']! as int,
          ),
        ),
    ];
  }

  Future<void> delete(int id) =>
      _db.delete('export_log', where: 'id = ?', whereArgs: [id]);
}
