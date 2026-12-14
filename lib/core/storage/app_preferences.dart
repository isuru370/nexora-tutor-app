import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Small, non-secret app settings (secrets go in TokenStorage).
class AppPreferences {
  static const _introSeenKey = 'intro_seen';
  static const _deviceCodeKey = 'device_code';
  static const _offlineReceiptKey = 'offline_receipt_number';

  Future<bool> isIntroSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_introSeenKey) ?? false;
  }

  Future<void> setIntroSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_introSeenKey, true);
  }

  /// 4 letters / numbers for this phone, made once (OFF-A7K2-0001)
  Future<String> deviceCode() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_deviceCodeKey);
    if (saved != null && saved.length == 4) return saved;

    // No 0/O or 1/I: easy to read on paper
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    final code = List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
    await prefs.setString(_deviceCodeKey, code);
    return code;
  }

  /// 1, 2, 3 ... (kept after logout, so a number is never used twice)
  Future<int> nextOfflineReceiptNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getInt(_offlineReceiptKey) ?? 0) + 1;
    await prefs.setInt(_offlineReceiptKey, next);
    return next;
  }
}
