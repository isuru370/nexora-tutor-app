import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Offline copies of the teacher's data (classes, pending saves ...).
///
/// Kept in secure storage, so it is encrypted on the phone and wiped
/// together with the login on logout (TokenStorage.delete).
class LocalCache {
  LocalCache([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<List<Map<String, dynamic>>> readList(String key) async {
    final raw = await _storage.read(key: key);
    if (raw == null) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {
      // broken copy: start again
    }
    return [];
  }

  Future<void> writeList(String key, List<Map<String, dynamic>> items) =>
      _storage.write(key: key, value: jsonEncode(items));
}
