import 'package:nexora_tutor/core/network/api_guard.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/auth/data/models/otp_sent.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/domain/repositories/auth_repository.dart';
import 'package:nexora_tutor/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:nexora_tutor/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({required this.remote, required this.local});

  final AuthRemoteDataSource remote;
  final AuthLocalDataSource local;

  @override
  Future<bool> isLoggedIn() => local.hasToken();

  @override
  Future<OtpSent> requestOtp(String mobile) => guardApi(() async {
        final sent = await remote.requestOtp(mobile);
        return OtpSent(mobile: sent.mobile, expiresIn: sent.expiresIn);
      });

  @override
  Future<Session> verifyOtp({required String mobile, required String code}) => guardApi(() async {
        final login = await remote.verifyOtp(mobile, code);
        await local.saveToken(login.token);
        await local.saveSession(login.session);
        return login.session;
      });

  @override
  Future<Session> getCurrentSession() => guardApi(() async {
        final session = await remote.me();
        await local.saveSession(session);
        return session;
      });

  @override
  Future<Session?> getSavedSession() => local.getSession();

  @override
  Future<Session> register(String name) => _saved(() => remote.register(name));

  @override
  Future<Session> readNotice(int id) => _saved(() => remote.readNotice(id));

  /// Calls the server and keeps the new session on the phone
  Future<Session> _saved(Future<SessionModel> Function() call) => guardApi(() async {
        final session = await call();
        await local.saveSession(session);
        return session;
      });

  @override
  Future<void> logout() async {
    try {
      await remote.logout();
    } on ApiException {
      // Logged out on the phone even when the server cannot be reached
    } finally {
      await local.clear();
    }
  }

  @override
  Future<void> clearLocalSession() => local.clear();
}
