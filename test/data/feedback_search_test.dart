import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/database/app_database.dart';
import 'package:remoteward_feedback/core/database/feedback_dao.dart';
import 'package:remoteward_feedback/core/database/owner_dao.dart';
import 'package:remoteward_feedback/core/services/device_info_service.dart';
import 'package:remoteward_feedback/core/services/storage_service.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/models/entry_filter.dart';
import 'package:remoteward_feedback/data/models/feedback_models.dart';
import 'package:remoteward_feedback/data/repositories/feedback_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockStorage extends Mock implements StorageService {}

class _MockDevice extends Mock implements DeviceInfoService {}

/// FeedbackRepository search, filters, sorting and stats against a real
/// (in-memory) SQLite database.
void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late FeedbackRepository repo;

  Future<void> add(
    String title,
    String name,
    List<String> tags,
    int day, {
    bool media = false,
  }) => FeedbackDao(db).insertEntry(
    FeedbackEntry(
      ownerUid: 'u1',
      userName: name,
      userEmail: '${name.split(' ').first.toLowerCase()}@example.com',
      userPhone: '98765432${day.toString().padLeft(2, '0')}',
      tags: tags,
      title: title,
      description: 'Details about $title.',
      device: const DeviceDetails(
        model: 'Vivo Y28s',
        osVersion: 'Android 14',
        appVersion: '0.1.0',
      ),
      createdAt: DateTime(2026, 12, day, 10),
      media: [
        if (media)
          const MediaAttachment(
            type: MediaType.image,
            uri: 'content://1',
            displayPath: 'Download/RemoteWardFeedback/media/a.jpg',
            fileName: 'a.jpg',
            sizeBytes: 10,
          ),
      ],
    ),
  );

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    await OwnerDao(
      db,
    ).saveOwner(const DeviceOwner(uid: 'u1', email: 'owner@gmail.com'));
    repo = FeedbackRepository(FeedbackDao(db), _MockStorage(), _MockDevice());
    await add('App crashes on save', 'Priya Shetty', ['Crash'], 1, media: true);
    await add('Button is misaligned', 'Rahul Nair', ['UI glitch'], 2);
    await add('Reports load slowly', 'Anjali Rao', ['Slow / laggy'], 3);
    await add('Crash when uploading video', 'Kiran Bhat', [
      'Crash',
      'UI glitch',
    ], 4);
  });

  tearDown(() => db.close());

  List<String> names(EntriesPage p) => [for (final e in p.items) e.userName];

  test('without a query, pages newest first with the full total', () async {
    final page1 = await repo.search(const EntryFilter(), limit: 3);
    expect(page1.total, 4);
    expect(names(page1), ['Kiran Bhat', 'Anjali Rao', 'Rahul Nair']);
    final page2 = await repo.search(const EntryFilter(), offset: 3, limit: 3);
    expect(names(page2), ['Priya Shetty']);
  });

  test('loads tags in the order they were picked', () async {
    final page = await repo.search(const EntryFilter(), limit: 1);
    expect(page.items.single.tags, ['Crash', 'UI glitch']);
  });

  test('tag filter matches any of the tags, case-insensitively', () async {
    final crash = await repo.search(const EntryFilter(tags: {'crash'}));
    expect(names(crash), ['Kiran Bhat', 'Priya Shetty']);
    final either = await repo.search(
      const EntryFilter(tags: {'Slow / laggy', 'UI glitch'}),
    );
    expect(either.total, 3);
  });

  test('date range includes both end days', () async {
    final page = await repo.search(
      EntryFilter(from: DateTime(2026, 12, 2), to: DateTime(2026, 12, 3)),
    );
    expect(names(page), ['Anjali Rao', 'Rahul Nair']);
    final since = await repo.search(EntryFilter(from: DateTime(2026, 12, 4)));
    expect(names(since), ['Kiran Bhat']);
  });

  test('attachment filter', () async {
    final withMedia = await repo.search(
      const EntryFilter(attachments: AttachmentFilter.withMedia),
    );
    expect(names(withMedia), ['Priya Shetty']);
    final without = await repo.search(
      const EntryFilter(attachments: AttachmentFilter.withoutMedia),
    );
    expect(without.total, 3);
  });

  test('sorts oldest first and by name', () async {
    expect(
      names(await repo.search(const EntryFilter(sort: EntrySort.oldest))),
      ['Priya Shetty', 'Rahul Nair', 'Anjali Rao', 'Kiran Bhat'],
    );
    expect(
      names(await repo.search(const EntryFilter(sort: EntrySort.nameAz))),
      ['Anjali Rao', 'Kiran Bhat', 'Priya Shetty', 'Rahul Nair'],
    );
    expect(
      names(await repo.search(const EntryFilter(sort: EntrySort.nameZa))).first,
      'Rahul Nair',
    );
  });

  test('fuzzy search tolerates typos', () async {
    expect(
      (await repo.search(
        const EntryFilter(query: 'pryia'),
      )).items.single.userName,
      'Priya Shetty',
    );
    expect(
      (await repo.search(
        const EntryFilter(query: 'misalgined'),
      )).items.single.userName,
      'Rahul Nair',
    );
  });

  test('fuzzy search combines with the other filters', () async {
    final page = await repo.search(
      const EntryFilter(query: 'video', tags: {'Crash'}),
    );
    expect(page.items.single.userName, 'Kiran Bhat');
    expect(
      (await repo.search(
        const EntryFilter(query: 'video', tags: {'Slow / laggy'}),
      )).total,
      0,
    );
  });

  test('search keeps the chosen sort unless it is "best match"', () async {
    // Both crash entries match; oldest first puts Priya before Kiran.
    final oldest = await repo.search(
      const EntryFilter(query: 'crash', sort: EntrySort.oldest),
    );
    expect(names(oldest), ['Priya Shetty', 'Kiran Bhat']);
  });

  test('search pages in memory', () async {
    final page = await repo.search(const EntryFilter(query: 'crash'), limit: 1);
    expect(page.total, 2);
    expect(page.items, hasLength(1));
  });

  test('matching returns every entry for an export', () async {
    final all = await repo.matching(
      EntryFilter(from: DateTime(2026, 12, 2), sort: EntrySort.oldest),
    );
    expect(
      [for (final e in all) e.userName],
      ['Rahul Nair', 'Anjali Rao', 'Kiran Bhat'],
    );
  });

  test('stats count today, the last 7 days and top tags', () async {
    final s = await repo.stats(now: DateTime(2026, 12, 4, 18));
    expect(s.total, 4);
    expect(s.todayCount, 1);
    expect(s.lastSevenDays, [0, 0, 0, 1, 1, 1, 1]);
    expect(s.topTags.first, ('Crash', 2));
  });

  test('deleteAll removes entries and tells listeners', () async {
    final changed = expectLater(repo.changes, emits(null));
    expect(await repo.deleteAll(), 4);
    await changed;
    expect(await repo.count(), 0);
  });
}
