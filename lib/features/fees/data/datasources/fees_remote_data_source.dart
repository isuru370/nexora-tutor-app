import 'package:nexora_tutor/core/network/api_client.dart';

/// Class fees on the server (throws [ApiException])
class FeesRemoteDataSource {
  const FeesRemoteDataSource(this._api);

  final ApiClient _api;

  /// GET /students/{id}/fees: the student's classes with months / days
  Future<List> forStudent(int studentId) async => (await _api.get('/students/$studentId/fees'))['data'] as List? ?? const [];

  /// POST /receipts/class-fees: the receipt
  Future<Map<String, dynamic>> pay(Map<String, dynamic> request) async =>
      (await _api.post('/receipts/class-fees', request))['data'] as Map<String, dynamic>;

  /// GET /fees: every student's fees (student id -> classes), for offline
  Future<Map> all() async => (await _api.get('/fees'))['data'] as Map? ?? const {};
}
