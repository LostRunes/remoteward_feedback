import '../models/device_owner.dart';

/// Persists which Google account owns this device.
abstract interface class OwnerStore {
  Future<DeviceOwner?> getOwner();
  Future<void> saveOwner(DeviceOwner owner);
  Future<void> clear();
}

/// Temporary store until the drift `owner` table exists. The binding is lost
/// when the app restarts.
class InMemoryOwnerStore implements OwnerStore {
  DeviceOwner? _owner;

  @override
  Future<DeviceOwner?> getOwner() async => _owner;

  @override
  Future<void> saveOwner(DeviceOwner owner) async => _owner = owner;

  @override
  Future<void> clear() async => _owner = null;
}
