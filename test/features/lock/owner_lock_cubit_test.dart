import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/error/failures.dart';
import 'package:remoteward_feedback/core/services/biometric_service.dart';
import 'package:remoteward_feedback/features/lock/owner_lock_cubit.dart';

class _MockBiometric extends Mock implements BiometricService {}

void main() {
  late _MockBiometric biometric;
  var now = DateTime(2026, 12, 5, 12);

  setUp(() {
    biometric = _MockBiometric();
    now = DateTime(2026, 12, 5, 12);
    when(() => biometric.confirmOwner(any())).thenAnswer((_) async {});
  });

  OwnerLockCubit build() => OwnerLockCubit(biometric, clock: () => now);
  const unlocked = OwnerLockState(status: LockStatus.unlocked);

  test('starts locked', () {
    expect(build().state.unlocked, isFalse);
  });

  blocTest<OwnerLockCubit, OwnerLockState>(
    'unlocks after the biometric check',
    build: build,
    act: (c) => c.unlock(),
    expect: () => [
      const OwnerLockState(status: LockStatus.unlocking),
      unlocked,
    ],
  );

  blocTest<OwnerLockCubit, OwnerLockState>(
    'stays locked and explains why when the check fails',
    setUp: () => when(
      () => biometric.confirmOwner(any()),
    ).thenThrow(const BiometricFailure('Verification cancelled.')),
    build: build,
    act: (c) async => expect(await c.unlock(), isFalse),
    expect: () => [
      const OwnerLockState(status: LockStatus.unlocking),
      const OwnerLockState(message: 'Verification cancelled.', messageId: 1),
    ],
  );

  blocTest<OwnerLockCubit, OwnerLockState>(
    'does not ask again while unlocked',
    build: build,
    seed: () => unlocked,
    act: (c) async => expect(await c.unlock(), isTrue),
    expect: () => <OwnerLockState>[],
    verify: (_) => verifyNever(() => biometric.confirmOwner(any())),
  );

  blocTest<OwnerLockCubit, OwnerLockState>(
    'a short trip away (share sheet, PIN screen) keeps it unlocked',
    build: build,
    seed: () => unlocked,
    act: (c) {
      c.appPaused();
      now = now.add(const Duration(seconds: 10));
      c.appResumed();
    },
    expect: () => <OwnerLockState>[],
  );

  blocTest<OwnerLockCubit, OwnerLockState>(
    'locks after being away for 30 seconds or more',
    build: build,
    seed: () => unlocked,
    act: (c) {
      c.appPaused();
      now = now.add(OwnerLockCubit.awayLimit);
      c.appResumed();
    },
    expect: () => [const OwnerLockState()],
  );

  blocTest<OwnerLockCubit, OwnerLockState>(
    'lock() locks straight away',
    build: build,
    seed: () => unlocked,
    act: (c) => c.lock(),
    expect: () => [const OwnerLockState()],
  );
}
