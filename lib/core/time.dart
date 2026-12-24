/// Tiện ích ngày giờ. Ngày được lưu dạng "yyyy-MM-dd", giờ dạng "HH:mm".
String two(int n) => n.toString().padLeft(2, '0');
String dayKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
String hm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute);
DateTime parseDay(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

int minutesOf(String s) {
  final p = s.split(':').map(int.parse).toList();
  return p[0] * 60 + p[1];
}

DateTime at(DateTime day, int minutes) => DateTime(day.year, day.month, day.day, 0, minutes);
const _wd = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'Chủ nhật'];
String dayLabel(DateTime d) => '${_wd[d.weekday - 1]}, ${two(d.day)}/${two(d.month)}';
String dur(int m) => m < 60 ? '$m phút' : '${m ~/ 60} giờ${m % 60 == 0 ? '' : ' ${m % 60} phút'}';
