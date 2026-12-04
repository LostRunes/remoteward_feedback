import '../models/device_owner.dart';

/// Persists which Google account owns this device.
abstract interface class OwnerStore {
  Future<DeviceOwner?> getOwner();

  /// Saves the Google profile. Leaves the nickname as it was.
  Future<void> saveOwner(DeviceOwner owner);

  /// Null clears it, so the Google name shows again.
  Future<void> setNickname(String uid, String? nickname);
  Future<void> clear();
}

/// Store for tests. The binding is lost when the app restarts.
class InMemoryOwnerStore implements OwnerStore {
  DeviceOwner? _owner;

  @override
  Future<DeviceOwner?> getOwner() async => _owner;

  @override
  Future<void> saveOwner(DeviceOwner owner) async =>
      _owner = owner.withNickname(_owner?.nickname);

  @override
  Future<void> setNickname(String uid, String? nickname) async {
    if (_owner?.uid == uid) _owner = _owner!.withNickname(nickname);
  }

  @override
  Future<void> clear() async => _owner = null;
}
