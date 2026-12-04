import 'package:sqflite/sqflite.dart';

import '../../data/models/entry_filter.dart';
import '../../data/models/feedback_models.dart';
import 'app_database.dart';

/// All queries on feedback entries, their tags and their media.
class FeedbackDao {
  FeedbackDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  /// Saves an entry with its tags and media in one transaction. Returns the
  /// entry id.
  Future<int> insertEntry(FeedbackEntry entry) {
    return _db.transaction((txn) async {
      final entryId = await txn.insert('feedback_entry', {
        'owner_uid': entry.ownerUid,
        'user_name': entry.userName,
        'user_email': entry.userEmail,
        'user_phone': entry.userPhone,
        'category': entry.tagLabel,
        'title': entry.title,
        'description': entry.description,
        'device_model': entry.device.model,
        'os_version': entry.device.osVersion,
        'app_version': entry.device.appVersion,
        'created_at': entry.createdAt.millisecondsSinceEpoch,
      });
      for (final (i, tag) in entry.tags.indexed) {
        await txn.insert('entry_tag', {
          'entry_id': entryId,
          'tag': tag,
          'position': i,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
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

  /// Number of entries matching [filter] (its search text is ignored).
  Future<int> countEntries([EntryFilter filter = const EntryFilter()]) async {
    final (where, args) = _where(filter);
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS n FROM feedback_entry'
      '${where == null ? '' : ' WHERE $where'}',
      args,
    );
    return rows.first['n']! as int;
  }

  /// Entries matching [filter] (search text ignored), in its sort order,
  /// with tags and media. [limit] null means all.
  Future<List<FeedbackEntry>> entries({
    EntryFilter filter = const EntryFilter(),
    int? limit,
    int offset = 0,
  }) async {
    final (where, args) = _where(filter);
    final rows = await _db.query(
      'feedback_entry',
      where: where,
      whereArgs: args,
      orderBy: switch (filter.effectiveSort) {
        EntrySort.oldest => 'created_at ASC, id ASC',
        EntrySort.nameAz => 'user_name COLLATE NOCASE ASC, created_at DESC',
        EntrySort.nameZa => 'user_name COLLATE NOCASE DESC, created_at DESC',
        _ => 'created_at DESC, id DESC',
      },
      limit: limit,
      offset: offset == 0 ? null : offset,
    );
    if (rows.isEmpty) return const [];

    final ids = rows.map((r) => r['id']! as int).toList();
    final media = await _mediaFor(ids);
    final tags = await _tagsFor(ids);

    return [
      for (final r in rows)
        FeedbackEntry(
          id: r['id']! as int,
          ownerUid: r['owner_uid']! as String,
          userName: r['user_name']! as String,
          userEmail: r['user_email']! as String,
          userPhone: r['user_phone']! as String,
          tags: tags[r['id']! as int] ?? const [],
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
          media: media[r['id']! as int] ?? const [],
        ),
    ];
  }

  /// Submission times since [since], for the daily and weekly stats.
  Future<List<DateTime>> createdSince(DateTime since) async {
    final rows = await _db.query(
      'feedback_entry',
      columns: ['created_at'],
      where: 'created_at >= ?',
      whereArgs: [since.millisecondsSinceEpoch],
    );
    return [
      for (final r in rows)
        DateTime.fromMillisecondsSinceEpoch(r['created_at']! as int),
    ];
  }

  /// The most used tags with how many entries carry each.
  Future<List<(String, int)>> topTags({int limit = 3}) async {
    final rows = await _db.rawQuery(
      'SELECT tag, COUNT(*) AS n FROM entry_tag '
      'GROUP BY tag ORDER BY n DESC, tag LIMIT ?',
      [limit],
    );
    return [for (final r in rows) (r['tag']! as String, r['n']! as int)];
  }

  /// Deletes every entry; tags and media rows go with them (cascade).
  /// The files in Downloads are left alone.
  Future<int> deleteAll() => _db.delete('feedback_entry');

  (String?, List<Object?>) _where(EntryFilter f) {
    final clauses = <String>[];
    final args = <Object?>[];
    if (f.fromMillis != null) {
      clauses.add('created_at >= ?');
      args.add(f.fromMillis);
    }
    if (f.toMillisExclusive != null) {
      clauses.add('created_at < ?');
      args.add(f.toMillisExclusive);
    }
    if (f.tags.isNotEmpty) {
      clauses.add(
        'id IN (SELECT entry_id FROM entry_tag WHERE tag IN '
        '(${List.filled(f.tags.length, '?').join(',')}))',
      );
      args.addAll(f.tags);
    }
    const hasMedia =
        'EXISTS (SELECT 1 FROM media_attachment m '
        'WHERE m.entry_id = feedback_entry.id)';
    switch (f.attachments) {
      case AttachmentFilter.withMedia:
        clauses.add(hasMedia);
      case AttachmentFilter.withoutMedia:
        clauses.add('NOT $hasMedia');
      case AttachmentFilter.any:
        break;
    }
    return (clauses.isEmpty ? null : clauses.join(' AND '), args);
  }

  String _in(List<int> ids) => List.filled(ids.length, '?').join(',');

  Future<Map<int, List<MediaAttachment>>> _mediaFor(List<int> ids) async {
    final rows = await _db.query(
      'media_attachment',
      where: 'entry_id IN (${_in(ids)})',
      whereArgs: ids,
      orderBy: 'id',
    );
    final byEntry = <int, List<MediaAttachment>>{};
    for (final m in rows) {
      (byEntry[m['entry_id']! as int] ??= []).add(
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
    return byEntry;
  }

  Future<Map<int, List<String>>> _tagsFor(List<int> ids) async {
    final rows = await _db.query(
      'entry_tag',
      where: 'entry_id IN (${_in(ids)})',
      whereArgs: ids,
      orderBy: 'entry_id, position',
    );
    final byEntry = <int, List<String>>{};
    for (final r in rows) {
      (byEntry[r['entry_id']! as int] ??= []).add(r['tag']! as String);
    }
    return byEntry;
  }
}
