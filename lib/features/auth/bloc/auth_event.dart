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

/// The owner set a new display name in the app (empty clears it).
final class OwnerRenamed extends AuthEvent {
  const OwnerRenamed(this.nickname);

  final String nickname;

  @override
  List<Object?> get props => [nickname];
}
