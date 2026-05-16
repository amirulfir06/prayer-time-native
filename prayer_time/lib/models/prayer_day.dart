class PrayerDay {
  final int day;
  final String hijri;
  final int fajr;
  final int syuruk;
  final int dhuhr;
  final int asr;
  final int maghrib;
  final int isha;

  PrayerDay({
    required this.day,
    required this.hijri,
    required this.fajr,
    required this.syuruk,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  factory PrayerDay.fromJson(Map<String, dynamic> json) {
    return PrayerDay(
      day: json['day'],
      hijri: json['hijri'],
      fajr: json['fajr'],
      syuruk: json['syuruk'],
      dhuhr: json['dhuhr'],
      asr: json['asr'],
      maghrib: json['maghrib'],
      isha: json['isha'],
    );
  }
}