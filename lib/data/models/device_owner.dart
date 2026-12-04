import 'package:equatable/equatable.dart';

/// The Google account that owns this device's copy of the app.
class DeviceOwner extends Equatable {
  const DeviceOwner({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.nickname,
  });

  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;

  /// Name the owner chose in the app; Google's [displayName] stays as is.
  final String? nickname;

  /// What the app shows and exports: the nickname, else the Google name.
  String? get name {
    if (nickname?.trim().isNotEmpty ?? false) return nickname!.trim();
    if (displayName?.trim().isNotEmpty ?? false) return displayName!.trim();
    return null;
  }

  DeviceOwner withNickname(String? nickname) => DeviceOwner(
    uid: uid,
    email: email,
    displayName: displayName,
    photoUrl: photoUrl,
    nickname: nickname,
  );

  /// True when the Google profile (not the nickname) differs.
  bool sameProfile(DeviceOwner o) =>
      uid == o.uid &&
      email == o.email &&
      displayName == o.displayName &&
      photoUrl == o.photoUrl;

  /// `jane.doe@gmail.com` -> `j***@gmail.com`, safe to show to other users.
  String get maskedEmail {
    final at = email.indexOf('@');
    if (at < 0) return '***';
    if (at == 0) return '***${email.substring(at)}';
    return '${email[0]}***${email.substring(at)}';
  }

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl, nickname];
}
