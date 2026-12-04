import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../theme/app_palette.dart';

/// The success tick (assets/lottie/success.json), recoloured to the theme.
class SuccessLottie extends StatelessWidget {
  const SuccessLottie({super.key, this.size = 160});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Lottie.asset(
      'assets/lottie/success.json',
      width: size,
      height: size,
      repeat: false,
      delegates: LottieDelegates(
        values: [
          ValueDelegate.color(const ['circle', '**'], value: p.accent),
          ValueDelegate.strokeColor(const ['ring', '**'], value: p.accent),
          ValueDelegate.strokeColor(const ['check', '**'], value: p.onAccent),
        ],
      ),
    );
  }
}
