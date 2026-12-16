import 'package:nexora_tutor/core/network/api_client.dart';

/// GET /dashboard (throws [ApiException])
class DashboardRemoteDataSource {
  const DashboardRemoteDataSource(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> get() async => Map<String, dynamic>.from((await _api.get('/dashboard'))['data'] as Map);
}
