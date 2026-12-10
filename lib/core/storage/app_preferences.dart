import 'package:shared_preferences/shared_preferences.dart';

/// Small, non-secret app settings (secrets go in TokenStorage).
class AppPreferences {
  static const _introSeenKey = 'intro_seen';

  Future<bool> isIntroSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_introSeenKey) ?? false;
  }

  Future<void> setIntroSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_introSeenKey, true);
  }
}
