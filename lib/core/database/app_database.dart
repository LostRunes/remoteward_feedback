import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../data/models/tag.dart';

/// Opens the local SQLite database and owns the schema and migrations.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const fileName = 'remoteward_feedback.db';
  static const schemaVersion = 2;

  /// [factory] and [path] let tests use an in-memory FFI database.
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), fileName);
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _migrate(db, 0, version),
        onUpgrade: _migrate,
      ),
    );
    return AppDatabase._(db);
  }

  Future<void> close() => db.close();

  /// Runs every migration step between [from] and [to]. Add a new `case`
  /// for each schema version.
  static Future<void> _migrate(Database db, int from, int to) async {
    final batch = db.batch();
    for (var v = from + 1; v <= to; v++) {
      switch (v) {
        case 1:
          batch
            ..execute('''
              CREATE TABLE owner (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                firebase_uid TEXT NOT NULL UNIQUE,
                email TEXT NOT NULL,
                display_name TEXT,
                photo_url TEXT,
                created_at INTEGER NOT NULL
              )''')
            ..execute('''
              CREATE TABLE feedback_entry (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                owner_uid TEXT NOT NULL REFERENCES owner(firebase_uid),
                user_name TEXT NOT NULL,
                user_email TEXT NOT NULL,
                user_phone TEXT NOT NULL,
                category TEXT NOT NULL,
                title TEXT NOT NULL,
                description TEXT NOT NULL,
                device_model TEXT NOT NULL,
                os_version TEXT NOT NULL,
                app_version TEXT NOT NULL,
                created_at INTEGER NOT NULL
              )''')
            ..execute('''
              CREATE TABLE media_attachment (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                entry_id INTEGER NOT NULL
                  REFERENCES feedback_entry(id) ON DELETE CASCADE,
                type TEXT NOT NULL CHECK (type IN ('image', 'video')),
                uri TEXT NOT NULL,
                display_path TEXT NOT NULL,
                file_name TEXT NOT NULL,
                size_bytes INTEGER NOT NULL,
                created_at INTEGER NOT NULL
              )''')
            ..execute(
              'CREATE INDEX idx_entry_created ON feedback_entry(created_at)',
            )
            ..execute(
              'CREATE INDEX idx_media_entry ON media_attachment(entry_id)',
            );
        case 2:
          // Tags replace the single category. `category` stays and holds the
          // tags joined with commas, so older readers still see something.
          final now = DateTime.now().millisecondsSinceEpoch;
          batch
            ..execute('''
              CREATE TABLE tag (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE COLLATE NOCASE,
                color INTEGER NOT NULL,
                sort_order INTEGER NOT NULL,
                created_at INTEGER NOT NULL
              )''')
            ..execute('''
              CREATE TABLE entry_tag (
                entry_id INTEGER NOT NULL
                  REFERENCES feedback_entry(id) ON DELETE CASCADE,
                tag TEXT NOT NULL COLLATE NOCASE,
                position INTEGER NOT NULL DEFAULT 0,
                PRIMARY KEY (entry_id, tag)
              )''')
            ..execute('CREATE INDEX idx_entry_tag_tag ON entry_tag(tag)')
            ..execute(
              'INSERT INTO entry_tag (entry_id, tag) '
              'SELECT id, category FROM feedback_entry',
            )
            ..execute('''
              CREATE TABLE export_log (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                file_name TEXT NOT NULL,
                display_path TEXT NOT NULL,
                local_path TEXT NOT NULL,
                entry_count INTEGER NOT NULL,
                filter_label TEXT NOT NULL,
                created_at INTEGER NOT NULL
              )''')
            ..execute('ALTER TABLE owner ADD COLUMN nickname TEXT')
            ..execute(
              'CREATE INDEX idx_entry_name ON feedback_entry(user_name)',
            );
          for (final (i, name) in defaultTags.indexed) {
            batch.insert('tag', {
              'name': name,
              'color': i,
              'sort_order': i,
              'created_at': now,
            });
          }
      }
    }
    await batch.commit(noResult: true);
  }
}
