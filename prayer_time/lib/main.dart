import 'dart:async';
import 'dart:developer';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:prayer_time/utils/alarm_permission.dart';
import 'models/prayer_day.dart';
import 'services/waktu_solat_service.dart';
import 'utils/time_helper.dart';
import 'services/notification_service.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

const String zone = 'PNG01';

const Map<String, int> prayerIds = {
  'Subuh': 1,
  'Syuruk': 2,
  'Zuhur': 3,
  'Asar': 4,
  'Maghrib': 5,
  'Isya': 6,
};

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  tz.initializeTimeZones();

  await NotificationService.init(
    onDidReceiveNotification: (payload) async {
      if (payload == 'midnight_refresh') {
        try {

          final p = await WaktuSolatService.getTodayPrayer(zone);

          if (p != null) {
            scheduleAllGlobal(zone, p);
          }

          await NotificationService.scheduleMidnightRefresh();
        } catch (e) {
          debugPrint("❌ Midnight refresh error: $e");
        }
      }
    },
  );



  runApp(const MyApp());
}

/// ----------------------
/// PRAYER SCHEDULER LOGIC
/// ----------------------

void scheduleAllGlobal(String zone, PrayerDay p) {
  scheduleGlobal(zone, 'Subuh', p.fajr);
  scheduleGlobal(zone, 'Syuruk', p.syuruk);
  scheduleGlobal(zone, 'Zuhur', p.dhuhr);
  scheduleGlobal(zone, 'Asar', p.asr);
  scheduleGlobal(zone, 'Maghrib', p.maghrib);
  scheduleGlobal(zone, 'Isya', p.isha);
}

void scheduleGlobal(String zone, String name, int epoch) {
  final time = epochToDateTime(epoch);

  log("==== CHECK $name ====");
  log("NOW: ${DateTime.now()}");
  log("PRAYER: $time");
  log("DIFF: ${time.difference(DateTime.now()).inSeconds}s");

  //final stableId = ('${zone}_$name').hashCode;
  final stableId = prayerIds[name]!;

  if (time.isAfter(DateTime.now())) {
    NotificationService.schedulePrayerNotification(
      id: stableId,
      title: 'Waktu Solat $name',
      body: 'Sayanggg, dah masuk waktu $name. Selamat menunaikan solat sayang.',
      dateTime: time,
    );
  }
}

/// ----------------------
/// APP ROOT
/// ----------------------

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
    );
  }
}

/// ----------------------
/// HOME PAGE
/// ----------------------

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  PrayerDay? today;

  Timer? _ticker;
  DateTime _now = DateTime.now();
  String nextPrayerName = '';
  Duration remaining = Duration.zero;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final androidPlugin =
      NotificationService.plugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      final allowed =
      await androidPlugin?.canScheduleExactNotifications();

      debugPrint("EXACT ALARM STATUS: $allowed");

      // 🚨 ONLY OPEN SETTINGS IF NOT GRANTED
      if (allowed != true) {
        await requestExactAlarmPermission();
      }
    });

    loadPrayer();
  }

  void startTicker() {
    _ticker?.cancel();

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = DateTime.now();
      calculateNextPrayer();
      setState(() {});
    });
  }

  void calculateNextPrayer() {
    if (today == null) return;

    final prayers = [
      ('Subuh', epochToDateTime(today!.fajr)),
      ('Syuruk', epochToDateTime(today!.syuruk)),
      ('Zuhur', epochToDateTime(today!.dhuhr)),
      ('Asar', epochToDateTime(today!.asr)),
      ('Maghrib', epochToDateTime(today!.maghrib)),
      ('Isya', epochToDateTime(today!.isha)),
    ];

    for (final p in prayers) {
      if (p.$2.isAfter(_now)) {
        nextPrayerName = p.$1;
        remaining = p.$2.difference(_now);
        return;
      }
    }



    // After Isya → next is tomorrow Subuh
    nextPrayerName = 'Subuh (Tomorrow)';
    final tomorrowFajr = epochToDateTime(today!.fajr).add(const Duration(days: 1));
    remaining = tomorrowFajr.difference(_now);
  }

  String formatDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return "${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}";
  }

  Future<void> loadPrayer() async {
    try {
      today = await WaktuSolatService.getTodayPrayer(zone);

      if (today != null) {
        scheduleAllGlobal(zone, today!);
        await NotificationService.scheduleMidnightRefresh();
      } else {
        debugPrint("❌ API returned null data");
      }
    } catch (e) {
      debugPrint("❌ Error loading prayer: $e");
    }

    setState(() {});

    startTicker();

    // Future.delayed(const Duration(seconds: 5), () async {
    //   await NotificationService.testNotification('Zuhur');
    // });

    // NotificationService.schedulePrayerNotification(
    //   id: 9991,
    //   title: "TEST PRAYER",
    //   body: "Should fire in 15 seconds",
    //   dateTime: DateTime.now().add(const Duration(seconds: 5)),
    // );

  }




  @override
  Widget build(BuildContext context) {
    final dateNow =
    DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xffF4F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.indigo,
        title: const Text('Waktu Solat'),
        centerTitle: true,
      ),
      body: today == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dateNow,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Zone: $zone | Hijri: ${today!.hijri}',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 20),

            // ElevatedButton(
            //   onPressed: () async {
            //     final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
            //
            //     await NotificationService.testInstant();
            //   },
            //   child: const Text("Test Notification"),
            // ),



            // Container(
            //   padding: const EdgeInsets.all(16),
            //   margin: const EdgeInsets.only(bottom: 20),
            //   decoration: BoxDecoration(
            //     color: Colors.indigo,
            //     borderRadius: BorderRadius.circular(16),
            //   ),
            //   child: Column(
            //     children: [
            //       const Text(
            //         'Next Prayer',
            //         style: TextStyle(color: Colors.white70),
            //       ),
            //       Text(
            //         nextPrayerName,
            //         style: const TextStyle(
            //           color: Colors.white,
            //           fontSize: 22,
            //           fontWeight: FontWeight.bold,
            //         ),
            //       ),
            //       const SizedBox(height: 6),
            //       Text(
            //         formatDuration(remaining),
            //         style: const TextStyle(
            //           color: Colors.white,
            //           fontSize: 28,
            //           fontWeight: FontWeight.bold,
            //         ),
            //       ),
            //     ],
            //   ),
            // ),

            Expanded(
              child: ListView(
                children: [
                  prayerCard('Subuh', today!.fajr, Icons.nightlight),
                  prayerCard('Syuruk', today!.syuruk, Icons.wb_sunny),
                  prayerCard('Zuhur', today!.dhuhr, Icons.wb_cloudy),
                  prayerCard('Asar', today!.asr, Icons.wb_twilight),
                  prayerCard('Maghrib', today!.maghrib, Icons.nights_stay),
                  prayerCard('Isya', today!.isha, Icons.dark_mode),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget prayerCard(String title, int epoch, IconData icon) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(




        contentPadding:
        const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: Colors.indigo.shade100,
          child: Icon(icon, color: Colors.indigo, size: 28),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Text(
          formatEpoch(epoch),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.indigo,
          ),
        ),
      ),
    );
  }
}

