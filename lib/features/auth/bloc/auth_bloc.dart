import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/logging/log.dart';
import '../../../data/models/device_owner.dart';
import '../../../data/repositories/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<GoogleSignInRequested>(_onSignIn);
    on<SignOutRequested>(_onSignOut);
    on<OwnerRenamed>(_onRenamed);
  }

  final AuthRepository _repository;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) =>
      _run(emit, () async {
        final owner = await _repository.restoreSession();
        return owner == null ? const Unauthenticated() : Authenticated(owner);
      });

  Future<void> _onSignIn(
    GoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    await _run(emit, () async => Authenticated(await _repository.signIn()));
  }

  Future<void> _onSignOut(SignOutRequested event, Emitter<AuthState> emit) =>
      _run(emit, () async {
        await _repository.signOut();
        return const Unauthenticated();
      });

  Future<void> _onRenamed(OwnerRenamed event, Emitter<AuthState> emit) async {
    final current = state;
    if (current is! Authenticated) return;
    try {
      emit(
        Authenticated(await _repository.rename(current.owner, event.nickname)),
      );
    } catch (e, st) {
      log.e('Renaming the owner failed', error: e, stackTrace: st);
    }
  }

  Future<void> _run(
    Emitter<AuthState> emit,
    Future<AuthState> Function() action,
  ) async {
    try {
      emit(await action());
    } on SignInCancelled {
      emit(const Unauthenticated());
    } on Failure catch (f) {
      emit(AuthFailure(f.message));
    } catch (e, st) {
      log.e('Unexpected auth error', error: e, stackTrace: st);
      emit(const AuthFailure('Something went wrong. Please try again.'));
    }
  }
}
