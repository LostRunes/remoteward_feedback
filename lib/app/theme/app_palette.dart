import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// The selectable looks of the app.
enum AppThemeVariant {
  calmTeal('Calm Teal', 'Dark teal and sand. Quiet, clinical, easy on the eyes.'),
  boldPop('Bold Pop', 'Bright stacked cards and heavy type.'),
  ink('Ink', 'Black and white, outlined like line art.');

  const AppThemeVariant(this.label, this.description);

  final String label;
  final String description;

  AppPalette get palette => switch (this) {
        AppThemeVariant.calmTeal => AppPalette.calmTeal,
        AppThemeVariant.boldPop => AppPalette.boldPop,
        AppThemeVariant.ink => AppPalette.ink,
      };
}

/// Design tokens for one theme. Widgets read it with [AppPalette.of].
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.canvas,
    required this.card,
    required this.cardAlt,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.highlights,
    required this.outline,
    required this.outlineWidth,
    required this.radius,
    required this.fontFamily,
  });

  final Brightness brightness;

  /// Page background.
  final Color canvas;
  final Color card;
  final Color cardAlt;
  final Color text;
  final Color muted;

  /// Main buttons and selected states.
  final Color accent;
  final Color onAccent;

  /// Colours for stacked cards, chips and decorations, in order.
  final List<Color> highlights;
  final Color outline;

  /// Border width on cards and inputs; 0 means no border.
  final double outlineWidth;
  final double radius;

  /// A Google Fonts family name.
  final String fontFamily;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>()!;

  /// Readable text colour on top of [background].
  static Color onColor(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
          ? Colors.white
          : const Color(0xFF111111);

  BorderSide get border => outlineWidth == 0
      ? BorderSide.none
      : BorderSide(color: outline, width: outlineWidth);

  static const calmTeal = AppPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF0F2229),
    card: Color(0xFF4A7A86),
    cardAlt: Color(0xFF1B3540),
    text: Color(0xFFF2EEE8),
    muted: Color(0xFF9FB4B9),
    accent: Color(0xFFE6DED3),
    onAccent: Color(0xFF0F2229),
    highlights: [
      Color(0xFF4A7A86),
      Color(0xFFE6DED3),
      Color(0xFF2C5561),
      Color(0xFF8FB8BF),
    ],
    outline: Color(0xFF2C4A54),
    outlineWidth: 0,
    radius: 28,
    fontFamily: 'Manrope',
  );

  static const boldPop = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFF4F2EE),
    card: Color(0xFFFFFFFF),
    cardAlt: Color(0xFFE9E6E0),
    text: Color(0xFF111111),
    muted: Color(0xFF6B6B6B),
    accent: Color(0xFF111111),
    onAccent: Color(0xFFFFFFFF),
    highlights: [
      Color(0xFFC6F432),
      Color(0xFF3FC1C0),
      Color(0xFFF29CA3),
      Color(0xFFFFC36B),
    ],
    outline: Color(0xFFD9D5CE),
    outlineWidth: 0,
    radius: 32,
    fontFamily: 'Space Grotesk',
  );

  static const ink = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    cardAlt: Color(0xFFEDEDED),
    text: Color(0xFF1A1A1A),
    muted: Color(0xFF6E6E6E),
    accent: Color(0xFF1A1A1A),
    onAccent: Color(0xFFFFFFFF),
    highlights: [
      Color(0xFFFFFFFF),
      Color(0xFFEDEDED),
      Color(0xFFFFFFFF),
      Color(0xFF1A1A1A),
    ],
    outline: Color(0xFF1A1A1A),
    outlineWidth: 2,
    radius: 26,
    fontFamily: 'Poppins',
  );

  @override
  AppPalette copyWith({
    Brightness? brightness,
    Color? canvas,
    Color? card,
    Color? cardAlt,
    Color? text,
    Color? muted,
    Color? accent,
    Color? onAccent,
    List<Color>? highlights,
    Color? outline,
    double? outlineWidth,
    double? radius,
    String? fontFamily,
  }) =>
      AppPalette(
        brightness: brightness ?? this.brightness,
        canvas: canvas ?? this.canvas,
        card: card ?? this.card,
        cardAlt: cardAlt ?? this.cardAlt,
        text: text ?? this.text,
        muted: muted ?? this.muted,
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        highlights: highlights ?? this.highlights,
        outline: outline ?? this.outline,
        outlineWidth: outlineWidth ?? this.outlineWidth,
        radius: radius ?? this.radius,
        fontFamily: fontFamily ?? this.fontFamily,
      );

  /// Lets theme switches animate smoothly.
  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    final n = math.min(highlights.length, other.highlights.length);
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      canvas: c(canvas, other.canvas),
      card: c(card, other.card),
      cardAlt: c(cardAlt, other.cardAlt),
      text: c(text, other.text),
      muted: c(muted, other.muted),
      accent: c(accent, other.accent),
      onAccent: c(onAccent, other.onAccent),
      highlights: [
        for (var i = 0; i < n; i++) c(highlights[i], other.highlights[i]),
      ],
      outline: c(outline, other.outline),
      outlineWidth: lerpDouble(outlineWidth, other.outlineWidth, t)!,
      radius: lerpDouble(radius, other.radius, t)!,
      fontFamily: t < 0.5 ? fontFamily : other.fontFamily,
    );
  }
}
