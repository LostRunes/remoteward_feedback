import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../core/services/biometric_service.dart';

enum LockStatus { locked, unlocking, unlocked }

class OwnerLockState extends Equatable {
  const OwnerLockState({
    this.status = LockStatus.locked,
    this.message,
    this.messageId = 0,
  });

  final LockStatus status;

  /// Why the last unlock failed; [messageId] changes each time.
  final String? message;
  final int messageId;

  bool get unlocked => status == LockStatus.unlocked;

  @override
  List<Object?> get props => [status, message, messageId];
}

/// One lock for the owner-only tabs (Entries and Settings). Unlocking asks
/// for fingerprint, face or PIN once; it locks again when the phone goes
/// back to collecting feedback or the app is away for a while.
class OwnerLockCubit extends Cubit<OwnerLockState> {
  OwnerLockCubit(this._biometric, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const OwnerLockState());

  /// Away for longer than this (app in the background) locks it again.
  /// Short trips, like the share sheet or the PIN screen, don't.
  static const awayLimit = Duration(seconds: 30);

  final BiometricService _biometric;
  final DateTime Function() _clock;
  DateTime? _pausedAt;

  /// True once unlocked (immediately if it already was).
  Future<bool> unlock({String reason = 'Confirm it’s you'}) async {
    if (state.unlocked) return true;
    if (state.status == LockStatus.unlocking) return false;
    emit(
      OwnerLockState(status: LockStatus.unlocking, messageId: state.messageId),
    );
    try {
      await _biometric.confirmOwner(reason);
      emit(
        OwnerLockState(status: LockStatus.unlocked, messageId: state.messageId),
      );
      return true;
    } on Failure catch (f) {
      emit(OwnerLockState(message: f.message, messageId: state.messageId + 1));
      return false;
    }
  }

  void lock() {
    if (state.status == LockStatus.unlocked) {
      emit(OwnerLockState(messageId: state.messageId));
    }
  }

  void appPaused() => _pausedAt ??= _clock();

  void appResumed() {
    final at = _pausedAt;
    _pausedAt = null;
    if (at != null && _clock().difference(at) >= awayLimit) lock();
  }
}
