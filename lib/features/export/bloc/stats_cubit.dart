import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/logging/log.dart';
import '../../../data/repositories/feedback_repository.dart';

/// Counts for the owner's profile sheet. Null until loaded. Counts only, no
/// personal details, so the sheet can show them without unlocking.
class StatsCubit extends Cubit<FeedbackStats?> {
  StatsCubit(this._repository) : super(null);

  final FeedbackRepository _repository;

  Future<void> load() async {
    try {
      emit(await _repository.stats());
    } catch (e, st) {
      log.e('Loading stats failed', error: e, stackTrace: st);
    }
  }
}
