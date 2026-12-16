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
}
