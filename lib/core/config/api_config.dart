/// Server address.
///
/// Build / run with:
///   flutter run --dart-define=API_BASE_URL=https://tutor.nexorait.lk
///
/// Without it the Android emulator talks to `php artisan serve` on your PC
/// (10.0.2.2 is the PC as seen from the emulator).
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static String get apiUrl => '$baseUrl/api/v1';
}
