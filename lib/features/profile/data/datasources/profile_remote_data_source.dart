import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';

/// /me: profile, photo, logo, email, delete my account (throws [ApiException]); every call answers with the new session
class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._api);

  final ApiClient _api;

  Future<SessionModel> updateProfile(Map<String, dynamic> body) async =>
      SessionModel.fromJson(await _api.put('/me', body));

  Future<SessionModel> setImage(String kind, String? base64) async => SessionModel.fromJson(
        base64 == null ? await _api.delete('/me/$kind') : await _api.post('/me/$kind', {kind: base64}),
      );

  Future<String> sendEmailCode() async =>
      ((await _api.post('/me/email/send-code'))['message'] ?? 'Code sent.').toString();

  Future<SessionModel> verifyEmail(String code) async =>
      SessionModel.fromJson(await _api.post('/me/email/verify', {'code': code}));

  /// "Delete my account": Nexora deletes everything within 30 days
  Future<SessionModel> requestAccountDeletion(String? reason) async =>
      SessionModel.fromJson(await _api.post('/me/delete-account', {if ((reason ?? '').trim().isNotEmpty) 'reason': reason!.trim()}));

  Future<SessionModel> cancelAccountDeletion() async => SessionModel.fromJson(await _api.post('/me/delete-account/cancel'));
}
