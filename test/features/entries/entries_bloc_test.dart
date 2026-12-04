import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/error/failures.dart';
import 'package:remoteward_feedback/core/services/biometric_service.dart';
import 'package:remoteward_feedback/data/models/feedback_models.dart';
import 'package:remoteward_feedback/data/repositories/feedback_repository.dart';
import 'package:remoteward_feedback/features/entries/bloc/entries_bloc.dart';

class _MockRepo extends Mock implements FeedbackRepository {}

class _MockBiometric extends Mock implements BiometricService {}

FeedbackEntry _entry(int id) => FeedbackEntry(
  id: id,
  ownerUid: 'u1',
  userName: 'User $id',
  userEmail: 'u$id@example.com',
  userPhone: '9876543210',
  category: 'Crash',
  title: 'Issue $id',
  description: 'Something broke ($id).',
  device: const DeviceDetails(model: 'm', osVersion: 'o', appVersion: 'a'),
  createdAt: DateTime(2026, 12, id),
);

void main() {
  late _MockRepo repo;
  late _MockBiometric biometric;

  final first = [_entry(1), _entry(2)];
  final second = [_entry(3)];

  setUp(() {
    repo = _MockRepo();
    biometric = _MockBiometric();
    when(() => biometric.confirmOwner(any())).thenAnswer((_) async {});
    when(
      () => repo.search(
        query: any(named: 'query'),
        category: any(named: 'category'),
        offset: 0,
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => EntriesPage(items: first, total: 3));
    when(
      () => repo.search(
        query: any(named: 'query'),
        category: any(named: 'category'),
        offset: 2,
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => EntriesPage(items: second, total: 3));
  });

  EntriesBloc build() => EntriesBloc(repo, biometric);

  test('starts locked and shows nothing', () {
    final bloc = build();
    expect(bloc.state.status, EntriesStatus.locked);
    expect(bloc.state.unlocked, isFalse);
    expect(bloc.state.entries, isEmpty);
  });

  blocTest<EntriesBloc, EntriesState>(
    'unlocks with biometrics and loads the first page',
    build: build,
    act: (b) => b.add(const EntriesUnlockRequested()),
    expect: () => [
      const EntriesState(status: EntriesStatus.unlocking),
      const EntriesState(status: EntriesStatus.loading),
      EntriesState(status: EntriesStatus.ready, entries: first, total: 3),
    ],
  );

  blocTest<EntriesBloc, EntriesState>(
    'stays locked and loads nothing when verification fails',
    setUp: () => when(
      () => biometric.confirmOwner(any()),
    ).thenThrow(const BiometricFailure('Verification cancelled.')),
    build: build,
    act: (b) => b.add(const EntriesUnlockRequested()),
    expect: () => [
      const EntriesState(status: EntriesStatus.unlocking),
      const EntriesState(
        status: EntriesStatus.locked,
        message: 'Verification cancelled.',
      ),
    ],
    verify: (_) => verifyNever(
      () => repo.search(
        query: any(named: 'query'),
        category: any(named: 'category'),
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ),
  );

  blocTest<EntriesBloc, EntriesState>(
    'ignores searches while locked',
    build: build,
    act: (b) => b.add(const EntriesQueryChanged('crash')),
    wait: const Duration(milliseconds: 300),
    expect: () => <EntriesState>[],
  );

  blocTest<EntriesBloc, EntriesState>(
    'loads the next page and stops when all are loaded',
    build: build,
    seed: () =>
        EntriesState(status: EntriesStatus.ready, entries: first, total: 3),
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
    seed: () =>
        EntriesState(status: EntriesStatus.ready, entries: first, total: 3),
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
        query: 'crash',
      ),
      EntriesState(
        status: EntriesStatus.ready,
        entries: first,
        total: 3,
        query: 'crash',
      ),
    ],
    verify: (_) => verify(
      () => repo.search(
        query: 'crash',
        category: any(named: 'category'),
        offset: 0,
        limit: any(named: 'limit'),
      ),
    ).called(1),
  );

  blocTest<EntriesBloc, EntriesState>(
    'filters by category and clears it again',
    build: build,
    seed: () =>
        EntriesState(status: EntriesStatus.ready, entries: first, total: 3),
    act: (b) async {
      b.add(const EntriesCategoryChanged('Crash'));
      await Future<void>.delayed(Duration.zero);
      b.add(const EntriesCategoryChanged(null));
    },
    expect: () => [
      EntriesState(
        status: EntriesStatus.loading,
        entries: first,
        total: 3,
        category: 'Crash',
      ),
      EntriesState(
        status: EntriesStatus.ready,
        entries: first,
        total: 3,
        category: 'Crash',
      ),
      EntriesState(status: EntriesStatus.loading, entries: first, total: 3),
      EntriesState(status: EntriesStatus.ready, entries: first, total: 3),
    ],
  );
}
