import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/database/app_database.dart';
import 'package:remoteward_feedback/core/database/feedback_dao.dart';
import 'package:remoteward_feedback/core/database/owner_dao.dart';
import 'package:remoteward_feedback/core/services/device_info_service.dart';
import 'package:remoteward_feedback/core/services/storage_service.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/models/feedback_models.dart';
import 'package:remoteward_feedback/data/repositories/feedback_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockStorage extends Mock implements StorageService {}

class _MockDevice extends Mock implements DeviceInfoService {}

/// FeedbackRepository.search against a real (in-memory) SQLite database.
void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late FeedbackRepository repo;

  Future<void> add(String title, String name, String category, int day) =>
      FeedbackDao(db).insertEntry(
        FeedbackEntry(
          ownerUid: 'u1',
          userName: name,
          userEmail: '${name.split(' ').first.toLowerCase()}@example.com',
          userPhone: '98765432${day.toString().padLeft(2, '0')}',
          category: category,
          title: title,
          description: 'Details about $title.',
          device: const DeviceDetails(
            model: 'Vivo Y28s',
            osVersion: 'Android 14',
            appVersion: '0.1.0',
          ),
          createdAt: DateTime(2026, 12, day),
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
    await add('App crashes on save', 'Priya Shetty', 'Crash', 1);
    await add('Button is misaligned', 'Rahul Nair', 'UI glitch', 2);
    await add('Reports load slowly', 'Anjali Rao', 'Slow / laggy', 3);
    await add('Crash when uploading video', 'Kiran Bhat', 'Crash', 4);
  });

  tearDown(() => db.close());

  test('without a query, pages newest first with the full total', () async {
    final page1 = await repo.search(limit: 3);
    expect(page1.total, 4);
    expect(page1.items.map((e) => e.userName), [
      'Kiran Bhat',
      'Anjali Rao',
      'Rahul Nair',
    ]);
    final page2 = await repo.search(offset: 3, limit: 3);
    expect(page2.items.map((e) => e.userName), ['Priya Shetty']);
  });

  test('category filter', () async {
    final page = await repo.search(category: 'Crash');
    expect(page.total, 2);
    expect(page.items.map((e) => e.userName), ['Kiran Bhat', 'Priya Shetty']);
  });

  test('fuzzy search tolerates typos', () async {
    expect(
      (await repo.search(query: 'pryia')).items.single.userName,
      'Priya Shetty',
    );
    expect(
      (await repo.search(query: 'misalgined')).items.single.userName,
      'Rahul Nair',
    );
  });

  test('fuzzy search combines with the category filter', () async {
    final page = await repo.search(query: 'video', category: 'Crash');
    expect(page.items.single.userName, 'Kiran Bhat');
    expect((await repo.search(query: 'video', category: 'UI glitch')).total, 0);
  });

  test('search pages in memory', () async {
    final page = await repo.search(query: 'crash', limit: 1);
    expect(page.total, 2);
    expect(page.items, hasLength(1));
  });
}
