import 'package:intl/intl.dart';


String formatEpoch(int epoch) {
  final date =
  DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true)
      .toLocal();

  return DateFormat('hh:mm a').format(date);
}

DateTime epochToDateTime(int epoch) {
  return DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true)
      .toLocal();
}