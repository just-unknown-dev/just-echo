import 'content.dart';

enum AppThemeMode { system, light, dark }

/// User preferences, saved as one JSON value.
class AppSettings {
  const AppSettings({
    this.accent = Accent.us,
    this.themeMode = AppThemeMode.system,
    this.onboardingDone = false,
    this.remindersEnabled = false,
    this.reminderHour = 8,
    this.reminderMinute = 30,
    this.shadowAlong = false,
    this.smartTips = false,
    this.prefsUpdatedAtMs = 0,
  });

  final Accent accent;
  final AppThemeMode themeMode;
  final bool onboardingDone;
  final bool remindersEnabled;
  final int reminderHour;
  final int reminderMinute;

  /// Shadowing drills: play the reference while recording (needs headphones).
  final bool shadowAlong;

  /// Smart tips: after free-speech takes, an on-device language model
  /// writes personal tips (once its model is downloaded). Per device, since
  /// the model is; never synced.
  final bool smartTips;

  /// When the synced preferences (accent, theme, shadow along) last changed.
  /// Reminders and onboarding are per-device and never synced.
  final int prefsUpdatedAtMs;

  /// Whether [other] differs in any preference that syncs across devices.
  bool syncedPrefsDiffer(AppSettings other) =>
      other.accent != accent || other.themeMode != themeMode || other.shadowAlong != shadowAlong;

  AppSettings copyWith({
    Accent? accent,
    AppThemeMode? themeMode,
    bool? onboardingDone,
    bool? remindersEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? shadowAlong,
    bool? smartTips,
    int? prefsUpdatedAtMs,
  }) => AppSettings(
    accent: accent ?? this.accent,
    themeMode: themeMode ?? this.themeMode,
    onboardingDone: onboardingDone ?? this.onboardingDone,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    reminderHour: reminderHour ?? this.reminderHour,
    reminderMinute: reminderMinute ?? this.reminderMinute,
    shadowAlong: shadowAlong ?? this.shadowAlong,
    smartTips: smartTips ?? this.smartTips,
    prefsUpdatedAtMs: prefsUpdatedAtMs ?? this.prefsUpdatedAtMs,
  );

  Map<String, dynamic> toJson() => {
    'accent': accent.name,
    'theme': themeMode.name,
    'onboarded': onboardingDone,
    'reminders': remindersEnabled,
    'rh': reminderHour,
    'rm': reminderMinute,
    'shadowAlong': shadowAlong,
    'smartTips': smartTips,
    'prefsAt': prefsUpdatedAtMs,
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    accent: Accent.fromName(j['accent']),
    themeMode: AppThemeMode.values.firstWhere(
      (t) => t.name == j['theme'],
      orElse: () => AppThemeMode.system,
    ),
    onboardingDone: j['onboarded'] as bool? ?? false,
    remindersEnabled: j['reminders'] as bool? ?? false,
    reminderHour: j['rh'] as int? ?? 8,
    reminderMinute: j['rm'] as int? ?? 30,
    shadowAlong: j['shadowAlong'] as bool? ?? false,
    smartTips: j['smartTips'] as bool? ?? false,
    prefsUpdatedAtMs: (j['prefsAt'] as num?)?.toInt() ?? 0,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.accent == accent &&
      other.themeMode == themeMode &&
      other.onboardingDone == onboardingDone &&
      other.remindersEnabled == remindersEnabled &&
      other.reminderHour == reminderHour &&
      other.reminderMinute == reminderMinute &&
      other.shadowAlong == shadowAlong &&
      other.smartTips == smartTips &&
      other.prefsUpdatedAtMs == prefsUpdatedAtMs;

  @override
  int get hashCode => Object.hash(
    accent,
    themeMode,
    onboardingDone,
    remindersEnabled,
    reminderHour,
    reminderMinute,
    shadowAlong,
    smartTips,
    prefsUpdatedAtMs,
  );
}
