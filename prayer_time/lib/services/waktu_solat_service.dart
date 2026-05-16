import 'dart:convert';
import 'package:flutter/foundation.dart'; // for debugPrint
import 'package:http/http.dart' as http;
import '../models/prayer_day.dart';

class WaktuSolatService {
  static Future<PrayerDay?> getTodayPrayer(String zone) async {
    final now = DateTime.now();

    final url = Uri.parse(
      'https://api.waktusolat.app/v2/solat/$zone',
    );

    final res = await http.get(url);

    // 👇 PRINT EVERYTHING
    // debugPrint('STATUS CODE: ${res.statusCode}');
    // debugPrint('RAW BODY: ${res.body}');

    if (res.statusCode == 200) {
      final jsonData = json.decode(res.body);

      //debugPrint('DECODED JSON: $jsonData');

      final List prayers = jsonData['prayers'];

      final todayJson = prayers.firstWhere(
            (p) => p['day'] == now.day,
      );

      //debugPrint('TODAY JSON: $todayJson');

      return PrayerDay.fromJson(todayJson);
    }

    return null;
  }
}