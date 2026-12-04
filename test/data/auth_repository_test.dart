import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/error/failures.dart';
import 'package:remoteward_feedback/core/services/auth_service.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/repositories/auth_repository.dart';
import 'package:remoteward_feedback/data/repositories/owner_store.dart';

class _MockAuthService extends Mock implements AuthService {}

void main() {
  const owner = DeviceOwner(uid: 'u1', email: 'owner@gmail.com');
  const stranger = DeviceOwner(uid: 'u2', email: 'other@gmail.com');

  late _MockAuthService service;
  late InMemoryOwnerStore store;
  late AuthRepository repo;

  setUp(() {
    service = _MockAuthService();
    store = InMemoryOwnerStore();
    repo = AuthRepository(service, store);
    when(() => service.signOut()).thenAnswer((_) async {});
  });

  test('first sign-in binds the device to that account', () async {
    when(() => service.signInWithGoogle()).thenAnswer((_) async => owner);

    expect(await repo.signIn(), owner);
    expect(await store.getOwner(), owner);
  });

  test('the owner can sign in again', () async {
    await store.saveOwner(owner);
    when(() => service.signInWithGoogle()).thenAnswer((_) async => owner);

    expect(await repo.signIn(), owner);
    verifyNever(() => service.signOut());
  });

  test('another account is signed out and rejected', () async {
    await store.saveOwner(owner);
    when(() => service.signInWithGoogle()).thenAnswer((_) async => stranger);

    await expectLater(
      repo.signIn(),
      throwsA(
        isA<NotDeviceOwner>().having(
          (f) => f.message,
          'message',
          contains('o***@gmail.com'),
        ),
      ),
    );
    verify(() => service.signOut()).called(1);
    expect(await store.getOwner(), owner);
  });

  test('restoreSession returns null when nobody is signed in', () async {
    when(() => service.currentUser).thenReturn(null);
    expect(await repo.restoreSession(), isNull);
  });
}
