part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// App start: restore a previous session if there is one.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class GoogleSignInRequested extends AuthEvent {
  const GoogleSignInRequested();
}

final class SignOutRequested extends AuthEvent {
  const SignOutRequested();
}
