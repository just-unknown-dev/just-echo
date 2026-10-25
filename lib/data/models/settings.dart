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
  });

  final Accent accent;
  final AppThemeMode themeMode;
  final bool onboardingDone;
  final bool remindersEnabled;
  final int reminderHour;
  final int reminderMinute;

  /// Shadowing drills: play the reference while recording (needs headphones).
  final bool shadowAlong;

  /// Optional on-device LLM tips (not available in v1).
  final bool smartTips;

  AppSettings copyWith({
    Accent? accent,
    AppThemeMode? themeMode,
    bool? onboardingDone,
    bool? remindersEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? shadowAlong,
    bool? smartTips,
  }) => AppSettings(
    accent: accent ?? this.accent,
    themeMode: themeMode ?? this.themeMode,
    onboardingDone: onboardingDone ?? this.onboardingDone,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    reminderHour: reminderHour ?? this.reminderHour,
    reminderMinute: reminderMinute ?? this.reminderMinute,
    shadowAlong: shadowAlong ?? this.shadowAlong,
    smartTips: smartTips ?? this.smartTips,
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
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    accent: j['accent'] == 'uk' ? Accent.uk : Accent.us,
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
      other.smartTips == smartTips;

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
  );
}
