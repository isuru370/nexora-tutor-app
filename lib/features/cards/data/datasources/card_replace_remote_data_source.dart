import 'package:nexora_tutor/core/network/api_client.dart';

/// GET /students/card/{number}, POST /cards/replace (throws [ApiException])
class CardReplaceRemoteDataSource {
  const CardReplaceRemoteDataSource(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> studentByCard(String card) async =>
      (await _api.get('/students/card/${Uri.encodeComponent(card)}'))['data'] as Map<String, dynamic>;

  /// {student, receipt}
  Future<Map<String, dynamic>> replace(Map<String, dynamic> body) => _api.post('/cards/replace', body);
}
