import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/database/app_database.dart';
import 'package:remoteward_feedback/core/database/feedback_dao.dart';
import 'package:remoteward_feedback/core/database/owner_dao.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/models/feedback_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late OwnerDao owners;
  late FeedbackDao feedback;

  const owner = DeviceOwner(
    uid: 'u1',
    email: 'owner@gmail.com',
    displayName: 'Owner',
  );
  const device = DeviceDetails(
    model: 'Vivo Y28s',
    osVersion: 'Android 14 (SDK 34)',
    appVersion: '0.1.0+1',
  );

  FeedbackEntry entry(String title, DateTime at, {int media = 0}) =>
      FeedbackEntry(
        ownerUid: owner.uid,
        userName: 'Priya',
        userEmail: 'priya@example.com',
        userPhone: '9876543210',
        tags: const ['Crash'],
        title: title,
        description: 'It crashed on save.',
        device: device,
        createdAt: at,
        media: [
          for (var i = 0; i < media; i++)
            MediaAttachment(
              type: i.isEven ? MediaType.image : MediaType.video,
              uri: 'content://media/$i',
              displayPath: 'Download/RemoteWardFeedback/media/f$i.jpg',
              fileName: 'f$i.jpg',
              sizeBytes: 1000 + i,
            ),
        ],
      );

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    owners = OwnerDao(db);
    feedback = FeedbackDao(db);
  });

  tearDown(() => db.close());

  group('OwnerDao', () {
    test('is empty at first', () async {
      expect(await owners.getOwner(), isNull);
    });

    test('saves and updates the owner without duplicating', () async {
      await owners.saveOwner(owner);
      await owners.saveOwner(
        const DeviceOwner(
          uid: 'u1',
          email: 'owner@gmail.com',
          displayName: 'New',
        ),
      );
      expect((await owners.getOwner())?.displayName, 'New');
      final rows = await db.db.query('owner');
      expect(rows, hasLength(1));
    });
  });

  group('FeedbackDao', () {
    setUp(() => owners.saveOwner(owner));

    test('saves an entry with its media and reads it back', () async {
      final id = await feedback.insertEntry(
        entry('Save crashes', DateTime(2026, 12, 5, 10), media: 2),
      );
      final all = await feedback.entries();

      expect(all, hasLength(1));
      expect(all.single.id, id);
      expect(all.single.device, device);
      expect(all.single.media.map((m) => m.type), [
        MediaType.image,
        MediaType.video,
      ]);
    });

    test('lists newest first and counts', () async {
      await feedback.insertEntry(entry('old', DateTime(2026, 12, 1)));
      await feedback.insertEntry(entry('new', DateTime(2026, 12, 3)));
      await feedback.insertEntry(entry('mid', DateTime(2026, 12, 2)));

      expect(await feedback.countEntries(), 3);
      expect((await feedback.entries()).map((e) => e.title), [
        'new',
        'mid',
        'old',
      ]);
      expect((await feedback.entries(limit: 2)).map((e) => e.title), [
        'new',
        'mid',
      ]);
    });

    test('rejects an entry for an unknown owner (foreign key)', () async {
      final orphan = FeedbackEntry(
        ownerUid: 'nobody',
        userName: 'A',
        userEmail: 'a@b.co',
        userPhone: '9876543210',
        tags: const ['Other'],
        title: 'x',
        description: 'y',
        device: device,
        createdAt: DateTime(2026),
      );
      await expectLater(feedback.insertEntry(orphan), throwsA(anything));
      expect(await feedback.countEntries(), 0);
    });

    test('rolls back the entry when a media row fails', () async {
      final bad = entry('bad', DateTime(2026), media: 1);
      await db.db.execute('DROP TABLE media_attachment');
      await expectLater(feedback.insertEntry(bad), throwsA(anything));
      expect(await feedback.countEntries(), 0);
    });
  });
}
