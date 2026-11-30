import 'package:intl/intl.dart';

class Dates {
  const Dates._();

  static String apiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String display(String isoDate) {
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return DateFormat('EEE, d MMM yyyy').format(parsed);
  }

  static String short(String isoDate) {
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return DateFormat('d MMM').format(parsed);
  }

  static String range(String checkIn, String checkOut) =>
      '${short(checkIn)} – ${display(checkOut)}';

  static int nights(String checkIn, String checkOut) {
    final start = DateTime.tryParse(checkIn);
    final end = DateTime.tryParse(checkOut);
    if (start == null || end == null || !end.isAfter(start)) return 0;
    return end.difference(start).inDays;
  }

  static String nightsLabel(int nights) =>
      nights == 1 ? '1 night' : '$nights nights';

  static String defaultCheckIn() =>
      apiDate(today().add(const Duration(days: 7)));

  static String defaultCheckOut() =>
      apiDate(today().add(const Duration(days: 9)));
}
