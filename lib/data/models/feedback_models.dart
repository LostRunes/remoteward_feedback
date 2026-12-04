import 'package:equatable/equatable.dart';

enum MediaType { image, video }

/// A file the user picked, still in the picker's temporary cache.
class PickedMedia extends Equatable {
  const PickedMedia({
    required this.path,
    required this.fileName,
    required this.type,
    required this.sizeBytes,
  });

  final String path;
  final String fileName;
  final MediaType type;
  final int sizeBytes;

  @override
  List<Object?> get props => [path, fileName, type, sizeBytes];
}

/// A media file copied into shared storage and linked to an entry.
class MediaAttachment extends Equatable {
  const MediaAttachment({
    this.id,
    required this.type,
    required this.uri,
    required this.displayPath,
    required this.fileName,
    required this.sizeBytes,
  });

  final int? id;
  final MediaType type;

  /// content:// URI from MediaStore (or a file path on iOS).
  final String uri;

  /// Human-readable location, e.g. `Download/RemoteWardFeedback/media/x.jpg`.
  final String displayPath;
  final String fileName;
  final int sizeBytes;

  @override
  List<Object?> get props => [id, type, uri, displayPath, fileName, sizeBytes];
}

/// The phone the feedback was collected on.
class DeviceDetails extends Equatable {
  const DeviceDetails({
    required this.model,
    required this.osVersion,
    required this.appVersion,
  });

  final String model;
  final String osVersion;
  final String appVersion;

  @override
  List<Object?> get props => [model, osVersion, appVersion];
}

/// One saved feedback entry.
class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    this.id,
    required this.ownerUid,
    required this.userName,
    required this.userEmail,
    required this.userPhone,
    required this.tags,
    required this.title,
    required this.description,
    required this.device,
    required this.createdAt,
    this.media = const [],
  });

  final int? id;
  final String ownerUid;
  final String userName;
  final String userEmail;
  final String userPhone;

  /// Tag names, in the order they were picked. Tags deleted later in
  /// Settings stay on the entries that used them.
  final List<String> tags;
  final String title;
  final String description;
  final DeviceDetails device;
  final DateTime createdAt;
  final List<MediaAttachment> media;

  /// `Crash, UI glitch`
  String get tagLabel => tags.join(', ');

  FeedbackEntry withId(int id) => FeedbackEntry(
    id: id,
    ownerUid: ownerUid,
    userName: userName,
    userEmail: userEmail,
    userPhone: userPhone,
    tags: tags,
    title: title,
    description: description,
    device: device,
    createdAt: createdAt,
    media: media,
  );

  @override
  List<Object?> get props => [
    id,
    ownerUid,
    userName,
    userEmail,
    userPhone,
    tags,
    title,
    description,
    device,
    createdAt,
    media,
  ];
}
