import 'package:nexora_tutor/core/storage/app_preferences.dart';

/// Has this phone seen the welcome slides? (kept on the phone)
class IntroLocalDataSource {
  const IntroLocalDataSource(this._preferences);

  final AppPreferences _preferences;

  Future<bool> isSeen() => _preferences.isIntroSeen();

  Future<void> setSeen() => _preferences.setIntroSeen();
}
