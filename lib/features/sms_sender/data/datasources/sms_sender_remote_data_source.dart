import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';

/// /me/sms-sender: the tutor's own SMS sender ID (throws [ApiException]); every call answers with the new session
class SmsSenderRemoteDataSource {
  const SmsSenderRemoteDataSource(this._api);

  final ApiClient _api;

  Future<SessionModel> requestSmsSender(String name) async =>
      SessionModel.fromJson(await _api.post('/me/sms-sender', {'sender_name': name, 'accept': true}));

  Future<SessionModel> uploadSmsReceipt(String base64) async =>
      SessionModel.fromJson(await _api.post('/me/sms-sender/receipt', {'receipt': base64}));

  /// GET /me/sms: SMS left, price, bank, top-ups, history
  Future<Map<String, dynamic>> balance() async => Map<String, dynamic>.from((await _api.get('/me/sms'))['data'] as Map);

  /// POST /me/sms/topup: the amount paid and the receipt photo
  Future<Map<String, dynamic>> topUp(double amount, String base64) async =>
      Map<String, dynamic>.from((await _api.post('/me/sms/topup', {'amount': amount, 'receipt': base64}))['data'] as Map);
}
