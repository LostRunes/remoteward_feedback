import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/database/app_database.dart';
import 'package:remoteward_feedback/core/database/export_log_dao.dart';
import 'package:remoteward_feedback/core/database/feedback_dao.dart';
import 'package:remoteward_feedback/core/database/owner_dao.dart';
import 'package:remoteward_feedback/core/database/tag_dao.dart';
import 'package:remoteward_feedback/core/error/failures.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/models/export_record.dart';
import 'package:remoteward_feedback/data/models/feedback_models.dart';
import 'package:remoteward_feedback/data/models/tag.dart';
import 'package:remoteward_feedback/data/repositories/tag_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  FeedbackEntry entry(List<String> tags) => FeedbackEntry(
    ownerUid: 'u1',
    userName: 'Priya',
    userEmail: 'p@example.com',
    userPhone: '9876543210',
    tags: tags,
    title: 'Crash on save',
    description: 'It crashes.',
    device: const DeviceDetails(model: 'm', osVersion: 'o', appVersion: 'a'),
    createdAt: DateTime(2026, 12, 5),
  );

  group('tags', () {
    late AppDatabase db;
    late TagRepository tags;
    late FeedbackDao feedback;

    setUp(() async {
      db = await AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      await OwnerDao(
        db,
      ).saveOwner(const DeviceOwner(uid: 'u1', email: 'o@gmail.com'));
      tags = TagRepository(TagDao(db));
      feedback = FeedbackDao(db);
    });

    tearDown(() => db.close());

    test('a new install starts with the default tags in order', () async {
      expect([for (final t in await tags.tags()) t.name], defaultTags);
    });

    test('adds a tag at the end with an unused colour', () async {
      final existing = await tags.tags();
      expect(
        await tags.add('  Login   page ', existing: existing),
        'Login page',
      );
      final all = await tags.tags();
      expect(all.last.name, 'Login page');
      expect(all.last.colorIndex, defaultTags.length); // first free colour
    });

    test('rejects duplicate (any case), empty and comma names', () async {
      await expectLater(tags.add('crash'), throwsA(isA<TagFailure>()));
      await expectLater(tags.add('   '), throwsA(isA<TagFailure>()));
      await expectLater(tags.add('a, b'), throwsA(isA<TagFailure>()));
    });

    test('counts usage and renames the tag on entries too', () async {
      await feedback.insertEntry(entry(['Crash', 'UI glitch']));
      final crash = (await tags.tags()).first;
      expect(crash.usage, 1);
      await tags.rename(crash, 'App crash');
      final page = await feedback.entries();
      expect(page.single.tags, ['App crash', 'UI glitch']);
      expect((await tags.tags()).first.usage, 1);
    });

    test('deleting a tag keeps it on old entries', () async {
      await feedback.insertEntry(entry(['Crash']));
      await tags.delete((await tags.tags()).first);
      expect((await tags.tags()).map((t) => t.name), isNot(contains('Crash')));
      expect((await feedback.entries()).single.tags, ['Crash']);
    });

    test('saves a new order and colour', () async {
      final list = await tags.tags();
      await tags.reorder(list.reversed.toList());
      await tags.recolor(list.first, 7);
      final after = await tags.tags();
      expect(after.first.name, 'Other');
      expect(after.last.name, 'Crash');
      expect(after.last.colorIndex, 7);
    });

    test('deleting an entry removes its tag rows (cascade)', () async {
      await feedback.insertEntry(entry(['Crash']));
      await feedback.deleteAll();
      expect(await db.db.query('entry_tag'), isEmpty);
    });

    test('export log keeps records newest first', () async {
      final log = ExportLogDao(db);
      ExportRecord rec(int day) => ExportRecord(
        fileName: 'f$day.csv',
        displayPath: 'Download/RemoteWardFeedback/f$day.csv',
        localPath: '/x/f$day.csv',
        entryCount: day,
        filterLabel: 'All entries',
        createdAt: DateTime(2026, 12, day),
      );
      await log.insert(rec(1));
      final id = await log.insert(rec(2));
      expect(
        [for (final r in await log.all()) r.fileName],
        ['f2.csv', 'f1.csv'],
      );
      await log.delete(id);
      expect((await log.all()).single.entryCount, 1);
    });

    test('nickname is kept when the Google profile is saved again', () async {
      final owners = OwnerDao(db);
      await owners.setNickname('u1', 'Asha');
      await owners.saveOwner(
        const DeviceOwner(uid: 'u1', email: 'o@gmail.com', displayName: 'S D'),
      );
      final owner = (await owners.getOwner())!;
      expect(owner.nickname, 'Asha');
      expect(owner.name, 'Asha');
    });
  });

  test('upgrading from version 1 keeps entries and turns categories into '
      'tags', () async {
    // A file database, so it can be closed and opened again.
    final path =
        '${(await databaseFactoryFfi.getDatabasesPath())}/'
        'migration_test_${DateTime.now().microsecondsSinceEpoch}.db';
    final v1 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            '''
            CREATE TABLE owner (id INTEGER PRIMARY KEY AUTOINCREMENT,
              firebase_uid TEXT NOT NULL UNIQUE, email TEXT NOT NULL,
              display_name TEXT, photo_url TEXT, created_at INTEGER NOT NULL)''',
          );
          await db.execute('''
            CREATE TABLE feedback_entry (id INTEGER PRIMARY KEY AUTOINCREMENT,
              owner_uid TEXT NOT NULL REFERENCES owner(firebase_uid),
              user_name TEXT NOT NULL, user_email TEXT NOT NULL,
              user_phone TEXT NOT NULL, category TEXT NOT NULL,
              title TEXT NOT NULL, description TEXT NOT NULL,
              device_model TEXT NOT NULL, os_version TEXT NOT NULL,
              app_version TEXT NOT NULL, created_at INTEGER NOT NULL)''');
          await db.execute('''
            CREATE TABLE media_attachment (id INTEGER PRIMARY KEY AUTOINCREMENT,
              entry_id INTEGER NOT NULL
                REFERENCES feedback_entry(id) ON DELETE CASCADE,
              type TEXT NOT NULL CHECK (type IN ('image', 'video')),
              uri TEXT NOT NULL, display_path TEXT NOT NULL,
              file_name TEXT NOT NULL, size_bytes INTEGER NOT NULL,
              created_at INTEGER NOT NULL)''');
          await db.insert('owner', {
            'firebase_uid': 'u1',
            'email': 'o@gmail.com',
            'created_at': 0,
          });
          for (final c in ['Wrong data', 'Crash']) {
            await db.insert('feedback_entry', {
              'owner_uid': 'u1',
              'user_name': 'A',
              'user_email': 'a@b.co',
              'user_phone': '9876543210',
              'category': c,
              'title': 't $c',
              'description': 'd',
              'device_model': 'm',
              'os_version': 'o',
              'app_version': 'a',
              'created_at': 1,
            });
          }
        },
      ),
    );
    await v1.close();

    final db = await AppDatabase.open(factory: databaseFactoryFfi, path: path);
    addTearDown(() async {
      await db.close();
      await databaseFactoryFfi.deleteDatabase(path);
    });
    expect(await db.db.getVersion(), AppDatabase.schemaVersion);
    final entries = await FeedbackDao(db).entries();
    expect(
      {for (final e in entries) e.title: e.tags},
      {
        't Wrong data': ['Wrong data'],
        't Crash': ['Crash'],
      },
    );
    final tagList = await TagDao(db).tags();
    expect(tagList.map((t) => t.name), defaultTags);
    expect(tagList.firstWhere((t) => t.name == 'Crash').usage, 1);
    expect((await OwnerDao(db).getOwner())!.nickname, isNull);
  });
}
