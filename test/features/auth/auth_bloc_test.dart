import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:remoteward_feedback/core/error/failures.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/repositories/auth_repository.dart';
import 'package:remoteward_feedback/features/auth/bloc/auth_bloc.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  const owner = DeviceOwner(uid: 'u1', email: 'owner@gmail.com');
  late _MockAuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  blocTest<AuthBloc, AuthState>(
    'restores an existing session on start',
    setUp: () =>
        when(() => repo.restoreSession()).thenAnswer((_) async => owner),
    build: () => AuthBloc(repo),
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [const Authenticated(owner)],
  );

  blocTest<AuthBloc, AuthState>(
    'is unauthenticated on start without a session',
    setUp: () =>
        when(() => repo.restoreSession()).thenAnswer((_) async => null),
    build: () => AuthBloc(repo),
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [const Unauthenticated()],
  );

  blocTest<AuthBloc, AuthState>(
    'signs in with Google',
    setUp: () => when(() => repo.signIn()).thenAnswer((_) async => owner),
    build: () => AuthBloc(repo),
    act: (bloc) => bloc.add(const GoogleSignInRequested()),
    expect: () => [const AuthLoading(), const Authenticated(owner)],
  );

  blocTest<AuthBloc, AuthState>(
    'goes back to unauthenticated when the user cancels',
    setUp: () => when(() => repo.signIn()).thenThrow(const SignInCancelled()),
    build: () => AuthBloc(repo),
    act: (bloc) => bloc.add(const GoogleSignInRequested()),
    expect: () => [const AuthLoading(), const Unauthenticated()],
  );

  blocTest<AuthBloc, AuthState>(
    'reports a non-owner account',
    setUp: () =>
        when(() => repo.signIn()).thenThrow(NotDeviceOwner('o***@gmail.com')),
    build: () => AuthBloc(repo),
    act: (bloc) => bloc.add(const GoogleSignInRequested()),
    expect: () => [
      const AuthLoading(),
      isA<AuthFailure>().having(
        (s) => s.message,
        'message',
        contains('o***@gmail.com'),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'signs out',
    setUp: () => when(() => repo.signOut()).thenAnswer((_) async {}),
    build: () => AuthBloc(repo),
    act: (bloc) => bloc.add(const SignOutRequested()),
    expect: () => [const Unauthenticated()],
  );
}
