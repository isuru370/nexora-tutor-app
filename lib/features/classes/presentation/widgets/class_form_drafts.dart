import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';

class ClassFormOptionDraft {
  ClassFormOptionDraft({String name = '', String amount = '', this.isDefault = false})
      : name = TextEditingController(text: name),
        amount = TextEditingController(text: amount);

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
  }) : hall = TextEditingController(text: hall);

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
        days = [ClassFormDayDraft()],
        options = [ClassFormOptionDraft(name: 'Normal', isDefault: true)];

  final Key key = UniqueKey();
  final TextEditingController name;
  FeeType feeType = FeeType.monthly;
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
