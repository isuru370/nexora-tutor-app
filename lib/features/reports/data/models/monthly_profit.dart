import 'package:equatable/equatable.dart';

double _d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
List<Map<String, dynamic>> _maps(Object? v) => [for (final x in (v as List? ?? const [])) if (x is Map<String, dynamic>) x];

/// The Monthly profit page (GET /reports/monthly-profit?month=2026-12)
class MonthlyProfit extends Equatable {
  const MonthlyProfit({
    required this.month,
    required this.monthLabel,
    required this.classes,
    required this.feesExpected,
    required this.feesCollected,
    required this.feesPercent,
    required this.money,
    required this.expenses,
    required this.categories,
    required this.canAdd,
  });

  final String month;
  final String monthLabel;

  /// The month's fees per class
  final List<ProfitClass> classes;
  final double feesExpected;
  final double feesCollected;
  final double? feesPercent;

  /// Money taken in the month
  final ProfitMoney money;
  final List<Expense> expenses;

  /// Expense names to pick from
  final List<String> categories;

  /// How much more can be spent this month (not more than the income)
  final double canAdd;

  double get instituteOfFees => classes.fold(0, (a, c) => a + c.institute);

  factory MonthlyProfit.fromJson(Map<String, dynamic> j) {
    final fees = j['fees'] is Map<String, dynamic> ? j['fees'] as Map<String, dynamic> : const <String, dynamic>{};
    return MonthlyProfit(
      month: '${j['month'] ?? ''}',
      monthLabel: '${j['month_label'] ?? j['month'] ?? ''}',
      classes: _maps(j['classes']).map(ProfitClass.fromJson).toList(),
      feesExpected: _d(fees['expected']),
      feesCollected: _d(fees['collected']),
      feesPercent: (fees['percent'] as num?)?.toDouble(),
      money: ProfitMoney.fromJson(j['money'] is Map<String, dynamic> ? j['money'] as Map<String, dynamic> : const {}),
      expenses: _maps(j['expenses']).map(Expense.fromJson).toList(),
      categories: [for (final c in (j['expense_categories'] as List? ?? const [])) '$c'],
      canAdd: _d(j['can_add']),
    );
  }

  @override
  List<Object?> get props => [month, classes, feesExpected, feesCollected, money, expenses, categories, canAdd];
}

class ProfitClass extends Equatable {
  const ProfitClass({
    required this.name,
    required this.students,
    required this.free,
    required this.expected,
    required this.collected,
    required this.tutorPercent,
    required this.institute,
    required this.tutor,
    this.percent,
  });

  final String name;
  final int students;
  final int free;
  final double expected;
  final double collected;

  /// Collected of expected (null = nothing expected)
  final double? percent;

  /// The tutor's share of the class (100 = no institute)
  final double tutorPercent;
  final double institute;
  final double tutor;

  bool get atInstitute => tutorPercent < 100;

  factory ProfitClass.fromJson(Map<String, dynamic> j) => ProfitClass(
        name: '${j['name'] ?? ''}',
        students: _i(j['students']),
        free: _i(j['free']),
        expected: _d(j['expected']),
        collected: _d(j['collected']),
        percent: (j['percent'] as num?)?.toDouble(),
        tutorPercent: (j['tutor_percent'] as num?)?.toDouble() ?? 100,
        institute: _d(j['institute']),
        tutor: _d(j['tutor']),
      );

  @override
  List<Object?> get props => [name, students, free, expected, collected, percent, tutorPercent, institute, tutor];
}

class ProfitMoney extends Equatable {
  const ProfitMoney({
    required this.classFees,
    required this.admissions,
    required this.cards,
    required this.total,
    required this.institute,
    required this.income,
    required this.expenses,
    required this.profit,
  });

  final double classFees;
  final double admissions;
  final double cards;

  /// All money taken
  final double total;

  /// Kept by the institute
  final double institute;

  /// The tutor's income: total - institute
  final double income;
  final double expenses;

  /// income - expenses
  final double profit;

  factory ProfitMoney.fromJson(Map<String, dynamic> j) => ProfitMoney(
        classFees: _d(j['class_fees']),
        admissions: _d(j['admissions']),
        cards: _d(j['cards']),
        total: _d(j['total']),
        institute: _d(j['institute']),
        income: _d(j['income']),
        expenses: _d(j['expenses']),
        profit: _d(j['profit']),
      );

  @override
  List<Object?> get props => [classFees, admissions, cards, total, institute, income, expenses, profit];
}

class Expense extends Equatable {
  const Expense({this.id, required this.date, required this.category, required this.amount, this.description});

  final int? id;
  final DateTime date;
  final String category;
  final double amount;
  final String? description;

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: (j['id'] as num?)?.toInt(),
        date: DateTime.tryParse('${j['date']}') ?? DateTime(2000),
        category: '${j['category'] ?? ''}',
        amount: _d(j['amount']),
        description: j['description'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String().substring(0, 10),
        'category': category.trim(),
        'amount': amount,
        if ((description ?? '').trim().isNotEmpty) 'description': description!.trim(),
      };

  @override
  List<Object?> get props => [id, date, category, amount, description];
}
