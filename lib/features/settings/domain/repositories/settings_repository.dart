import 'package:nexora_tutor/features/auth/data/models/session.dart';

abstract class SettingsRepository {
  /// Settings page, server keys (needs internet)
  Future<Session> saveSettings(Map<String, Object> changes);
}
