import 'package:nexora_tutor/core/storage/token_storage.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';

/// Token + last session on the phone (secure storage). Used offline.
class AuthLocalDataSource {
  const AuthLocalDataSource(this._storage);

  final TokenStorage _storage;

  Future<bool> hasToken() async => (await _storage.read()) != null;

  Future<void> saveToken(String token) => _storage.write(token);

  Future<SessionModel?> getSession() async {
    final json = await _storage.readSession();
    return json == null ? null : SessionModel.fromJson(json);
  }

  Future<void> saveSession(SessionModel session) => _storage.writeSession(session.toJson());

  Future<void> clear() => _storage.delete();
}
