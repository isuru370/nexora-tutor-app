import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/auth/domain/entities/otp_sent.dart';
import 'package:nexora_tutor/features/auth/domain/entities/session.dart';
import 'package:nexora_tutor/features/auth/domain/repositories/auth_repository.dart';
import 'package:nexora_tutor/features/auth/domain/usecases/auth_usecases.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/login_cubit.dart';

const _session = Session(
  needsOnboarding: false,
  user: SessionUser(id: 1, name: 'Saman', mobile: '94771234567', role: 'owner'),
  tenant: SessionTenant(id: 7, name: 'Saman Sir Maths', plan: 'trial', smsBalance: 0),
);

const _offline = Failure('No internet connection.', type: FailureType.network);

class FakeAuthRepository implements AuthRepository {
  bool token = false;
  Session? saved;
  Failure? meError;
  Failure? verifyError;
  String? sentTo;

  @override
  Future<bool> isLoggedIn() async => token;

  @override
  Future<Session?> getSavedSession() async => saved;

  @override
  Future<Session> getCurrentSession() async {
    if (meError != null) throw meError!;
    return _session;
  }

  @override
  Future<OtpSent> requestOtp(String mobile) async {
    sentTo = mobile;
    return OtpSent(mobile: mobile, expiresIn: 300);
  }

  @override
  Future<Session> verifyOtp({required String mobile, required String code}) async {
    if (verifyError != null) throw verifyError!;
    token = true;
    return _session;
  }

  @override
  Future<Session> updateProfile({required String name, required String businessName, String? subject}) async =>
      _session;

  @override
  Future<void> logout() async => token = false;

  @override
  Future<void> clearLocalSession() async => token = false;
}

AuthCubit _authCubit(AuthRepository repo) => AuthCubit(
      isLoggedIn: IsLoggedIn(repo),
      getSavedSession: GetSavedSession(repo),
      getCurrentSession: GetCurrentSession(repo),
      logout: Logout(repo),
      clearLocalSession: ClearLocalSession(repo),
    );

LoginCubit _loginCubit(AuthRepository repo) =>
    LoginCubit(requestOtp: RequestOtp(repo), verifyOtp: VerifyOtp(repo));

void main() {
  group('AuthCubit', () {
    test('no token shows the login screen', () async {
      final cubit = _authCubit(FakeAuthRepository());
      await cubit.start();
      expect(cubit.state.status, AuthStatus.loggedOut);
    });

    test('works offline with the session saved on the phone', () async {
      final repo = FakeAuthRepository()
        ..token = true
        ..saved = _session
        ..meError = _offline;
      final cubit = _authCubit(repo);

      await cubit.start();

      expect(cubit.state.status, AuthStatus.loggedIn);
      expect(cubit.state.isOffline, isTrue);
      expect(cubit.state.session, _session);
    });

    test('goes online again on retry', () async {
      final repo = FakeAuthRepository()
        ..token = true
        ..saved = _session
        ..meError = _offline;
      final cubit = _authCubit(repo);
      await cubit.start();

      repo.meError = null;
      await cubit.refresh();

      expect(cubit.state.isOffline, isFalse);
    });

    test('offline with nothing saved shows "Try again"', () async {
      final repo = FakeAuthRepository()
        ..token = true
        ..meError = _offline;
      final cubit = _authCubit(repo);

      await cubit.start();

      expect(cubit.state.status, AuthStatus.offline);
    });

    test('a token the server refused goes back to login', () async {
      final repo = FakeAuthRepository()
        ..token = true
        ..saved = _session
        ..meError = const Failure('Unauthenticated.', type: FailureType.unauthorized);
      final cubit = _authCubit(repo);

      await cubit.start();

      expect(cubit.state.status, AuthStatus.loggedOut);
      expect(repo.token, isFalse);
    });
  });

  group('LoginCubit', () {
    test('refuses a wrong number without calling the server', () async {
      final repo = FakeAuthRepository();
      final cubit = _loginCubit(repo);

      await cubit.sendCode('123');

      expect(cubit.state.error, isNotNull);
      expect(repo.sentTo, isNull);
      await cubit.close();
    });

    test('phone -> code -> session', () async {
      final repo = FakeAuthRepository();
      final cubit = _loginCubit(repo);

      await cubit.sendCode('077 123 4567');
      expect(repo.sentTo, '94771234567');
      expect(cubit.state.step, LoginStep.code);
      expect(cubit.state.resendIn, LoginCubit.resendSeconds);

      await cubit.verify('123456');
      expect(cubit.state.session, _session);
      await cubit.close();
    });

    test('a short code is refused on the phone', () async {
      final cubit = _loginCubit(FakeAuthRepository());

      await cubit.sendCode('0771234567');
      await cubit.verify('123');

      expect(cubit.state.error, 'Enter the 6-digit code from the SMS.');
      await cubit.close();
    });

    test('shows the server message for a wrong code', () async {
      final repo = FakeAuthRepository()
        ..verifyError = const Failure('Wrong code. 4 tries left.', type: FailureType.validation);
      final cubit = _loginCubit(repo);

      await cubit.sendCode('0771234567');
      await cubit.verify('000000');

      expect(cubit.state.error, 'Wrong code. 4 tries left.');
      expect(cubit.state.session, isNull);
      await cubit.close();
    });
  });
}
