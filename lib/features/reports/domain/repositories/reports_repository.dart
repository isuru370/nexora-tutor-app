import 'package:nexora_tutor/features/reports/data/models/report_file.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';

abstract class ReportsRepository {
  Future<ClassReport> classMonth(int categoryId, String month);

  /// The address of a web report (opened in the app), e.g. /reports/summary
  Future<String> webReportUrl(String path);

  /// A web report page as a file: [format] pdf or xlsx
  Future<ReportFile> reportFile(String page, String format, {required String fallbackName});
}
