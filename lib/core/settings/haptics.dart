import 'package:flutter/services.dart';

/// [HapticFeedback] that respects the Vibration setting.
abstract final class Haptics {
  static bool enabled = true;

  static Future<void> selectionClick() async {
    if (enabled) await HapticFeedback.selectionClick();
  }

  static Future<void> lightImpact() async {
    if (enabled) await HapticFeedback.lightImpact();
  }

  static Future<void> mediumImpact() async {
    if (enabled) await HapticFeedback.mediumImpact();
  }

  static Future<void> heavyImpact() async {
    if (enabled) await HapticFeedback.heavyImpact();
  }
}
