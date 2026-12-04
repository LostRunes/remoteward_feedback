import '../../core/error/failures.dart';
import '../../core/services/auth_service.dart';
import '../models/device_owner.dart';
import 'owner_store.dart';

/// Sign-in plus the device-owner rule: the first Google account to sign in
/// owns the device, and any other account is signed out and rejected.
class AuthRepository {
  AuthRepository(this._authService, this._ownerStore);

  final AuthService _authService;
  final OwnerStore _ownerStore;

  /// The signed-in owner from a previous session, or null.
  Future<DeviceOwner?> restoreSession() async {
    final user = _authService.currentUser;
    return user == null ? null : _bindOwner(user);
  }

  Future<DeviceOwner> signIn() async =>
      _bindOwner(await _authService.signInWithGoogle());

  Future<void> signOut() => _authService.signOut();

  Future<DeviceOwner> _bindOwner(DeviceOwner user) async {
    final owner = await _ownerStore.getOwner();
    if (owner == null) {
      await _ownerStore.saveOwner(user);
      return user;
    }
    if (owner.uid != user.uid) {
      await _authService.signOut();
      throw NotDeviceOwner(owner.maskedEmail);
    }
    if (owner != user) await _ownerStore.saveOwner(user); // profile changed
    return user;
  }
}
