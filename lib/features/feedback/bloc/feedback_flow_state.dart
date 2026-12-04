part of 'feedback_flow_bloc.dart';

enum FlowStep { userDetails, bugDescription, media, thankYou }

enum SubmitStatus { idle, saving }

const feedbackCategories = [
  'Crash',
  'UI glitch',
  'Slow / laggy',
  'Wrong data',
  'Feature request',
  'Other',
];

class FeedbackFlowState extends Equatable {
  const FeedbackFlowState({
    this.step = FlowStep.userDetails,
    this.forward = true,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.category = '',
    this.title = '',
    this.description = '',
    this.media = const [],
    this.status = SubmitStatus.idle,
    this.message,
    this.messageId = 0,
  });

  final FlowStep step;

  /// Direction of the last step change, for the page transition.
  final bool forward;
  final String name;
  final String email;
  final String phone;
  final String category;
  final String title;
  final String description;
  final List<PickedMedia> media;
  final SubmitStatus status;

  /// A one-off message for a snackbar; [messageId] changes each time so the
  /// same text can be shown twice.
  final String? message;
  final int messageId;

  FeedbackFlowState copyWith({
    FlowStep? step,
    bool? forward,
    String? name,
    String? email,
    String? phone,
    String? category,
    String? title,
    String? description,
    List<PickedMedia>? media,
    SubmitStatus? status,
  }) => FeedbackFlowState(
    step: step ?? this.step,
    forward: forward ?? this.forward,
    name: name ?? this.name,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    category: category ?? this.category,
    title: title ?? this.title,
    description: description ?? this.description,
    media: media ?? this.media,
    status: status ?? this.status,
    message: message,
    messageId: messageId,
  );

  FeedbackFlowState withMessage(String text) => FeedbackFlowState(
    step: step,
    forward: forward,
    name: name,
    email: email,
    phone: phone,
    category: category,
    title: title,
    description: description,
    media: media,
    status: status,
    message: text,
    messageId: messageId + 1,
  );

  @override
  List<Object?> get props => [
    step,
    forward,
    name,
    email,
    phone,
    category,
    title,
    description,
    media,
    status,
    message,
    messageId,
  ];
}
