import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/sms_sender/data/models/sms_balance.dart';
import 'package:nexora_tutor/features/sms_sender/domain/repositories/sms_sender_repository.dart';
import 'package:nexora_tutor/features/sms_sender/domain/usecases/sms_sender_usecases.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/pages/sms_balance_page.dart';

Map<String, dynamic> _json({int balance = 1399, bool pending = false}) => {
      'balance': balance,
      'rate': 0.7,
      'min': 500,
      'low': balance < 50,
      'can_top_up': true,
      'pending': pending,
      'bank': {'bank_name': 'Commercial Bank', 'branch': 'Gampaha', 'account_name': 'Nexora IT', 'account_number': '8001234567'},
      'topups': [
        {'amount': 1000, 'sms': 1428, 'status': 'approved', 'note': null, 'uploaded_at': '2026-12-16T04:31:00Z'},
      ],
      'history': [
        {'type': 'send', 'sms': -1, 'balance': 1399, 'what': 'receipt', 'reference': 'RCE-01482', 'at': '2026-12-16T04:40:00Z'},
        {'type': 'topup', 'sms': 1428, 'balance': 1428, 'what': null, 'reference': 'topup-1', 'at': '2026-12-16T04:35:00Z'},
      ],
    };

class _Repo implements SmsSenderRepository {
  double? paid;

  @override
  Future<SmsBalance> balance() async => SmsBalance.fromJson(_json());

  @override
  Future<SmsBalance> topUp(double amount, String base64) async {
    paid = amount;
    return SmsBalance.fromJson(_json(pending: true));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends Cubit<AuthState> implements AuthCubit {
  _Auth(Session s) : super(AuthState(AuthStatus.loggedIn, session: s));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Rs. 1000 at Rs. 0.70 is 1428 SMS; history labels', () {
    final sms = SmsBalance.fromJson(_json());
    expect(sms.smsFor(1000), 1428);
    expect(sms.smsFor(500), 714);
    expect(sms.smsFor(0.69), 0);
    expect(sms.history.first.label, 'Receipt SMS');
    expect(sms.history.last.label, 'Top-up');
    expect(sms.bank.accountNumber, '8001234567');
  });

  test('top-up: amount and receipt are checked on the phone', () async {
    final repo = _Repo();
    final now = SmsBalance.fromJson(_json());
    final topUp = TopUpSms(repo);

    expect(() => topUp(now, '', 'x'), throwsA(isA<Failure>()));
    expect(() => topUp(now, '100', 'x'), throwsA(isA<Failure>()));
    expect(() => topUp(now, '1000', null), throwsA(isA<Failure>()));
    final after = await topUp(now, '1,000', 'x');
    expect(repo.paid, 1000);
    expect(after.pending, isTrue);
  });

  testWidgets('the page shows the SMS left and the SMS a payment buys', (tester) async {
    await sl.reset();
    final repo = _Repo();
    sl.registerLazySingleton(() => GetSmsBalance(repo));
    sl.registerLazySingleton(() => TopUpSms(repo));

    await tester.pumpWidget(BlocProvider<AuthCubit>(
      create: (_) => _Auth(const Session(
        stage: TutorStage.ready,
        user: SessionUser(id: 1, name: 'Saman', mobile: '94771234567', role: 'owner'),
        tenant: SessionTenant(id: 1, name: 'Saman Sir', plan: 'standard', smsBalance: 1399),
      )),
      child: const MaterialApp(home: SmsBalancePage()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('1,399'), findsOneWidget);
    expect(find.textContaining('8001234567'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '1000');
    await tester.pump();
    expect(find.text('SMS you get: 1,428'), findsOneWidget);

    await tester.dragUntilVisible(find.text('Receipt SMS · RCE-01482'), find.byType(ListView), const Offset(0, -300));
    expect(find.text('Receipt SMS · RCE-01482'), findsOneWidget);
  });
}
