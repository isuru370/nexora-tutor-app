import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/features/sms_sender/data/models/sms_balance.dart';
import 'package:nexora_tutor/features/profile/domain/usecases/profile_usecases.dart';
import 'package:nexora_tutor/features/profile/domain/repositories/profile_repository.dart';
import 'package:nexora_tutor/features/sms_sender/domain/usecases/sms_sender_usecases.dart';
import 'package:nexora_tutor/features/sms_sender/domain/repositories/sms_sender_repository.dart';
import 'package:nexora_tutor/features/settings/domain/usecases/settings_usecases.dart';
import 'package:nexora_tutor/features/settings/domain/repositories/settings_repository.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/auth/data/models/otp_sent.dart';
import 'package:nexora_tutor/features/profile/data/models/profile_form.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/domain/repositories/auth_repository.dart';
import 'package:nexora_tutor/features/auth/domain/usecases/auth_usecases.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/login_cubit.dart';

const _session = Session(
  stage: TutorStage.ready,
  user: SessionUser(id: 1, name: 'Saman', mobile: '94771234567', role: 'owner'),
  tenant: SessionTenant(id: 7, name: 'Saman Sir Maths', plan: 'standard', smsBalance: 0),
);

const _offline = Failure('No internet connection.', type: FailureType.network);

class FakeAuthRepository implements AuthRepository, ProfileRepository, SmsSenderRepository, SettingsRepository {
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

  Session afterProfile = _session;
  ProfileForm? savedForm;

  @override
  Future<Session> register(String name) async => _session;

  @override
  Future<Session> updateProfile(ProfileForm form) async {
    savedForm = form;
    return afterProfile;
  }

  @override
  Future<Session> setPhoto(String? base64) async => _session;

  @override
  Future<Session> setLogo(String? base64) async => _session;

  @override
  Future<String> sendEmailCode() async => 'sent';

  @override
  Future<Session> verifyEmail(String code) async => _session;

  @override
  Future<Session> requestSmsSender(String name) async => _session;

  String? deletionReason;

  @override
  Future<Session> requestAccountDeletion(String? reason) async {
    deletionReason = reason;
    return _session;
  }

  @override
  Future<Session> cancelAccountDeletion() async => _session;

  @override
  Future<Session> readNotice(int id) async => _session;

  @override
  Future<Session> uploadSmsReceipt(String base64) async => _session;

  @override
  Future<SmsBalance> balance() => throw UnimplementedError();

  @override
  Future<SmsBalance> topUp(double amount, String base64) => throw UnimplementedError();

  @override
  Future<Session> saveSettings(Map<String, Object> changes) async => _session;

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

  group('sign-up stages', () {
    Session at(TutorStage stage) => Session(stage: stage, user: _session.user, tenant: _session.tenant);

    test('each stage opens its screen', () {
      final cubit = _authCubit(FakeAuthRepository());

      cubit.loggedIn(at(TutorStage.register));
      expect(cubit.state.status, AuthStatus.register);
      cubit.profileSaved(at(TutorStage.profile));
      expect(cubit.state.status, AuthStatus.profile);
      cubit.profileSaved(at(TutorStage.pending));
      expect(cubit.state.status, AuthStatus.waiting);
      cubit.profileSaved(at(TutorStage.suspended));
      expect(cubit.state.status, AuthStatus.waiting);
      cubit.profileSaved(at(TutorStage.ready));
      expect(cubit.state.status, AuthStatus.loggedIn);
    });

    test('the profile form is checked on the phone', () async {
      final repo = FakeAuthRepository();
      final update = UpdateProfile(repo);
      const good = ProfileForm(
        name: 'Saman Perera',
        businessName: 'Saman Sir Maths',
        email: 'saman@example.com',
        whatsapp: '071 222 3334',
        subjects: ['Maths'],
      );

      await update(good);
      expect(repo.savedForm!.whatsapp, '94712223334');

      Future<void> bad(ProfileForm form) => expectLater(update(form), throwsA(isA<Failure>()));
      await bad(const ProfileForm(name: 'S', businessName: '', email: 'saman@example.com', subjects: ['Maths']));
      await bad(const ProfileForm(name: 'S', businessName: 'B', email: 'not-an-email', subjects: ['Maths']));
      await bad(const ProfileForm(name: 'S', businessName: 'B', email: 'a@b.lk', subjects: []));
      await bad(const ProfileForm(name: 'S', businessName: 'B', email: 'a@b.lk', whatsapp: '123', subjects: ['Maths']));
    });

    test('sender name and email code are checked on the phone', () async {
      final repo = FakeAuthRepository();
      await expectLater(RequestSmsSender(repo)('Saman Maths!', accepted: true), throwsA(isA<Failure>()));
      await expectLater(RequestSmsSender(repo)('12345', accepted: true), throwsA(isA<Failure>()));
      // 12 letters: too long
      await expectLater(RequestSmsSender(repo)('SamanMaths12', accepted: true), throwsA(isA<Failure>()));
      await RequestSmsSender(repo)('SamanMaths1', accepted: true);
      // Must accept the prices first
      await expectLater(RequestSmsSender(repo)('SamanMaths', accepted: false), throwsA(isA<Failure>()));
      await RequestSmsSender(repo)('SamanMaths', accepted: true);
      await expectLater(VerifyEmail(repo)('123'), throwsA(isA<Failure>()));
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

  test('receipt SMS needs an approved sender ID', () async {
    final repo = FakeAuthRepository();
    // _session has no sender ID
    expect(() => SaveSettings(repo)(_session, {'sms_receipts': true}), throwsA(isA<Failure>()));
    expect(() => SaveSettings(repo)(_session, {'sms_attendance': true}), throwsA(isA<Failure>()));
    expect(() => SaveSettings(repo)(_session, {'attendance_before_minutes': 900}), throwsA(isA<Failure>()));
    await SaveSettings(repo)(_session, {'print_receipts': true});
    await SaveSettings(repo)(_session, {'attendance_no_time_limit': true});
  });
}
