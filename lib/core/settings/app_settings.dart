import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferences the owner can change in Settings.
class AppSettings extends Equatable {
  const AppSettings({
    this.dailyGoal = 10,
    this.thankYouSeconds = 4,
    this.haptics = true,
    this.lockOnFeedbackTab = true,
  });

  static const goalRange = (min: 1, max: 100);
  static const thankYouOptions = [3, 4, 6, 10];

  /// Entries the owner aims to collect per day (profile progress bar).
  final int dailyGoal;

  /// How long the thank-you screen stays before the next entry.
  final int thankYouSeconds;
  final bool haptics;

  /// Lock Entries and Settings again when going back to the Feedback tab,
  /// before handing the phone to the next person.
  final bool lockOnFeedbackTab;

  AppSettings copyWith({
    int? dailyGoal,
    int? thankYouSeconds,
    bool? haptics,
    bool? lockOnFeedbackTab,
  }) => AppSettings(
    dailyGoal: dailyGoal ?? this.dailyGoal,
    thankYouSeconds: thankYouSeconds ?? this.thankYouSeconds,
    haptics: haptics ?? this.haptics,
    lockOnFeedbackTab: lockOnFeedbackTab ?? this.lockOnFeedbackTab,
  );

  @override
  List<Object?> get props => [
    dailyGoal,
    thankYouSeconds,
    haptics,
    lockOnFeedbackTab,
  ];
}

/// Reads and writes [AppSettings] in shared_preferences.
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _goal = 'daily_goal';
  static const _thanks = 'thank_you_seconds';
  static const _haptics = 'haptics';
  static const _lock = 'lock_on_feedback_tab';

  AppSettings load() {
    const d = AppSettings();
    int clamp(int? v, ({int min, int max}) r, int fallback) =>
        (v ?? fallback).clamp(r.min, r.max);
    final thanks = _prefs.getInt(_thanks);
    return AppSettings(
      dailyGoal: clamp(
        _prefs.getInt(_goal),
        AppSettings.goalRange,
        d.dailyGoal,
      ),
      thankYouSeconds: AppSettings.thankYouOptions.contains(thanks)
          ? thanks!
          : d.thankYouSeconds,
      haptics: _prefs.getBool(_haptics) ?? d.haptics,
      lockOnFeedbackTab: _prefs.getBool(_lock) ?? d.lockOnFeedbackTab,
    );
  }

  Future<void> save(AppSettings s) async {
    await _prefs.setInt(_goal, s.dailyGoal);
    await _prefs.setInt(_thanks, s.thankYouSeconds);
    await _prefs.setBool(_haptics, s.haptics);
    await _prefs.setBool(_lock, s.lockOnFeedbackTab);
  }
}
