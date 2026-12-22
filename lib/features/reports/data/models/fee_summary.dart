import 'package:equatable/equatable.dart';

double _d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

/// Class fees of a month: what the registered students should pay
/// (expected), what is paid (collected) and what is still to come (due).
/// GET /reports/fee-summary?month=2026-12
class FeeSummary extends Equatable {
  const FeeSummary({
    required this.month,
    required this.monthLabel,
    required this.expected,
    required this.collected,
    required this.due,
    required this.students,
    required this.classes,
  });

  final String month;
  final String monthLabel;
  final double expected;
  final double collected;
  final double due;
  final int students;
  final List<ClassFees> classes;

  /// 0..1 (nothing expected = 0)
  double get progress => expected <= 0 ? 0 : (collected / expected).clamp(0, 1).toDouble();

  factory FeeSummary.fromJson(Map<String, dynamic> j) => FeeSummary(
        month: '${j['month'] ?? ''}',
        monthLabel: '${j['month_label'] ?? j['month'] ?? ''}',
        expected: _d(j['expected']),
        collected: _d(j['collected']),
        due: _d(j['due']),
        students: _i(j['students']),
        classes: [
          for (final c in (j['classes'] as List? ?? const []))
            if (c is Map<String, dynamic>) ClassFees.fromJson(c),
        ],
      );

  @override
  List<Object?> get props => [month, expected, collected, due, students, classes];
}

/// One class (category) of the month
class ClassFees extends Equatable {
  const ClassFees({
    required this.categoryId,
    required this.name,
    required this.monthly,
    required this.students,
    required this.free,
    required this.paidStudents,
    required this.expected,
    required this.collected,
    required this.due,
  });

  final int categoryId;

  /// "Grade 6 Maths · Theory"
  final String name;
  final bool monthly;
  final int students;
  final int free;
  final int paidStudents;
  final double expected;
  final double collected;
  final double due;

  double get progress => expected <= 0 ? (collected > 0 ? 1 : 0) : (collected / expected).clamp(0, 1).toDouble();

  factory ClassFees.fromJson(Map<String, dynamic> j) => ClassFees(
        categoryId: _i(j['category_id']),
        name: '${j['name'] ?? ''}',
        monthly: j['monthly'] != false,
        students: _i(j['students']),
        free: _i(j['free']),
        paidStudents: _i(j['paid_students']),
        expected: _d(j['expected']),
        collected: _d(j['collected']),
        due: _d(j['due']),
      );

  @override
  List<Object?> get props => [categoryId, name, monthly, students, free, paidStudents, expected, collected, due];
}
