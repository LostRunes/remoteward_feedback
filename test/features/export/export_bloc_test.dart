import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/error/failures.dart';
import 'package:remoteward_feedback/core/services/biometric_service.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/models/entry_filter.dart';
import 'package:remoteward_feedback/data/repositories/export_repository.dart';
import 'package:remoteward_feedback/features/export/bloc/export_bloc.dart';

class _MockExport extends Mock implements ExportRepository {}

class _MockBiometric extends Mock implements BiometricService {}

void main() {
  const owner = DeviceOwner(uid: 'u1', email: 'owner@gmail.com');
  const result = ExportResult(
    displayPath: 'Download/RemoteWardFeedback/feedback_export.csv',
    count: 3,
    localPath: '/data/exports/feedback_export.csv',
  );

  late _MockExport export;
  late _MockBiometric biometric;

  setUpAll(() {
    registerFallbackValue(owner);
    registerFallbackValue(const EntryFilter());
  });

  setUp(() {
    export = _MockExport();
    biometric = _MockBiometric();
  });

  ExportBloc build() => ExportBloc(export, biometric);

  void exportReturns(Future<ExportResult> Function() answer) => when(
    () => export.export(owner, filter: any(named: 'filter')),
  ).thenAnswer((_) => answer());

  blocTest<ExportBloc, ExportState>(
    'checks biometrics, then exports',
    setUp: () {
      when(() => biometric.confirmOwner(any())).thenAnswer((_) async {});
      exportReturns(() async => result);
    },
    build: build,
    act: (b) => b.add(const ExportRequested(owner)),
    expect: () => [
      const ExportState(status: ExportStatus.authenticating),
      const ExportState(status: ExportStatus.exporting),
      const ExportState(status: ExportStatus.success, result: result),
    ],
  );

  blocTest<ExportBloc, ExportState>(
    'passes the filter on, so only those entries are exported',
    setUp: () => exportReturns(() async => result),
    build: build,
    act: (b) => b.add(
      ExportRequested(
        owner,
        alreadyVerified: true,
        filter: EntryFilter(from: DateTime(2026, 12, 1), tags: const {'Crash'}),
      ),
    ),
    verify: (_) => verify(
      () => export.export(
        owner,
        filter: EntryFilter(from: DateTime(2026, 12, 1), tags: const {'Crash'}),
      ),
    ).called(1),
  );

  blocTest<ExportBloc, ExportState>(
    'does not export when the biometric check fails',
    setUp: () => when(
      () => biometric.confirmOwner(any()),
    ).thenThrow(const BiometricFailure('Verification cancelled.')),
    build: build,
    act: (b) => b.add(const ExportRequested(owner)),
    expect: () => [
      const ExportState(status: ExportStatus.authenticating),
      const ExportState(
        status: ExportStatus.failure,
        message: 'Verification cancelled.',
      ),
    ],
    verify: (_) =>
        verifyNever(() => export.export(any(), filter: any(named: 'filter'))),
  );

  blocTest<ExportBloc, ExportState>(
    'reports a storage failure',
    setUp: () {
      when(() => biometric.confirmOwner(any())).thenAnswer((_) async {});
      exportReturns(
        () async =>
            throw const StorageFailure('There is no feedback to export yet.'),
      );
    },
    build: build,
    act: (b) => b.add(const ExportRequested(owner)),
    expect: () => [
      const ExportState(status: ExportStatus.authenticating),
      const ExportState(status: ExportStatus.exporting),
      const ExportState(
        status: ExportStatus.failure,
        message: 'There is no feedback to export yet.',
      ),
    ],
  );

  blocTest<ExportBloc, ExportState>(
    'skips the fingerprint prompt when already verified',
    setUp: () => exportReturns(() async => result),
    build: build,
    act: (b) => b.add(const ExportRequested(owner, alreadyVerified: true)),
    expect: () => [
      const ExportState(status: ExportStatus.exporting),
      const ExportState(status: ExportStatus.success, result: result),
    ],
    verify: (_) => verifyNever(() => biometric.confirmOwner(any())),
  );
}
