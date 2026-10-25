import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Daily practice reminders as local notifications.
///
/// Android, iOS, macOS: one repeating daily notification.
/// Windows: notifications don't repeat there, so the next 7 days are
/// scheduled and topped up every time the app starts.
/// Web and Linux: not supported in v1.
class ReminderService {
  static const _baseId = 100;
  static const _windowsDays = 7;

  static const _messages = [
    'Your 5-minute voice warm-up is ready.',
    'A quick echo before your day? Five minutes is all it takes.',
    "Keep your streak going: today's plan is waiting.",
    'Warm up your voice before your next meeting.',
  ];

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialised = false;
  bool _tzReady = false;

  bool get supported =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.macOS ||
        TargetPlatform.windows => true,
        _ => false,
      };

  Future<bool> _init() async {
    if (!supported) return false;
    if (_initialised) return true;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          macOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          windows: WindowsInitializationSettings(
            appName: 'Just Echo',
            appUserModelId: 'JustUnknown.JustEcho.App.1',
            guid: '6f1b7d3e-2a4c-4e8b-9c1d-5a7e3f9b2c41',
          ),
        ),
      );
      _initialised = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
      return false;
    }
    if (!_tzReady) {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // Unknown zone name: times are converted from the device clock below.
      }
      _tzReady = true;
    }
    return true;
  }

  /// Asks the OS for permission to show notifications.
  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          return await _plugin
                  .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
                  ?.requestNotificationsPermission() ??
              false;
        case TargetPlatform.iOS:
          return await _plugin
                  .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
                  ?.requestPermissions(alert: true, badge: false, sound: true) ??
              false;
        case TargetPlatform.macOS:
          return await _plugin
                  .resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()
                  ?.requestPermissions(alert: true, badge: false, sound: true) ??
              false;
        default:
          return true;
      }
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
      return false;
    }
  }

  /// Schedules the daily reminder at [hour]:[minute], replacing any existing one.
  Future<bool> schedule(int hour, int minute) async {
    if (!await _init()) return false;
    await cancel();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_practice',
        'Daily practice',
        channelDescription: 'A daily reminder for your speaking warm-up',
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
      windows: WindowsNotificationDetails(),
    );
    try {
      final isWindows = defaultTargetPlatform == TargetPlatform.windows;
      final count = isWindows ? _windowsDays : 1;
      final first = _nextAt(hour, minute);
      for (var i = 0; i < count; i++) {
        final local = DateTime(first.year, first.month, first.day + i, hour, minute);
        await _plugin.zonedSchedule(
          id: _baseId + i,
          title: 'Time for your echo',
          body: _messages[(local.day + i) % _messages.length],
          scheduledDate: _toTz(local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: isWindows ? null : DateTimeComponents.time,
        );
      }
      return true;
    } catch (e) {
      debugPrint('Could not schedule reminder: $e');
      return false;
    }
  }

  Future<void> cancel() async {
    if (!await _init()) return;
    try {
      for (var i = 0; i < _windowsDays; i++) {
        await _plugin.cancel(id: _baseId + i);
      }
    } catch (_) {}
  }

  static DateTime _nextAt(int hour, int minute) {
    final now = DateTime.now();
    var at = DateTime(now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = DateTime(now.year, now.month, now.day + 1, hour, minute);
    return at;
  }

  /// Converts a local wall-clock time to a TZDateTime for the same instant.
  static tz.TZDateTime _toTz(DateTime local) {
    try {
      return tz.TZDateTime(tz.local, local.year, local.month, local.day, local.hour, local.minute);
    } catch (_) {
      return tz.TZDateTime.from(local, tz.UTC);
    }
  }
}
