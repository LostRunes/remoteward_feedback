import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_palette.dart';

/// Builds Material [ThemeData] from an [AppPalette].
ThemeData buildAppTheme(AppPalette p) {
  final base = ThemeData(brightness: p.brightness, useMaterial3: true);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: p.accent,
        brightness: p.brightness,
      ).copyWith(
        primary: p.accent,
        onPrimary: p.onAccent,
        secondary: p.highlights.first,
        onSecondary: AppPalette.onColor(p.highlights.first),
        surface: p.canvas,
        onSurface: p.text,
        onSurfaceVariant: p.muted,
        surfaceContainer: p.card,
        surfaceContainerHighest: p.cardAlt,
        outline: p.outline,
      );
  final text = GoogleFonts.getTextTheme(
    p.fontFamily,
    base.textTheme,
  ).apply(bodyColor: p.text, displayColor: p.text);
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(p.radius),
    side: p.border,
  );

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: p.canvas,
    textTheme: text,
    extensions: [p],
    appBarTheme: AppBarTheme(
      backgroundColor: p.canvas,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: p.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: shape,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        minimumSize: const Size.fromHeight(58),
        shape: const StadiumBorder(),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        minimumSize: const Size.fromHeight(58),
        shape: const StadiumBorder(),
        side: BorderSide(color: p.text, width: 1.5),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.cardAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.radius / 2),
        borderSide: p.border,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.radius / 2),
        borderSide: p.border,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.radius / 2),
        borderSide: BorderSide(color: p.accent, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.accent,
      contentTextStyle: text.bodyMedium?.copyWith(color: p.onAccent),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.canvas,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(p.radius)),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
