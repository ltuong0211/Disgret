// Ngày của app khoá lúc 03:00: từ 00:00 đến 02:59 vẫn tính là ngày hôm trước.
DateTime dayOf(DateTime t) {
  final s = t.subtract(const Duration(hours: 3));
  return DateTime(s.year, s.month, s.day);
}

String keyOf(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseKey(String k) {
  final p = k.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String todayKey(DateTime now) => keyOf(dayOf(now));

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

const weekdayShort = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
const weekdayLong = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ nhật'];

String longDate(DateTime d) => '${weekdayLong[d.weekday - 1]}, ${d.day} tháng ${d.month}';
String shortDate(DateTime d) => '${weekdayLong[d.weekday - 1]} ${d.day}/${d.month}';

String hhmm(int minutes) {
  final m = minutes % (24 * 60);
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

String clock(DateTime t) => hhmm(t.hour * 60 + t.minute);

/// 22:00 → 07:00 Dizzy im lặng, không ngoại lệ.
const quietStart = 22 * 60;
const quietEnd = 7 * 60;
bool isQuiet(int minuteOfDay) => minuteOfDay >= quietStart || minuteOfDay < quietEnd;

String greeting(DateTime t) {
  final h = t.hour;
  if (h < 11) return 'Chào buổi sáng';
  if (h < 13) return 'Chào buổi trưa';
  if (h < 18) return 'Chào buổi chiều';
  return 'Chào buổi tối';
}
