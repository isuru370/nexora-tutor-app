import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';

class ClassFormOptionDraft {
  ClassFormOptionDraft({String name = '', String amount = '', this.isDefault = false, this.id})
      : name = TextEditingController(text: name),
        amount = TextEditingController(text: amount);

  /// Server id when editing (null: new)
  final int? id;
  final Key key = UniqueKey();
  final TextEditingController name;
  final TextEditingController amount;
  bool isDefault;

  void dispose() {
    name.dispose();
    amount.dispose();
  }
}

/// One day a week: Saturday 08:00-10:00, Hall A
class ClassFormDayDraft {
  ClassFormDayDraft({
    this.day = 6, // Saturday
    this.start = const TimeOfDay(hour: 8, minute: 0),
    this.end = const TimeOfDay(hour: 10, minute: 0),
    String hall = '',
    this.id,
  }) : hall = TextEditingController(text: hall);

  /// Server id when editing (null: new)
  final int? id;
  final Key key = UniqueKey();
  int day;
  TimeOfDay start;
  TimeOfDay end;
  final TextEditingController hall;

  void dispose() => hall.dispose();
}

class ClassFormCategoryDraft {
  ClassFormCategoryDraft({required String name, required this.startMonth, required this.endMonth})
      : name = TextEditingController(text: name),
        id = null,
        days = [ClassFormDayDraft()],
        options = [ClassFormOptionDraft(name: 'Normal', isDefault: true)];

  /// A saved category, to edit it
  ClassFormCategoryDraft.from(ClassCategory c)
      : id = c.id,
        name = TextEditingController(text: c.name),
        startMonth = c.startMonth,
        endMonth = c.endMonth,
        feeType = c.feeType,
        days = [
          for (final s in c.schedules)
            ClassFormDayDraft(id: s.id, day: s.dayOfWeek, start: _time(s.startTime), end: _time(s.endTime), hall: s.hall ?? ''),
        ],
        options = [
          for (final o in c.feeOptions)
            ClassFormOptionDraft(
              id: o.id,
              name: o.name,
              amount: o.amount == o.amount.roundToDouble() ? o.amount.toStringAsFixed(0) : o.amount.toString(),
              isDefault: o.isDefault,
            ),
        ];

  /// Server id when editing (null: new)
  final int? id;
  final Key key = UniqueKey();
  final TextEditingController name;
  FeeType feeType = FeeType.monthly;

  /// The category as the class model (ids kept for an edit)
  ClassCategory toCategory() => ClassCategory(
        id: id,
        name: name.text.trim(),
        feeType: feeType,
        startMonth: startMonth,
        endMonth: endMonth,
        schedules: [
          for (final d in days)
            ClassSchedule(id: d.id, dayOfWeek: d.day, startTime: _hhmm(d.start), endTime: _hhmm(d.end), hall: d.hall.text.trim()),
        ],
        feeOptions: [
          for (final o in options)
            FeeOption(id: o.id, name: o.name.text.trim(), amount: double.tryParse(o.amount.text.trim()) ?? -1, isDefault: o.isDefault),
        ],
      );

  static String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// "08:30" -> 08:30
  static TimeOfDay _time(String hhmm) {
    final p = hhmm.split(':');
    return TimeOfDay(hour: int.tryParse(p.first) ?? 8, minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  }
  DateTime startMonth;
  DateTime endMonth;
  final List<ClassFormDayDraft> days;
  final List<ClassFormOptionDraft> options;

  void dispose() {
    name.dispose();
    for (final d in days) {
      d.dispose();
    }
    for (final o in options) {
      o.dispose();
    }
  }
}
