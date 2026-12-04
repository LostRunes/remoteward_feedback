import 'package:sqflite/sqflite.dart';

import '../../data/models/device_owner.dart';
import '../../data/repositories/owner_store.dart';
import 'app_database.dart';

/// Stores the device owner in the `owner` table (one row at most).
class OwnerDao implements OwnerStore {
  OwnerDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  @override
  Future<DeviceOwner?> getOwner() async {
    final rows = await _db.query('owner', orderBy: 'id', limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return DeviceOwner(
      uid: r['firebase_uid']! as String,
      email: r['email']! as String,
      displayName: r['display_name'] as String?,
      photoUrl: r['photo_url'] as String?,
      nickname: r['nickname'] as String?,
    );
  }

  @override
  Future<void> saveOwner(DeviceOwner owner) async {
    final values = {
      'email': owner.email,
      'display_name': owner.displayName,
      'photo_url': owner.photoUrl,
    };
    final updated = await _db.update(
      'owner',
      values,
      where: 'firebase_uid = ?',
      whereArgs: [owner.uid],
    );
    if (updated == 0) {
      await _db.insert('owner', {
        ...values,
        'firebase_uid': owner.uid,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  @override
  Future<void> setNickname(String uid, String? nickname) => _db.update(
    'owner',
    {'nickname': nickname},
    where: 'firebase_uid = ?',
    whereArgs: [uid],
  );

  /// Removes the owner. Fails while entries still reference it.
  @override
  Future<void> clear() => _db.delete('owner');
}
