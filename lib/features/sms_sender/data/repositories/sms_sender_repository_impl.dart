import 'package:nexora_tutor/core/network/api_guard.dart';
import 'package:nexora_tutor/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';
import 'package:nexora_tutor/features/sms_sender/data/datasources/sms_sender_remote_data_source.dart';
import 'package:nexora_tutor/features/sms_sender/data/models/sms_balance.dart';
import 'package:nexora_tutor/features/sms_sender/domain/repositories/sms_sender_repository.dart';

class SmsSenderRepositoryImpl implements SmsSenderRepository {
  const SmsSenderRepositoryImpl({required this.remote, required this.local});

  final SmsSenderRemoteDataSource remote;

  /// The session is kept on the phone after every change
  final AuthLocalDataSource local;

  @override
  Future<Session> requestSmsSender(String name) => _saved(() => remote.requestSmsSender(name));

  @override
  Future<Session> uploadSmsReceipt(String base64) => _saved(() => remote.uploadSmsReceipt(base64));

  @override
  Future<SmsBalance> balance() => guardApi(() async => SmsBalance.fromJson(await remote.balance()));

  @override
  Future<SmsBalance> topUp(double amount, String base64) =>
      guardApi(() async => SmsBalance.fromJson(await remote.topUp(amount, base64)));

  Future<Session> _saved(Future<SessionModel> Function() call) => guardApi(() async {
        final session = await call();
        await local.saveSession(session);
        return session;
      });
}
