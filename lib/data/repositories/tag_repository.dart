import 'package:sqflite/sqflite.dart';

import '../../core/database/tag_dao.dart';
import '../../core/error/failures.dart';
import '../models/tag.dart';

class TagRepository {
  TagRepository(this._dao);

  final TagDao _dao;

  static const maxLength = 24;

  Future<List<Tag>> tags() => _dao.tags();

  /// Adds a tag with the next unused colour. Returns its cleaned-up name.
  Future<String> add(String name, {List<Tag> existing = const []}) async {
    final clean = _validate(name);
    final used = existing.map((t) => t.colorIndex).toSet();
    final color = List.generate(tagColors.length, (i) => i).firstWhere(
      (i) => !used.contains(i),
      orElse: () => existing.length % tagColors.length,
    );
    await _guard(() => _dao.insert(clean, color));
    return clean;
  }

  Future<void> rename(Tag tag, String name) async {
    final clean = _validate(name);
    if (clean == tag.name) return;
    await _guard(() => _dao.rename(tag.id, tag.name, clean));
  }

  Future<void> recolor(Tag tag, int colorIndex) =>
      _dao.recolor(tag.id, colorIndex);

  Future<void> reorder(List<Tag> ordered) =>
      _dao.reorder([for (final t in ordered) t.id]);

  Future<void> delete(Tag tag) => _dao.delete(tag.id);

  static String _validate(String name) {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) throw const TagFailure('Give the tag a name.');
    if (clean.length > maxLength) {
      throw const TagFailure('Keep tag names under $maxLength characters.');
    }
    if (clean.contains(',')) {
      throw const TagFailure('Tag names can’t contain commas.');
    }
    return clean;
  }

  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const TagFailure('A tag with that name already exists.');
      }
      rethrow;
    }
  }
}
