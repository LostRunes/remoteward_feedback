import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/logging/log.dart';
import '../../../data/models/export_record.dart';
import '../../../data/repositories/export_repository.dart';

class ExportHistoryState extends Equatable {
  const ExportHistoryState({
    this.records = const [],
    this.shareable = const {},
    this.loading = true,
  });

  final List<ExportRecord> records;

  /// Ids whose private copy still exists and can be shared.
  final Set<int> shareable;
  final bool loading;

  @override
  List<Object?> get props => [records, shareable, loading];
}

/// Past CSV exports, newest first.
class ExportHistoryCubit extends Cubit<ExportHistoryState> {
  ExportHistoryCubit(this._repository) : super(const ExportHistoryState());

  final ExportRepository _repository;

  Future<void> load() async {
    try {
      final records = await _repository.history();
      final shareable = <int>{
        for (final r in records)
          if (await _repository.canShare(r)) r.id!,
      };
      emit(
        ExportHistoryState(
          records: records,
          shareable: shareable,
          loading: false,
        ),
      );
    } catch (e, st) {
      log.e('Loading export history failed', error: e, stackTrace: st);
      emit(const ExportHistoryState(loading: false));
    }
  }

  Future<void> delete(ExportRecord record) async {
    emit(
      ExportHistoryState(
        records: state.records.where((r) => r.id != record.id).toList(),
        shareable: state.shareable,
        loading: false,
      ),
    );
    await _repository.deleteRecord(record);
  }
}
