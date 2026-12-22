import 'package:nexora_tutor/features/reports/data/models/monthly_profit.dart';
import 'package:nexora_tutor/features/reports/data/models/fee_summary.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/features/reports/data/models/report_file.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';
import 'package:nexora_tutor/features/reports/domain/repositories/reports_repository.dart';

class GetClassReport {
  const GetClassReport(this._repository);

  final ReportsRepository _repository;

  Future<ClassReport> call(int categoryId, String month) => _repository.classMonth(categoryId, month);
}

class GetWebReportUrl {
  const GetWebReportUrl(this._repository);

  final ReportsRepository _repository;

  Future<String> call(String path) => _repository.webReportUrl(path);
}

class GetReportFile {
  const GetReportFile(this._repository);

  final ReportsRepository _repository;

  Future<ReportFile> call(String page, String format, {required String fallbackName}) =>
      _repository.reportFile(page, format, fallbackName: fallbackName);
}

class GetDayAttendance {
  const GetDayAttendance(this._repository);

  final ReportsRepository _repository;

  Future<DayAttendance> call(DateTime date) => _repository.dayAttendance(date);
}

/// One class in a date range: most present first
class GetClassAttendance {
  const GetClassAttendance(this._repository);

  final ReportsRepository _repository;

  Future<ClassAttendance> call(int categoryId, DateTime from, DateTime to) async {
    if (to.isBefore(from)) {
      throw const Failure('The "to" date must be after the "from" date.', type: FailureType.validation);
    }
    if (to.difference(from).inDays > 400) {
      throw const Failure('Choose a range of one year or less.', type: FailureType.validation);
    }
    return _repository.classAttendance(categoryId, from, to);
  }
}

class GetDayCollection {
  const GetDayCollection(this._repository);

  final ReportsRepository _repository;

  Future<DayCollection> call(DateTime date) => _repository.dayCollection(date);
}

/// Dashboard: class fees of a month (needs internet)
class GetFeeSummary {
  const GetFeeSummary(this._repository);

  final ReportsRepository _repository;

  /// [month] any day in the month
  Future<FeeSummary> call(DateTime month) =>
      _repository.feeSummary('${month.year}-${month.month.toString().padLeft(2, '0')}');
}

/// Monthly profit: fees per class, money, expenses (needs internet)
class GetMonthlyProfit {
  const GetMonthlyProfit(this._repository);

  final ReportsRepository _repository;

  Future<MonthlyProfit> call(DateTime month) =>
      _repository.monthlyProfit('${month.year}-${month.month.toString().padLeft(2, '0')}');
}

/// Add or change an expense. Not more than the month's income: [canAdd] is
/// what is still free this month (the old amount counts back when changing).
class SaveExpense {
  const SaveExpense(this._repository);

  final ReportsRepository _repository;

  Future<Expense> call(Expense e, {required double canAdd, double oldAmount = 0}) async {
    if (e.category.trim().isEmpty) {
      throw const Failure('Choose what the expense is for.', type: FailureType.validation);
    }
    if (e.amount <= 0) {
      throw const Failure('Enter the amount.', type: FailureType.validation);
    }
    if (e.amount > canAdd + oldAmount + 0.009) {
      throw Failure(
        'Expenses cannot be more than the income of the month. You can add up to Rs. ${(canAdd + oldAmount).toStringAsFixed(2)}.',
        type: FailureType.validation,
      );
    }
    return _repository.saveExpense(e);
  }
}

class DeleteExpense {
  const DeleteExpense(this._repository);

  final ReportsRepository _repository;

  Future<void> call(Expense e) async {
    if (e.id == null) return;
    await _repository.deleteExpense(e.id!);
  }
}
