import 'package:flutter/material.dart';

import '../../data/models/device_owner.dart';
import '../theme/app_palette.dart';

/// The owner's Google photo, or their initials. Shared Hero between the app
/// bar and the owner sheet.
class OwnerAvatar extends StatelessWidget {
  const OwnerAvatar({super.key, required this.owner, this.radius = 20});

  final DeviceOwner owner;
  final double radius;

  static const heroTag = 'owner-avatar';

  String get _initials {
    final source = (owner.displayName?.trim().isNotEmpty ?? false)
        ? owner.displayName!.trim()
        : owner.email;
    final parts = source.split(RegExp(r'[\s@.]+')).where((s) => s.isNotEmpty);
    return parts.take(2).map((s) => s[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = p.highlights.first;
    return Hero(
      tag: heroTag,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color,
        foregroundImage: owner.photoUrl == null
            ? null
            : NetworkImage(owner.photoUrl!),
        child: Text(
          _initials,
          style: TextStyle(
            color: AppPalette.onColor(color),
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.7,
          ),
        ),
      ),
    );
  }
}
