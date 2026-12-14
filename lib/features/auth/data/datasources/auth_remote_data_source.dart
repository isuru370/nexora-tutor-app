import '../../../../core/network/api_client.dart';
import '../models/session_model.dart';

class OtpSentModel {
  const OtpSentModel({required this.mobile, required this.expiresIn});

  final String mobile;
  final int expiresIn;
}

class VerifiedLogin {
  const VerifiedLogin({required this.token, required this.session});

  final String token;
  final SessionModel session;
}

/// /api/v1 auth endpoints (server: AuthController). Throws [ApiException].
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._api);

  final ApiClient _api;

  Future<OtpSentModel> requestOtp(String mobile) async {
    final json = await _api.post('/auth/otp/request', {'mobile': mobile});

    return OtpSentModel(
      mobile: (json['mobile'] ?? mobile).toString(),
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 300,
    );
  }

  Future<VerifiedLogin> verifyOtp(String mobile, String code) async {
    final json = await _api.post('/auth/otp/verify', {
      'mobile': mobile,
      'code': code,
      'device_name': 'Nexora Tutor app',
    });

    return VerifiedLogin(
      token: json['token'].toString(),
      session: SessionModel.fromJson(json),
    );
  }

  Future<SessionModel> me() async => SessionModel.fromJson(await _api.get('/me'));

  Future<SessionModel> register(String name) async =>
      SessionModel.fromJson(await _api.post('/me/register', {'name': name}));

  Future<SessionModel> updateProfile(Map<String, dynamic> body) async =>
      SessionModel.fromJson(await _api.put('/me', body));

  Future<SessionModel> setImage(String kind, String? base64) async => SessionModel.fromJson(
        base64 == null ? await _api.delete('/me/$kind') : await _api.post('/me/$kind', {kind: base64}),
      );

  Future<String> sendEmailCode() async =>
      ((await _api.post('/me/email/send-code'))['message'] ?? 'Code sent.').toString();

  Future<SessionModel> verifyEmail(String code) async =>
      SessionModel.fromJson(await _api.post('/me/email/verify', {'code': code}));

  Future<SessionModel> requestSmsSender(String name) async =>
      SessionModel.fromJson(await _api.post('/me/sms-sender', {'sender_name': name, 'accept': true}));

  Future<SessionModel> uploadSmsReceipt(String base64) async =>
      SessionModel.fromJson(await _api.post('/me/sms-sender/receipt', {'receipt': base64}));

  Future<SessionModel> saveSettings({bool? printReceipts, bool? smsReceipts}) async =>
      SessionModel.fromJson(await _api.put('/me/settings', {
        if (printReceipts != null) 'print_receipts': printReceipts,
        if (smsReceipts != null) 'sms_receipts': smsReceipts,
      }));

  Future<SessionModel> readNotice(int id) async =>
      SessionModel.fromJson(await _api.post('/me/notices/$id/read'));

  Future<void> logout() => _api.post('/auth/logout');
}
