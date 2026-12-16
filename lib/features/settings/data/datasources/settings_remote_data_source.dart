import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';

/// /me/settings (throws [ApiException]); every call answers with the new session
class SettingsRemoteDataSource {
  const SettingsRemoteDataSource(this._api);

  final ApiClient _api;

  /// Server keys, e.g. {'sms_attendance': true, 'attendance_before_minutes': 30}
  Future<SessionModel> saveSettings(Map<String, Object> changes) async =>
      SessionModel.fromJson(await _api.put('/me/settings', changes));
}
