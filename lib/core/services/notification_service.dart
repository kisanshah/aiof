import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:injectable/injectable.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Schedules weekly local reminders for a routine's suggested days (PRD 2.2).
/// All calls are guarded so notification failures never block core flows.
@lazySingleton
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _channelId = 'routine_reminders';
  static const String _channelName = 'Routine Reminders';
  static const String _channelDesc =
      'Reminders for your suggested workout days';

  Future<void> init() async {
    if (kIsWeb || _initialized) return;
    tzdata.initializeTimeZones();
    try {
      final localTimezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTimezone.identifier));
    } catch (_) {
      // Fall back to the default (UTC) location if detection fails.
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: darwin),
    );
    _initialized = true;
  }

  /// Requests OS notification permission. Safe to call repeatedly.
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await init();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
              alert: true, badge: true, sound: true) ??
          false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return true;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

  /// Replaces all reminders for [templateId] with one per selected weekday.
  Future<void> scheduleWeeklyReminders({
    required String templateId,
    required String title,
    required Set<int> weekdays,
    int hour = 8,
    int minute = 0,
  }) async {
    if (kIsWeb) return;
    await init();
    await requestPermission();
    await cancelReminders(templateId);
    for (final weekday in weekdays) {
      try {
        await _plugin.zonedSchedule(
          id: _notificationId(templateId, weekday),
          title: 'Workout reminder',
          body: 'Time for "$title" 💪',
          scheduledDate: _nextInstanceOfWeekday(weekday, hour, minute),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (_) {
        // Ignore scheduling errors (e.g. permission denied) — non-critical.
      }
    }
  }

  Future<void> cancelReminders(String templateId) async {
    if (kIsWeb) return;
    for (var weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(id: _notificationId(templateId, weekday));
    }
  }

  int _notificationId(String templateId, int weekday) =>
      (templateId.hashCode & 0x0fffff) * 8 + weekday;

  tz.TZDateTime _nextInstanceOfWeekday(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
