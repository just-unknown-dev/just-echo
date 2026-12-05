import 'package:flutter/foundation.dart' show mapEquals;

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
    this.voices = const {},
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

  /// The reading voice chosen for each accent (see VoiceLibrary for the
  /// ids); an accent missing here uses the device's own voice. Per device,
  /// since voices are installed per device; never synced.
  final Map<Accent, String> voices;

  String? voiceFor(Accent accent) => voices[accent];

  /// [id] as the voice for [accent], or back to automatic when null.
  AppSettings withVoice(Accent accent, String? id) => copyWith(voices: {
    for (final e in voices.entries)
      if (e.key != accent) e.key: e.value,
    accent: ?id,
  });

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
    Map<Accent, String>? voices,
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
    voices: voices ?? this.voices,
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
    if (voices.isNotEmpty) 'voices': {for (final e in voices.entries) e.key.name: e.value},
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
    voices: _voicesFromJson(j['voices']),
    prefsUpdatedAtMs: (j['prefsAt'] as num?)?.toInt() ?? 0,
  );

  static Map<Accent, String> _voicesFromJson(Object? json) {
    if (json is! Map) return const {};
    return {
      for (final e in json.entries)
        if (e.value is String && Accent.values.any((a) => a.name == e.key)) Accent.fromName(e.key): e.value as String,
    };
  }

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
      mapEquals(other.voices, voices) &&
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
    Object.hashAllUnordered(voices.entries.map((e) => Object.hash(e.key, e.value))),
    prefsUpdatedAtMs,
  );
}
