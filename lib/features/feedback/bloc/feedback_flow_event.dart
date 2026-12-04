part of 'feedback_flow_bloc.dart';

sealed class FeedbackFlowEvent extends Equatable {
  const FeedbackFlowEvent();

  @override
  List<Object?> get props => [];
}

final class UserDetailsSubmitted extends FeedbackFlowEvent {
  const UserDetailsSubmitted({
    required this.name,
    required this.email,
    required this.phone,
  });

  final String name;
  final String email;
  final String phone;

  @override
  List<Object?> get props => [name, email, phone];
}

final class BugDescriptionSubmitted extends FeedbackFlowEvent {
  const BugDescriptionSubmitted({
    required this.category,
    required this.title,
    required this.description,
  });

  final String category;
  final String title;
  final String description;

  @override
  List<Object?> get props => [category, title, description];
}

final class StepBackRequested extends FeedbackFlowEvent {
  const StepBackRequested();
}

final class MediaPickRequested extends FeedbackFlowEvent {
  const MediaPickRequested(this.source);

  final MediaSource source;

  @override
  List<Object?> get props => [source];
}

final class MediaRemoved extends FeedbackFlowEvent {
  const MediaRemoved(this.media);

  final PickedMedia media;

  @override
  List<Object?> get props => [media];
}

final class FeedbackSubmitted extends FeedbackFlowEvent {
  const FeedbackSubmitted(this.ownerUid);

  final String ownerUid;

  @override
  List<Object?> get props => [ownerUid];
}

/// After the thank-you screen: start a fresh entry.
final class FlowReset extends FeedbackFlowEvent {
  const FlowReset();
}
