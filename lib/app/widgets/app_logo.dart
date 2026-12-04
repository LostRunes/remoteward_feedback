import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// The app logo (assets/branding/logo.jpg) as a rounded tile.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 48, this.shadow = false});

  static const asset = 'assets/branding/logo.jpg';

  final double size;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final radius = BorderRadius.circular(size * 0.28);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: p.outlineWidth)
            : null,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          // Decode at the size shown, not the full 980 px.
          cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          semanticLabel: 'RemoteWard Feedback logo',
        ),
      ),
    );
  }
}
