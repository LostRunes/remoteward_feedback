import 'package:sqflite/sqflite.dart';

import '../../data/models/feedback_models.dart';
import 'app_database.dart';

/// All queries on feedback entries and their media.
class FeedbackDao {
  FeedbackDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  /// Saves an entry and its media in one transaction. Returns the entry id.
  Future<int> insertEntry(FeedbackEntry entry) {
    return _db.transaction((txn) async {
      final entryId = await txn.insert('feedback_entry', {
        'owner_uid': entry.ownerUid,
        'user_name': entry.userName,
        'user_email': entry.userEmail,
        'user_phone': entry.userPhone,
        'category': entry.category,
        'title': entry.title,
        'description': entry.description,
        'device_model': entry.device.model,
        'os_version': entry.device.osVersion,
        'app_version': entry.device.appVersion,
        'created_at': entry.createdAt.millisecondsSinceEpoch,
      });
      for (final m in entry.media) {
        await txn.insert('media_attachment', {
          'entry_id': entryId,
          'type': m.type.name,
          'uri': m.uri,
          'display_path': m.displayPath,
          'file_name': m.fileName,
          'size_bytes': m.sizeBytes,
          'created_at': entry.createdAt.millisecondsSinceEpoch,
        });
      }
      return entryId;
    });
  }

  /// Number of entries, optionally only those in [category].
  Future<int> countEntries({String? category}) async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS n FROM feedback_entry'
      '${category == null ? '' : ' WHERE category = ?'}',
      [?category],
    );
    return rows.first['n']! as int;
  }

  /// Entries, newest first, with their media. [limit] null means all.
  Future<List<FeedbackEntry>> entries({
    int? limit,
    int offset = 0,
    String? category,
  }) async {
    final rows = await _db.query(
      'feedback_entry',
      where: category == null ? null : 'category = ?',
      whereArgs: [?category],
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
      offset: offset == 0 ? null : offset,
    );
    if (rows.isEmpty) return const [];

    final ids = rows.map((r) => r['id']! as int).toList();
    final mediaRows = await _db.query(
      'media_attachment',
      where: 'entry_id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'id',
    );
    final mediaByEntry = <int, List<MediaAttachment>>{};
    for (final m in mediaRows) {
      (mediaByEntry[m['entry_id']! as int] ??= []).add(
        MediaAttachment(
          id: m['id']! as int,
          type: MediaType.values.byName(m['type']! as String),
          uri: m['uri']! as String,
          displayPath: m['display_path']! as String,
          fileName: m['file_name']! as String,
          sizeBytes: m['size_bytes']! as int,
        ),
      );
    }

    return [
      for (final r in rows)
        FeedbackEntry(
          id: r['id']! as int,
          ownerUid: r['owner_uid']! as String,
          userName: r['user_name']! as String,
          userEmail: r['user_email']! as String,
          userPhone: r['user_phone']! as String,
          category: r['category']! as String,
          title: r['title']! as String,
          description: r['description']! as String,
          device: DeviceDetails(
            model: r['device_model']! as String,
            osVersion: r['os_version']! as String,
            appVersion: r['app_version']! as String,
          ),
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            r['created_at']! as int,
          ),
          media: mediaByEntry[r['id']! as int] ?? const [],
        ),
    ];
  }
}
