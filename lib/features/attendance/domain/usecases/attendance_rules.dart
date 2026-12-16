import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';

/// Is attendance open at [now] for a class from [start] to [end] on [day]?
bool attendanceOpen(TutorSettings s, DateTime day, String start, String end, DateTime now) {
  if (s.attendanceNoTimeLimit) return true;
  DateTime at(String hhmm) {
    final p = hhmm.split(':');
    return DateTime(day.year, day.month, day.day, int.tryParse(p.first) ?? 0, p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  }

  final from = at(start).subtract(Duration(minutes: s.attendanceBeforeMinutes));
  final to = at(end).add(Duration(minutes: s.attendanceAfterMinutes));
  return !now.isBefore(from) && !now.isAfter(to);
}

/// Offline: today's classes of a student from the phone's copies
List<ScanClass> offlineClasses({
  required List<TutorClass> classes,
  required Set<int> categoryIds,
  required Map<int, bool> freeCards,
  required TutorSettings settings,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final month = DateTime(now.year, now.month);
  final out = <ScanClass>[];

  for (final c in classes) {
    if (c.id == null) continue;
    for (final cat in c.categories) {
      if (cat.id == null || !categoryIds.contains(cat.id)) continue;
      final inMonths = !month.isBefore(DateTime(cat.startMonth.year, cat.startMonth.month)) &&
          !month.isAfter(DateTime(cat.endMonth.year, cat.endMonth.month));
      if (!inMonths) continue;
      for (final s in cat.schedules) {
        if (s.dayOfWeek != now.weekday) continue;
        out.add(ScanClass(
          classId: c.id!,
          className: c.name,
          categoryId: cat.id!,
          categoryName: cat.name,
          date: today,
          startTime: s.startTime,
          endTime: s.endTime,
          hall: s.hall,
          open: attendanceOpen(settings, today, s.startTime, s.endTime, now),
          freeCard: freeCards[cat.id] ?? false,
        ));
      }
    }
  }
  out.sort((a, b) => a.startTime.compareTo(b.startTime));
  return out;
}
