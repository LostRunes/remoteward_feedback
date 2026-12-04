import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/logging/log.dart';
import '../../../core/services/biometric_service.dart';
import '../../../data/models/device_owner.dart';
import '../../../data/models/entry_filter.dart';
import '../../../data/repositories/export_repository.dart';

enum ExportStatus { idle, authenticating, exporting, success, failure }

sealed class ExportEvent extends Equatable {
  const ExportEvent();

  @override
  List<Object?> get props => [];
}

final class ExportRequested extends ExportEvent {
  const ExportRequested(
    this.owner, {
    this.alreadyVerified = false,
    this.filter = const EntryFilter(),
  });

  final DeviceOwner owner;

  /// Which entries go into the file; the default is all of them.
  final EntryFilter filter;

  /// True when the owner was just verified (the unlocked entries screen),
  /// so the fingerprint prompt is not shown twice.
  final bool alreadyVerified;

  @override
  List<Object?> get props => [owner, alreadyVerified, filter];
}

class ExportState extends Equatable {
  const ExportState({
    this.status = ExportStatus.idle,
    this.result,
    this.message,
  });

  final ExportStatus status;
  final ExportResult? result;
  final String? message;

  bool get busy =>
      status == ExportStatus.authenticating || status == ExportStatus.exporting;

  ExportState copyWith({
    ExportStatus? status,
    ExportResult? result,
    String? message,
  }) => ExportState(
    status: status ?? this.status,
    result: result ?? this.result,
    message: message,
  );

  @override
  List<Object?> get props => [status, result, message];
}

/// Biometric check, then CSV export to Downloads.
class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc(this._export, this._biometric) : super(const ExportState()) {
    on<ExportRequested>(_onExport);
  }

  final ExportRepository _export;
  final BiometricService _biometric;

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
      final result = await _export.export(e.owner, filter: e.filter);
      emit(state.copyWith(status: ExportStatus.success, result: result));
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
