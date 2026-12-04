import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../../core/database/feedback_dao.dart';
import '../../core/error/failures.dart';
import '../../core/logging/log.dart';
import '../../core/services/device_info_service.dart';
import '../../core/services/storage_service.dart';
import '../models/feedback_models.dart';

/// The user's answers from the three form steps.
class FeedbackSubmission {
  const FeedbackSubmission({
    required this.userName,
    required this.userEmail,
    required this.userPhone,
    required this.category,
    required this.title,
    required this.description,
    required this.media,
  });

  final String userName;
  final String userEmail;
  final String userPhone;
  final String category;
  final String title;
  final String description;
  final List<PickedMedia> media;
}

class FeedbackRepository {
  FeedbackRepository(this._dao, this._storage, this._deviceInfo);

  final FeedbackDao _dao;
  final StorageService _storage;
  final DeviceInfoService _deviceInfo;

  /// Copies media out of the picker's temp cache into
  /// Downloads/RemoteWardFeedback/media, then saves the entry and its media
  /// rows in one transaction.
  Future<FeedbackEntry> submit(
    FeedbackSubmission s, {
    required String ownerUid,
    DateTime? now,
  }) async {
    final createdAt = now ?? DateTime.now();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(createdAt);
    try {
      final media = <MediaAttachment>[];
      for (final (i, m) in s.media.indexed) {
        final name = 'fb_${stamp}_${i + 1}${p.extension(m.fileName)}';
        final saved = await _storage.saveCopy(
          sourcePath: m.path,
          fileName: name,
          relativeFolder: StorageService.mediaFolder,
        );
        media.add(
          MediaAttachment(
            type: m.type,
            uri: saved.uri,
            displayPath: saved.displayPath,
            fileName: name,
            sizeBytes: m.sizeBytes,
          ),
        );
      }
      final entry = FeedbackEntry(
        ownerUid: ownerUid,
        userName: s.userName,
        userEmail: s.userEmail,
        userPhone: s.userPhone,
        category: s.category,
        title: s.title,
        description: s.description,
        device: await _deviceInfo.current(),
        createdAt: createdAt,
        media: media,
      );
      final id = await _dao.insertEntry(entry);
      log.i('Saved feedback entry $id with ${media.length} media file(s)');
      return entry.withId(id);
    } on StorageException catch (e) {
      throw StorageFailure(e.message);
    } catch (e, st) {
      log.e('Saving feedback failed', error: e, stackTrace: st);
      throw const StorageFailure('Could not save this feedback. Try again.');
    }
  }

  Future<int> count() => _dao.countEntries();

  Future<List<FeedbackEntry>> recent({int limit = 5}) =>
      _dao.entries(limit: limit);

  Future<List<FeedbackEntry>> all() => _dao.entries();
}
