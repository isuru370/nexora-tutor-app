import 'package:intl/intl.dart';

String attendanceMoney(double v) => NumberFormat('#,##0.00').format(v);

String attendanceTime(String hhmm) {
  final p = hhmm.split(':');
  if (p.length < 2) return hhmm;
  return DateFormat('h:mm a').format(DateTime(2000, 1, 1, int.tryParse(p[0]) ?? 0, int.tryParse(p[1]) ?? 0));
}
