import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../data/models/feedback_models.dart';

enum MediaSource { cameraPhoto, cameraVideo, gallery }

/// Wraps image_picker. The Android photo picker needs no permission.
class MediaPickerService {
  MediaPickerService(this._picker);

  final ImagePicker _picker;

  static const _videoExtensions = {
    '.mp4', '.mov', '.m4v', '.3gp', '.webm', '.mkv', '.avi', //
  };

  /// Returns the picked files, or an empty list if the user cancelled.
  Future<List<PickedMedia>> pick(MediaSource source, {int limit = 5}) async {
    final files = switch (source) {
      MediaSource.cameraPhoto => [
        ?await _picker.pickImage(source: ImageSource.camera, imageQuality: 85),
      ],
      MediaSource.cameraVideo => [
        ?await _picker.pickVideo(
          source: ImageSource.camera,
          maxDuration: const Duration(minutes: 1),
        ),
      ],
      MediaSource.gallery =>
        limit <= 1
            ? [?await _picker.pickMedia(imageQuality: 85)]
            : await _picker.pickMultipleMedia(imageQuality: 85, limit: limit),
    };
    return [
      for (final f in files)
        PickedMedia(
          path: f.path,
          fileName: p.basename(f.path),
          type: _videoExtensions.contains(p.extension(f.path).toLowerCase())
              ? MediaType.video
              : MediaType.image,
          sizeBytes: await File(f.path).length(),
        ),
    ];
  }
}
