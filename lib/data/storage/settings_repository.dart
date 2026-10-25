import 'dart:convert';

import 'package:just_storage/just_storage.dart';

import '../models/settings.dart';

abstract class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

/// Settings stored with just_storage (a JSON file on native,
/// localStorage on web).
class JustStorageSettingsRepository implements SettingsRepository {
  JustStorageSettingsRepository(this._storage);

  static const _key = 'just_echo.settings';
  final JustStandardStorage _storage;

  static Future<JustStorageSettingsRepository> open() async =>
      JustStorageSettingsRepository(await JustStorage.standard());

  @override
  Future<AppSettings> load() async {
    try {
      final raw = await _storage.read(_key);
      if (raw == null || raw.isEmpty) return const AppSettings();
      return AppSettings.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } catch (_) {
      // Corrupt or unreadable settings: fall back to defaults.
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) =>
      _storage.write(_key, jsonEncode(settings.toJson()));
}

class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository([this._value = const AppSettings()]);

  AppSettings _value;

  @override
  Future<AppSettings> load() async => _value;

  @override
  Future<void> save(AppSettings settings) async => _value = settings;
}
