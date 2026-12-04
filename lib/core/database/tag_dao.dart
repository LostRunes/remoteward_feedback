import 'package:sqflite/sqflite.dart';

import '../../data/models/tag.dart';
import 'app_database.dart';

/// The owner's tag list. Entries keep tag names in `entry_tag`, so deleting
/// a tag here leaves old entries as they were.
class TagDao {
  TagDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  /// Tags in the owner's order, with how many entries use each.
  Future<List<Tag>> tags() async {
    final rows = await _db.rawQuery('''
      SELECT t.id, t.name, t.color, t.sort_order,
             (SELECT COUNT(*) FROM entry_tag e WHERE e.tag = t.name) AS usage
      FROM tag t
      ORDER BY t.sort_order, t.id''');
    return [
      for (final r in rows)
        Tag(
          id: r['id']! as int,
          name: r['name']! as String,
          colorIndex: r['color']! as int,
          sortOrder: r['sort_order']! as int,
          usage: r['usage']! as int,
        ),
    ];
  }

  /// Adds a tag at the end. Throws [DatabaseException] if the name exists
  /// (case-insensitive).
  Future<int> insert(String name, int colorIndex) async {
    final rows = await _db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM tag',
    );
    return _db.insert('tag', {
      'name': name,
      'color': colorIndex,
      'sort_order': rows.first['next']! as int,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  /// Renames a tag and the entries that carry it.
  Future<void> rename(int id, String from, String to) =>
      _db.transaction((txn) async {
        await txn.update('tag', {'name': to}, where: 'id = ?', whereArgs: [id]);
        // An entry that already has [to] keeps its row; drop the old one.
        await txn.rawUpdate(
          'UPDATE OR IGNORE entry_tag SET tag = ? WHERE tag = ?',
          [to, from],
        );
        await txn.delete('entry_tag', where: 'tag = ?', whereArgs: [from]);
      });

  Future<void> recolor(int id, int colorIndex) => _db.update(
    'tag',
    {'color': colorIndex},
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Saves the order of [ids] (first id first).
  Future<void> reorder(List<int> ids) => _db.transaction((txn) async {
    for (final (i, id) in ids.indexed) {
      await txn.update(
        'tag',
        {'sort_order': i},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  });

  Future<void> delete(int id) =>
      _db.delete('tag', where: 'id = ?', whereArgs: [id]);
}
