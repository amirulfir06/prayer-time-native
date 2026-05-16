import 'dart:async';
import 'dart:developer';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  static FlutterLocalNotificationsPlugin get plugin => _plugin;

  static const AndroidNotificationChannel _channel =
  AndroidNotificationChannel(
    'prayer_channel',
    'Prayer Time',
    description: 'Prayer notifications',
    importance: Importance.max,
  );

  static Future<void> init({
    Future<void> Function(String?)? onDidReceiveNotification,
  }) async {
    tz.initializeTimeZones();
    //tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));
    tz.setLocalLocation(tz.local);
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

    const settings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) async {
        log("Notification tapped: ${response.payload}");

        if (onDidReceiveNotification != null) {
          await onDidReceiveNotification(response.payload);
        }
      },
    );

    final androidPlugin =
    _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(_channel);

    final granted = await androidPlugin?.requestNotificationsPermission();
    log("Notification permission granted: $granted");

    final canSchedule = await androidPlugin?.canScheduleExactNotifications();
    log("CAN SCHEDULE EXACT ALARMS: $canSchedule");
  }

  // ---------------- PRAYER NOTIFICATION ----------------

  static Future<void> schedulePrayerNotification({
    required int id,
    required String title,
    required String body,
    required DateTime dateTime,
  }) async {
    log("Scheduling notification: $title at $dateTime");

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(dateTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'prayer_channel',
          'Prayer Time',
          channelDescription: 'Prayer notifications',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),

      // 🔥 IMPORTANT FIX HERE
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,

      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // ---------------- MIDNIGHT REFRESH ----------------

  static Future<void> scheduleMidnightRefresh() async {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1, 0, 5);

    await _plugin.zonedSchedule(
      999,
      'Update Prayer Time',
      'Refreshing...',
      tz.TZDateTime.from(next, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'midnight_channel',
          'Midnight Refresh',
          importance: Importance.max,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'midnight_refresh',
    );
  }

  // ---------------- TEST ----------------

  static Future<void> testNotification(String name) async {
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    log("TEST notification triggered");

    await _plugin.show(
      id,
      "Waktu Solat $name",
      "Sayanggg, dah masuk waktu solat $name. Selamat menunaikan solat",
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'prayer_channel',
          'Prayer Time',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }


  //=====================================


  static Future<void> testInstant() async {
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    log("🔥 TEST NOTIFICATION TRIGGERED");

    await _plugin.show(
      id,
      "TEST NOTI",
      "If you see this, notifications work",
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'prayer_channel',
          'Prayer Time',
          channelDescription: 'Prayer notifications',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }



}