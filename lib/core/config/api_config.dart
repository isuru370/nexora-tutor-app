import 'package:flutter/foundation.dart';

/// Server address.
///
///   Release (Play Store) build: https://tutor.nexorait.lk
///   Debug run: the Android emulator talks to `php artisan serve` on your PC
///   (10.0.2.2 is the PC as seen from the emulator).
///
/// Any build can be pointed somewhere else:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8000
class ApiConfig {
  ApiConfig._();

  static const String liveUrl = 'https://tutor.nexorait.lk';

  static const String _given = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl => _given.isNotEmpty ? _given : (kReleaseMode ? liveUrl : 'http://10.0.2.2:8000');

  static String get apiUrl => '$baseUrl/api/v1';
}
