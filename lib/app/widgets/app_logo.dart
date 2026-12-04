import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Rounded-square mark with a speech bubble.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: p.accent,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(
        Icons.chat_bubble_rounded,
        color: p.onAccent,
        size: size * 0.5,
      ),
    );
  }
}
