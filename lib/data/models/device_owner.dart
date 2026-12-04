import 'package:equatable/equatable.dart';

/// The Google account that owns this device's copy of the app.
class DeviceOwner extends Equatable {
  const DeviceOwner({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;

  /// `jane.doe@gmail.com` -> `j***@gmail.com`, safe to show to other users.
  String get maskedEmail {
    final at = email.indexOf('@');
    if (at < 0) return '***';
    if (at == 0) return '***${email.substring(at)}';
    return '${email[0]}***${email.substring(at)}';
  }

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl];
}
