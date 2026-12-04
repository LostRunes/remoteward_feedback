import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the local SQLite database and owns the schema and migrations.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const fileName = 'remoteward_feedback.db';
  static const schemaVersion = 1;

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
      }
    }
    await batch.commit(noResult: true);
  }
}
