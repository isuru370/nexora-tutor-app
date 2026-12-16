import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';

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

  Future<SessionModel> readNotice(int id) async =>
      SessionModel.fromJson(await _api.post('/me/notices/$id/read'));

  Future<void> logout() => _api.post('/auth/logout');
}
