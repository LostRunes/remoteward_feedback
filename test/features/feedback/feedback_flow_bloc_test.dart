import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/error/failures.dart';
import 'package:remoteward_feedback/core/services/media_picker_service.dart';
import 'package:remoteward_feedback/data/models/feedback_models.dart';
import 'package:remoteward_feedback/data/repositories/feedback_repository.dart';
import 'package:remoteward_feedback/features/feedback/bloc/feedback_flow_bloc.dart';

class _MockRepo extends Mock implements FeedbackRepository {}

class _MockPicker extends Mock implements MediaPickerService {}

class _FakeSubmission extends Fake implements FeedbackSubmission {}

void main() {
  late _MockRepo repo;
  late _MockPicker picker;

  PickedMedia media(int i, {int size = 1000}) => PickedMedia(
    path: '/tmp/f$i.jpg',
    fileName: 'f$i.jpg',
    type: MediaType.image,
    sizeBytes: size,
  );

  const details = FeedbackFlowState(
    step: FlowStep.media,
    name: 'Priya',
    email: 'p@example.com',
    phone: '9876543210',
    tags: ['Crash'],
    title: 'Crash on save',
    description: 'It crashes on save.',
  );

  setUpAll(() {
    registerFallbackValue(_FakeSubmission());
    registerFallbackValue(MediaSource.gallery);
  });

  setUp(() {
    repo = _MockRepo();
    picker = _MockPicker();
  });

  FeedbackFlowBloc build() => FeedbackFlowBloc(repo, picker);

  blocTest<FeedbackFlowBloc, FeedbackFlowState>(
    'user details move to the bug step and normalise the phone',
    build: build,
    act: (b) => b.add(
      const UserDetailsSubmitted(
        name: ' Priya ',
        email: 'p@example.com ',
        phone: '+91 98765 43210',
      ),
    ),
    expect: () => [
      isA<FeedbackFlowState>()
          .having((s) => s.step, 'step', FlowStep.bugDescription)
          .having((s) => s.name, 'name', 'Priya')
          .having((s) => s.phone, 'phone', '9876543210'),
    ],
  );

  blocTest<FeedbackFlowBloc, FeedbackFlowState>(
    'back goes to the previous step and keeps the answers',
    build: build,
    seed: () => details,
    act: (b) => b.add(const StepBackRequested()),
    expect: () => [
      details.copyWith(step: FlowStep.bugDescription, forward: false),
    ],
  );

  blocTest<FeedbackFlowBloc, FeedbackFlowState>(
    'adds picked media, skipping files over 50 MB',
    setUp: () => when(
      () => picker.pick(MediaSource.gallery, limit: 5),
    ).thenAnswer((_) async => [media(1), media(2, size: 60 << 20)]),
    build: build,
    seed: () => details,
    act: (b) => b.add(const MediaPickRequested(MediaSource.gallery)),
    expect: () => [
      isA<FeedbackFlowState>()
          .having((s) => s.media, 'media', [media(1)])
          .having((s) => s.message, 'message', contains('over 50 MB')),
    ],
  );

  blocTest<FeedbackFlowBloc, FeedbackFlowState>(
    'refuses to pick when 5 files are attached',
    build: build,
    seed: () => details.copyWith(media: [for (var i = 0; i < 5; i++) media(i)]),
    act: (b) => b.add(const MediaPickRequested(MediaSource.gallery)),
    expect: () => [
      isA<FeedbackFlowState>().having(
        (s) => s.message,
        'message',
        contains('up to 5'),
      ),
    ],
    verify: (_) =>
        verifyNever(() => picker.pick(any(), limit: any(named: 'limit'))),
  );

  blocTest<FeedbackFlowBloc, FeedbackFlowState>(
    'removes media',
    build: build,
    seed: () => details.copyWith(media: [media(1), media(2)]),
    act: (b) => b.add(MediaRemoved(media(1))),
    expect: () => [
      details.copyWith(media: [media(2)]),
    ],
  );

  blocTest<FeedbackFlowBloc, FeedbackFlowState>(
    'submitting saves and shows the thank-you step',
    setUp: () =>
        when(
          () => repo.submit(any(), ownerUid: any(named: 'ownerUid')),
        ).thenAnswer(
          (_) async => FeedbackEntry(
            id: 1,
            ownerUid: 'u1',
            userName: 'Priya',
            userEmail: 'p@example.com',
            userPhone: '9876543210',
            tags: const ['Crash'],
            title: 'Crash on save',
            description: 'It crashes on save.',
            device: const DeviceDetails(
              model: 'm',
              osVersion: 'o',
              appVersion: 'a',
            ),
            createdAt: DateTime(2026),
          ),
        ),
    build: build,
    seed: () => details,
    act: (b) => b.add(const FeedbackSubmitted('u1')),
    expect: () => [
      details.copyWith(status: SubmitStatus.saving),
      details.copyWith(step: FlowStep.thankYou),
    ],
  );

  blocTest<FeedbackFlowBloc, FeedbackFlowState>(
    'a failed save stays on the media step with a message',
    setUp: () => when(
      () => repo.submit(any(), ownerUid: any(named: 'ownerUid')),
    ).thenThrow(const StorageFailure('Disk full')),
    build: build,
    seed: () => details,
    act: (b) => b.add(const FeedbackSubmitted('u1')),
    expect: () => [
      details.copyWith(status: SubmitStatus.saving),
      isA<FeedbackFlowState>()
          .having((s) => s.step, 'step', FlowStep.media)
          .having((s) => s.status, 'status', SubmitStatus.idle)
          .having((s) => s.message, 'message', 'Disk full'),
    ],
  );

  blocTest<FeedbackFlowBloc, FeedbackFlowState>(
    'reset starts a fresh entry',
    build: build,
    seed: () => details.copyWith(step: FlowStep.thankYou),
    act: (b) => b.add(const FlowReset()),
    expect: () => [const FeedbackFlowState()],
  );
}
