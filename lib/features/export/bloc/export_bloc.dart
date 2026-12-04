import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/logging/log.dart';
import '../../../core/services/biometric_service.dart';
import '../../../data/models/device_owner.dart';
import '../../../data/repositories/export_repository.dart';
import '../../../data/repositories/feedback_repository.dart';

enum ExportStatus { idle, authenticating, exporting, success, failure }

sealed class ExportEvent extends Equatable {
  const ExportEvent();

  @override
  List<Object?> get props => [];
}

/// Load the entry count for the owner menu. Entries themselves are only
/// shown on the biometric-locked entries screen.
final class ExportOverviewRequested extends ExportEvent {
  const ExportOverviewRequested();
}

final class ExportRequested extends ExportEvent {
  const ExportRequested(this.owner, {this.alreadyVerified = false});

  final DeviceOwner owner;

  /// True when the owner was just verified (the unlocked entries screen),
  /// so the fingerprint prompt is not shown twice.
  final bool alreadyVerified;

  @override
  List<Object?> get props => [owner, alreadyVerified];
}

class ExportState extends Equatable {
  const ExportState({
    this.status = ExportStatus.idle,
    this.entryCount,
    this.result,
    this.message,
  });

  final ExportStatus status;

  /// Null until loaded.
  final int? entryCount;
  final ExportResult? result;
  final String? message;

  bool get busy =>
      status == ExportStatus.authenticating || status == ExportStatus.exporting;

  ExportState copyWith({
    ExportStatus? status,
    int? entryCount,
    ExportResult? result,
    String? message,
  }) => ExportState(
    status: status ?? this.status,
    entryCount: entryCount ?? this.entryCount,
    result: result ?? this.result,
    message: message,
  );

  @override
  List<Object?> get props => [status, entryCount, result, message];
}

/// Biometric check, then CSV export to Downloads.
class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc(this._feedback, this._export, this._biometric)
    : super(const ExportState()) {
    on<ExportOverviewRequested>(_onOverview);
    on<ExportRequested>(_onExport);
  }

  final FeedbackRepository _feedback;
  final ExportRepository _export;
  final BiometricService _biometric;

  Future<void> _onOverview(
    ExportOverviewRequested e,
    Emitter<ExportState> emit,
  ) async {
    try {
      final count = await _feedback.count();
      emit(state.copyWith(entryCount: count));
    } catch (err, st) {
      log.e('Loading entries failed', error: err, stackTrace: st);
      emit(state.copyWith(entryCount: 0));
    }
  }

  Future<void> _onExport(ExportRequested e, Emitter<ExportState> emit) async {
    if (state.busy) return;
    try {
      if (!e.alreadyVerified) {
        emit(state.copyWith(status: ExportStatus.authenticating));
        await _biometric.confirmOwner(
          'Confirm it’s you to export all feedback',
        );
      }
      emit(state.copyWith(status: ExportStatus.exporting));
      final result = await _export.exportAll(e.owner);
      emit(
        state.copyWith(
          status: ExportStatus.success,
          result: result,
          entryCount: result.count,
        ),
      );
    } on Failure catch (f) {
      emit(state.copyWith(status: ExportStatus.failure, message: f.message));
    } catch (err, st) {
      log.e('Export failed', error: err, stackTrace: st);
      emit(
        state.copyWith(
          status: ExportStatus.failure,
          message: 'Export failed. Please try again.',
        ),
      );
    }
  }
}
