import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The login token and the last known session, kept in the phone's secure
/// storage (Android Keystore / iOS Keychain).
///
/// The saved session lets the app open without internet: the teacher logs
/// in once (needs SMS), then can work offline.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_token';
  static const _sessionKey = 'auth_session';

  final FlutterSecureStorage _storage;

  String? _cached;

  /// The token if it was already read once (for image headers)
  String? get cachedToken => _cached;

  Future<String?> read() async => _cached ??= await _storage.read(key: _tokenKey);

  Future<void> write(String token) async {
    _cached = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<Map<String, dynamic>?> readSession() async {
    final raw = await _storage.read(key: _sessionKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeSession(Map<String, dynamic> session) =>
      _storage.write(key: _sessionKey, value: jsonEncode(session));

  /// Log out: forget the token, the saved session and every offline copy
  /// (classes ...) so the next teacher on this phone starts clean.
  Future<void> delete() async {
    _cached = null;
    await _storage.deleteAll();
  }
}
