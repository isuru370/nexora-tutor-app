import 'package:nexora_tutor/features/reports/data/models/monthly_profit.dart';
import 'package:nexora_tutor/features/reports/data/models/fee_summary.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/features/reports/data/models/report_file.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';

abstract class ReportsRepository {
  Future<ClassReport> classMonth(int categoryId, String month);

  /// Online reports (need internet)
  Future<DayAttendance> dayAttendance(DateTime date);
  Future<ClassAttendance> classAttendance(int categoryId, DateTime from, DateTime to);
  Future<DayCollection> dayCollection(DateTime date);

  /// Class fees of a month: expected / collected / due per class
  Future<FeeSummary> feeSummary(String month);

  /// Monthly profit page and its expenses (need internet)
  Future<MonthlyProfit> monthlyProfit(String month);
  Future<Expense> saveExpense(Expense expense);
  Future<void> deleteExpense(int id);

  /// The address of a web report (opened in the app), e.g. /reports/summary
  Future<String> webReportUrl(String path);

  /// A web report page as a file: [format] pdf or xlsx
  Future<ReportFile> reportFile(String page, String format, {required String fallbackName});
}
