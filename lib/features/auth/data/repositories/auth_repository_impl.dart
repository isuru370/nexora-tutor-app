import '../../../../core/error/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/otp_sent.dart';
import '../../domain/entities/profile_form.dart';
import '../../domain/entities/session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/session_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({required this.remote, required this.local});

  final AuthRemoteDataSource remote;
  final AuthLocalDataSource local;

  @override
  Future<bool> isLoggedIn() => local.hasToken();

  @override
  Future<OtpSent> requestOtp(String mobile) => _guard(() async {
        final sent = await remote.requestOtp(mobile);
        return OtpSent(mobile: sent.mobile, expiresIn: sent.expiresIn);
      });

  @override
  Future<Session> verifyOtp({required String mobile, required String code}) => _guard(() async {
        final login = await remote.verifyOtp(mobile, code);
        await local.saveToken(login.token);
        await local.saveSession(login.session);
        return login.session;
      });

  @override
  Future<Session> getCurrentSession() => _guard(() async {
        final session = await remote.me();
        await local.saveSession(session);
        return session;
      });

  @override
  Future<Session?> getSavedSession() => local.getSession();

  @override
  Future<Session> register(String name) => _saved(() => remote.register(name));

  @override
  Future<Session> updateProfile(ProfileForm form) => _saved(() => remote.updateProfile(form.toJson()));

  @override
  Future<Session> setPhoto(String? base64) => _saved(() => remote.setImage('photo', base64));

  @override
  Future<Session> setLogo(String? base64) => _saved(() => remote.setImage('logo', base64));

  @override
  Future<String> sendEmailCode() => _guard(remote.sendEmailCode);

  @override
  Future<Session> verifyEmail(String code) => _saved(() => remote.verifyEmail(code));

  @override
  Future<Session> requestSmsSender(String name) => _saved(() => remote.requestSmsSender(name));

  @override
  Future<Session> requestAccountDeletion(String? reason) => _saved(() => remote.requestAccountDeletion(reason));

  @override
  Future<Session> cancelAccountDeletion() => _saved(() => remote.cancelAccountDeletion());

  @override
  Future<Session> uploadSmsReceipt(String base64) => _saved(() => remote.uploadSmsReceipt(base64));

  @override
  Future<Session> readNotice(int id) => _saved(() => remote.readNotice(id));

  @override
  Future<Session> saveSettings(Map<String, Object> changes) => _saved(() => remote.saveSettings(changes));

  /// Calls the server and keeps the new session on the phone
  Future<Session> _saved(Future<SessionModel> Function() call) => _guard(() async {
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

  /// ApiException (data layer) -> Failure (domain)
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiException catch (e) {
      throw Failure(e.message, type: _type(e));
    }
  }

  static FailureType _type(ApiException e) {
    final status = e.statusCode;
    if (status == null) return FailureType.network;
    if (status == 401) return FailureType.unauthorized;
    if (status == 403) return FailureType.forbidden;
    if (status == 422) return FailureType.validation;
    if (status == 429) return FailureType.tooManyRequests;
    // 502 / 503 / 504: server not reachable -> keep working offline
    if (status == 502 || status == 503 || status == 504) return FailureType.network;
    return FailureType.server;
  }
}
