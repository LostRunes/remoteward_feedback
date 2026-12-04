import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/logging/log.dart';
import '../../../core/services/media_picker_service.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/feedback_models.dart';
import '../../../data/repositories/feedback_repository.dart';

part 'feedback_flow_event.dart';
part 'feedback_flow_state.dart';

/// One draft entry across the User Details, Bug Description and Media steps.
class FeedbackFlowBloc extends Bloc<FeedbackFlowEvent, FeedbackFlowState> {
  FeedbackFlowBloc(this._repository, this._picker)
    : super(const FeedbackFlowState()) {
    on<UserDetailsSubmitted>(_onUserDetails);
    on<BugDescriptionSubmitted>(_onBugDescription);
    on<StepBackRequested>(_onBack);
    on<MediaPickRequested>(_onPick);
    on<MediaRemoved>(_onRemove);
    on<FeedbackSubmitted>(_onSubmit);
    on<FlowReset>((_, emit) => emit(const FeedbackFlowState()));
  }

  static const maxFiles = 5;
  static const maxFileBytes = 50 * 1024 * 1024;

  final FeedbackRepository _repository;
  final MediaPickerService _picker;

  void _onUserDetails(UserDetailsSubmitted e, Emitter<FeedbackFlowState> emit) {
    emit(
      state.copyWith(
        name: e.name.trim(),
        email: e.email.trim(),
        phone: Validators.normalisePhone(e.phone),
        step: FlowStep.bugDescription,
        forward: true,
      ),
    );
  }

  void _onBugDescription(
    BugDescriptionSubmitted e,
    Emitter<FeedbackFlowState> emit,
  ) {
    emit(
      state.copyWith(
        category: e.category,
        title: e.title.trim(),
        description: e.description.trim(),
        step: FlowStep.media,
        forward: true,
      ),
    );
  }

  void _onBack(StepBackRequested e, Emitter<FeedbackFlowState> emit) {
    final previous = switch (state.step) {
      FlowStep.bugDescription => FlowStep.userDetails,
      FlowStep.media => FlowStep.bugDescription,
      _ => null,
    };
    if (previous != null && state.status != SubmitStatus.saving) {
      emit(state.copyWith(step: previous, forward: false));
    }
  }

  Future<void> _onPick(
    MediaPickRequested e,
    Emitter<FeedbackFlowState> emit,
  ) async {
    final room = maxFiles - state.media.length;
    if (room <= 0) {
      emit(state.withMessage('You can attach up to $maxFiles files.'));
      return;
    }
    try {
      final picked = await _picker.pick(e.source, limit: room);
      final tooBig = picked.where((m) => m.sizeBytes > maxFileBytes).length;
      final accepted = picked
          .where((m) => m.sizeBytes <= maxFileBytes)
          .where((m) => !state.media.any((x) => x.path == m.path))
          .take(room)
          .toList();
      final dropped = picked.length - tooBig - accepted.length;
      var next = state.copyWith(media: [...state.media, ...accepted]);
      if (tooBig > 0) {
        next = next.withMessage(
          '$tooBig file${tooBig == 1 ? ' is' : 's are'} over 50 MB and '
          'w${tooBig == 1 ? 'as' : 'ere'} skipped.',
        );
      } else if (dropped > 0) {
        next = next.withMessage('Only $maxFiles files can be attached.');
      }
      emit(next);
    } catch (err, st) {
      log.e('Picking media failed', error: err, stackTrace: st);
      emit(state.withMessage('Could not open the camera or gallery.'));
    }
  }

  void _onRemove(MediaRemoved e, Emitter<FeedbackFlowState> emit) {
    emit(
      state.copyWith(
        media: state.media.where((m) => m.path != e.media.path).toList(),
      ),
    );
  }

  Future<void> _onSubmit(
    FeedbackSubmitted e,
    Emitter<FeedbackFlowState> emit,
  ) async {
    if (state.status == SubmitStatus.saving) return;
    emit(state.copyWith(status: SubmitStatus.saving));
    try {
      await _repository.submit(
        FeedbackSubmission(
          userName: state.name,
          userEmail: state.email,
          userPhone: state.phone,
          category: state.category,
          title: state.title,
          description: state.description,
          media: state.media,
        ),
        ownerUid: e.ownerUid,
      );
      emit(
        state.copyWith(
          status: SubmitStatus.idle,
          step: FlowStep.thankYou,
          forward: true,
        ),
      );
    } on Failure catch (f) {
      emit(state.copyWith(status: SubmitStatus.idle).withMessage(f.message));
    }
  }
}
