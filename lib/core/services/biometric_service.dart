import 'package:local_auth/local_auth.dart';

import '../error/failures.dart';
import '../logging/log.dart';

/// Confirms the owner with fingerprint, face or the device PIN/password.
class BiometricService {
  BiometricService(this._auth);

  final LocalAuthentication _auth;

  /// Returns normally when the owner is confirmed; throws [BiometricFailure]
  /// otherwise.
  Future<void> confirmOwner(String reason) async {
    if (!await _auth.isDeviceSupported()) {
      throw const BiometricFailure(
        'This phone has no fingerprint, face or screen lock to confirm you.',
      );
    }
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
      if (!ok) throw const BiometricFailure('Verification failed.');
    } on LocalAuthException catch (e) {
      log.w('Biometric check failed: ${e.code}');
      throw BiometricFailure(switch (e.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled => 'Verification cancelled.',
        LocalAuthExceptionCode.noCredentialsSet =>
          'Set a screen lock (PIN, pattern or password) first.',
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout =>
          'Too many attempts. Try again later or use your PIN.',
        _ => 'Could not verify you (${e.code.name}).',
      });
    }
  }
}
