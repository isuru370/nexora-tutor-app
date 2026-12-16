import 'package:nexora_tutor/core/network/api_client.dart';

/// GET /reports/class (throws [ApiException])
class ReportsRemoteDataSource {
  const ReportsRemoteDataSource(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> classMonth(int categoryId, String month) async =>
      Map<String, dynamic>.from((await _api.get('/reports/class?category=$categoryId&month=$month'))['data'] as Map);

  /// POST /web-link: a one-time link that opens a web report in the app
  Future<String> webLink(String path) async => (await _api.post('/web-link', {'to': path}))['path'].toString();

  /// GET /reports/file: the report as a PDF / Excel file
  Future<({List<int> bytes, Map<String, String> headers})> file(String page, String format) =>
      _api.download('/reports/file?format=$format&to=${Uri.encodeQueryComponent(page)}');
}
