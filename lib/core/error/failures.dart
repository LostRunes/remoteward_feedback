/// Expected, user-facing errors. Anything else is a bug and is logged.
sealed class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The user closed the Google account picker.
class SignInCancelled extends Failure {
  const SignInCancelled() : super('Sign-in was cancelled.');
}

/// Google or Firebase rejected the sign-in.
class SignInFailure extends Failure {
  const SignInFailure(super.message);
}

/// Fingerprint / PIN confirmation did not succeed.
class BiometricFailure extends Failure {
  const BiometricFailure(super.message);
}

/// Saving or exporting data failed.
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// A different Google account than the device owner tried to sign in.
class NotDeviceOwner extends Failure {
  NotDeviceOwner(String maskedOwnerEmail)
    : super(
        'This device is registered to $maskedOwnerEmail. '
        'Sign in with that account.',
      );
}

/// A tag name is empty, too long or already used.
class TagFailure extends Failure {
  const TagFailure(super.message);
}
