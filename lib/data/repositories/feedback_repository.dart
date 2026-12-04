import 'dart:async';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../../core/database/feedback_dao.dart';
import '../../core/error/failures.dart';
import '../../core/logging/log.dart';
import '../../core/services/device_info_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/fuzzy_search.dart';
import '../models/entry_filter.dart';
import '../models/feedback_models.dart';

/// The user's answers from the three form steps.
class FeedbackSubmission {
  const FeedbackSubmission({
    required this.userName,
    required this.userEmail,
    required this.userPhone,
    required this.tags,
    required this.title,
    required this.description,
    required this.media,
  });

  final String userName;
  final String userEmail;
  final String userPhone;
  final List<String> tags;
  final String title;
  final String description;
  final List<PickedMedia> media;
}

class FeedbackRepository {
  FeedbackRepository(this._dao, this._storage, this._deviceInfo);

  final FeedbackDao _dao;
  final StorageService _storage;
  final DeviceInfoService _deviceInfo;
  final _changes = StreamController<void>.broadcast();

  /// Fires after entries are added or deleted, so open lists can refresh.
  Stream<void> get changes => _changes.stream;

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
        tags: s.tags,
        title: s.title,
        description: s.description,
        device: await _deviceInfo.current(),
        createdAt: createdAt,
        media: media,
      );
      final id = await _dao.insertEntry(entry);
      log.i('Saved feedback entry $id with ${media.length} media file(s)');
      _changes.add(null);
      return entry.withId(id);
    } on StorageException catch (e) {
      throw StorageFailure(e.message);
    } catch (e, st) {
      log.e('Saving feedback failed', error: e, stackTrace: st);
      throw const StorageFailure('Could not save this feedback. Try again.');
    }
  }

  Future<int> count() => _dao.countEntries();

  /// Every entry matching [filter] (search included), in its sort order.
  /// Used for export.
  Future<List<FeedbackEntry>> matching(EntryFilter filter) async {
    if (!filter.hasQuery) return _dao.entries(filter: filter);
    return _ranked(filter);
  }

  /// One page of entries for the entries screen.
  ///
  /// Without search text this pages straight from SQLite. With search text,
  /// the entries matching the other filters are ranked by [FuzzySearch]
  /// (typos, prefixes, letters in order) and paged in memory. That is quick
  /// for the thousands of entries one phone collects; an FTS5 index would be
  /// the next step for much larger data sets.
  Future<EntriesPage> search(
    EntryFilter filter, {
    int offset = 0,
    int limit = 20,
  }) async {
    if (!filter.hasQuery) {
      final items = await _dao.entries(
        filter: filter,
        limit: limit,
        offset: offset,
      );
      final total = await _dao.countEntries(filter);
      return EntriesPage(items: items, total: total);
    }
    final ranked = await _ranked(filter);
    return EntriesPage(
      items: ranked.skip(offset).take(limit).toList(),
      total: ranked.length,
    );
  }

  Future<List<FeedbackEntry>> _ranked(EntryFilter filter) async {
    // The DAO returns them in the chosen sort order; FuzzySearch.rank is a
    // stable sort, so "best match" re-orders and other sorts are restored.
    final candidates = await _dao.entries(filter: filter);
    final ranked = FuzzySearch.rank(filter.query, candidates, searchFields);
    if (filter.effectiveSort == EntrySort.relevance) return ranked;
    final hits = ranked.toSet();
    return candidates.where(hits.contains).toList();
  }

  /// Totals for the owner's profile: today, the last 7 days and top tags.
  Future<FeedbackStats> stats({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final weekStart = DateTime(today.year, today.month, today.day - 6);
    final perDay = List.filled(7, 0);
    for (final t in await _dao.createdSince(weekStart)) {
      final day = DateTime(t.year, t.month, t.day);
      // Count calendar days, not 24 h blocks, so DST changes don't matter.
      final i = DateTime.utc(day.year, day.month, day.day)
          .difference(
            DateTime.utc(weekStart.year, weekStart.month, weekStart.day),
          )
          .inDays;
      if (i >= 0 && i < 7) perDay[i]++;
    }
    return FeedbackStats(
      total: await _dao.countEntries(),
      lastSevenDays: perDay,
      topTags: await _dao.topTags(),
      today: today,
    );
  }

  /// Deletes every saved entry. Media files in Downloads stay.
  Future<int> deleteAll() async {
    final n = await _dao.deleteAll();
    _changes.add(null);
    return n;
  }

  /// What a search looks at, and how much each field counts.
  static List<SearchField> searchFields(FeedbackEntry e) => [
    SearchField(e.title, weight: 3),
    SearchField(e.userName, weight: 2.5),
    SearchField(e.tagLabel, weight: 2),
    SearchField(e.userEmail, weight: 1.5),
    SearchField(e.userPhone, weight: 1.5),
    SearchField(e.description),
    SearchField('${e.device.model} ${e.device.osVersion}', weight: 0.5),
  ];
}

class FeedbackStats {
  const FeedbackStats({
    required this.total,
    required this.lastSevenDays,
    required this.topTags,
    required this.today,
  });

  final int total;

  /// Entries per day, oldest first; the last one is today.
  final List<int> lastSevenDays;
  final List<(String, int)> topTags;
  final DateTime today;

  int get todayCount => lastSevenDays.last;
  int get weekCount => lastSevenDays.fold(0, (a, b) => a + b);
}

class EntriesPage {
  const EntriesPage({required this.items, required this.total});

  final List<FeedbackEntry> items;

  /// Matches across all pages.
  final int total;
}
