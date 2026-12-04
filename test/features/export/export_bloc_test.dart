import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/error/failures.dart';
import 'package:remoteward_feedback/core/services/biometric_service.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/repositories/export_repository.dart';
import 'package:remoteward_feedback/data/repositories/feedback_repository.dart';
import 'package:remoteward_feedback/features/export/bloc/export_bloc.dart';

class _MockFeedback extends Mock implements FeedbackRepository {}

class _MockExport extends Mock implements ExportRepository {}

class _MockBiometric extends Mock implements BiometricService {}

void main() {
  const owner = DeviceOwner(uid: 'u1', email: 'owner@gmail.com');
  const result = ExportResult(
    displayPath: 'Download/RemoteWardFeedback/feedback_export.csv',
    count: 3,
    localPath: '/data/exports/feedback_export.csv',
  );

  late _MockFeedback feedback;
  late _MockExport export;
  late _MockBiometric biometric;

  setUpAll(() => registerFallbackValue(owner));

  setUp(() {
    feedback = _MockFeedback();
    export = _MockExport();
    biometric = _MockBiometric();
  });

  ExportBloc build() => ExportBloc(feedback, export, biometric);

  blocTest<ExportBloc, ExportState>(
    'loads the entry count',
    setUp: () {
      when(() => feedback.count()).thenAnswer((_) async => 3);
    },
    build: build,
    act: (b) => b.add(const ExportOverviewRequested()),
    expect: () => [const ExportState(entryCount: 3)],
  );

  blocTest<ExportBloc, ExportState>(
    'checks biometrics, then exports',
    setUp: () {
      when(() => biometric.confirmOwner(any())).thenAnswer((_) async {});
      when(() => export.exportAll(owner)).thenAnswer((_) async => result);
    },
    build: build,
    act: (b) => b.add(const ExportRequested(owner)),
    expect: () => [
      const ExportState(status: ExportStatus.authenticating),
      const ExportState(status: ExportStatus.exporting),
      const ExportState(
        status: ExportStatus.success,
        result: result,
        entryCount: 3,
      ),
    ],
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
    verify: (_) => verifyNever(() => export.exportAll(any())),
  );

  blocTest<ExportBloc, ExportState>(
    'reports a storage failure',
    setUp: () {
      when(() => biometric.confirmOwner(any())).thenAnswer((_) async {});
      when(
        () => export.exportAll(owner),
      ).thenThrow(const StorageFailure('There is no feedback to export yet.'));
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
    setUp: () =>
        when(() => export.exportAll(owner)).thenAnswer((_) async => result),
    build: build,
    act: (b) => b.add(const ExportRequested(owner, alreadyVerified: true)),
    expect: () => [
      const ExportState(status: ExportStatus.exporting),
      const ExportState(
        status: ExportStatus.success,
        result: result,
        entryCount: 3,
      ),
    ],
    verify: (_) => verifyNever(() => biometric.confirmOwner(any())),
  );
}
