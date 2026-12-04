import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/data/models/entry_filter.dart';
import 'package:remoteward_feedback/data/models/feedback_models.dart';
import 'package:remoteward_feedback/data/repositories/feedback_repository.dart';
import 'package:remoteward_feedback/features/entries/bloc/entries_bloc.dart';

class _MockRepo extends Mock implements FeedbackRepository {}

FeedbackEntry _entry(int id) => FeedbackEntry(
  id: id,
  ownerUid: 'u1',
  userName: 'User $id',
  userEmail: 'u$id@example.com',
  userPhone: '9876543210',
  tags: const ['Crash'],
  title: 'Issue $id',
  description: 'Something broke ($id).',
  device: const DeviceDetails(model: 'm', osVersion: 'o', appVersion: 'a'),
  createdAt: DateTime(2026, 12, id),
);

void main() {
  late _MockRepo repo;
  late StreamController<void> changes;

  final first = [_entry(1), _entry(2)];
  final second = [_entry(3)];

  setUpAll(() => registerFallbackValue(const EntryFilter()));

  setUp(() {
    repo = _MockRepo();
    changes = StreamController<void>.broadcast();
    when(() => repo.changes).thenAnswer((_) => changes.stream);
    when(
      () => repo.search(any(), offset: 0, limit: any(named: 'limit')),
    ).thenAnswer((_) async => EntriesPage(items: first, total: 3));
    when(
      () => repo.search(any(), offset: 2, limit: any(named: 'limit')),
    ).thenAnswer((_) async => EntriesPage(items: second, total: 3));
  });

  tearDown(() => changes.close());

  EntriesBloc build() => EntriesBloc(repo);
  final ready = EntriesState(
    status: EntriesStatus.ready,
    entries: first,
    total: 3,
  );

  blocTest<EntriesBloc, EntriesState>(
    'loads the first page on start',
    build: build,
    act: (b) => b.add(const EntriesStarted()),
    expect: () => [ready],
  );

  blocTest<EntriesBloc, EntriesState>(
    'reloads when an entry is saved elsewhere',
    build: build,
    seed: () => ready,
    act: (_) => changes.add(null),
    expect: () => <EntriesState>[], // same page again: no new state
    verify: (_) => verify(
      () => repo.search(any(), offset: 0, limit: any(named: 'limit')),
    ).called(1),
  );

  blocTest<EntriesBloc, EntriesState>(
    'loads the next page and stops when all are loaded',
    build: build,
    seed: () => ready,
    act: (b) async {
      b.add(const EntriesNextPageRequested());
      await Future<void>.delayed(Duration.zero);
      b.add(const EntriesNextPageRequested());
    },
    expect: () => [
      EntriesState(
        status: EntriesStatus.ready,
        entries: first,
        total: 3,
        loadingMore: true,
      ),
      EntriesState(
        status: EntriesStatus.ready,
        entries: [...first, ...second],
        total: 3,
      ),
    ],
  );

  blocTest<EntriesBloc, EntriesState>(
    'only the last of several quick searches runs',
    build: build,
    seed: () => ready,
    act: (b) {
      b
        ..add(const EntriesQueryChanged('c'))
        ..add(const EntriesQueryChanged('cr'))
        ..add(const EntriesQueryChanged('crash'));
    },
    wait: const Duration(milliseconds: 400),
    expect: () => [
      EntriesState(
        status: EntriesStatus.loading,
        entries: first,
        total: 3,
        filter: const EntryFilter(query: 'crash'),
      ),
      EntriesState(
        status: EntriesStatus.ready,
        entries: first,
        total: 3,
        filter: const EntryFilter(query: 'crash'),
      ),
    ],
    verify: (_) => verify(
      () => repo.search(
        const EntryFilter(query: 'crash'),
        offset: 0,
        limit: any(named: 'limit'),
      ),
    ).called(1),
  );

  blocTest<EntriesBloc, EntriesState>(
    'applies sheet filters but keeps the search text',
    build: build,
    seed: () => EntriesState(
      status: EntriesStatus.ready,
      entries: first,
      total: 3,
      filter: const EntryFilter(query: 'crash'),
    ),
    act: (b) => b.add(
      EntriesFilterChanged(
        EntryFilter(
          query: 'ignored',
          from: DateTime(2026, 12),
          tags: const {'Crash'},
          sort: EntrySort.oldest,
        ),
      ),
    ),
    verify: (b) {
      final expected = EntryFilter(
        query: 'crash',
        from: DateTime(2026, 12),
        tags: const {'Crash'},
        sort: EntrySort.oldest,
      );
      expect(b.state.filter, expected);
      verify(
        () => repo.search(expected, offset: 0, limit: any(named: 'limit')),
      ).called(1);
    },
  );

  blocTest<EntriesBloc, EntriesState>(
    'clearing the search drops the "best match" sort',
    build: build,
    seed: () => EntriesState(
      status: EntriesStatus.ready,
      entries: first,
      total: 3,
      filter: const EntryFilter(query: 'crash', sort: EntrySort.relevance),
    ),
    act: (b) => b.add(const EntriesQueryChanged('')),
    wait: const Duration(milliseconds: 300),
    verify: (b) => expect(b.state.filter, const EntryFilter()),
  );

  blocTest<EntriesBloc, EntriesState>(
    'shows a message when loading fails',
    setUp: () => when(
      () => repo.search(any(), offset: 0, limit: any(named: 'limit')),
    ).thenThrow(Exception('disk')),
    build: build,
    act: (b) => b.add(const EntriesStarted()),
    expect: () => [
      const EntriesState(
        status: EntriesStatus.failure,
        message: 'Could not load entries.',
        messageId: 1,
      ),
    ],
  );
}
