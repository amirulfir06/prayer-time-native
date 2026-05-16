import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';

Future<void> requestExactAlarmPermission() async {
  try {
    final intent = AndroidIntent(
      action: 'android.settings.REQUEST_SCHEDULE_EXACT_ALARM',
    );

    await intent.launch();
  } catch (e) {
    debugPrint("Exact alarm settings failed: $e");

    // fallback (older Android)
    final fallback = AndroidIntent(
      action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
      data: 'package:com.example.prayer_time',
    );

    await fallback.launch();
  }
}