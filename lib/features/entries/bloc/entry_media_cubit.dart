import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/storage_service.dart';
import '../../../data/models/feedback_models.dart';

/// Finds a readable file path for each saved attachment. State maps the
/// attachment's index to its path, or null when the file is gone.
class EntryMediaCubit extends Cubit<Map<int, String?>> {
  EntryMediaCubit(this._storage) : super(const {});

  final StorageService _storage;

  Future<void> resolve(List<MediaAttachment> media) async {
    for (final (i, m) in media.indexed) {
      final path = await _storage.readablePath(
        uri: m.uri,
        displayPath: m.displayPath,
      );
      if (isClosed) return;
      emit({...state, i: path});
    }
  }
}
