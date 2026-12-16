import 'package:nexora_tutor/core/network/api_guard.dart';
import 'package:nexora_tutor/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';
import 'package:nexora_tutor/features/settings/data/datasources/settings_remote_data_source.dart';
import 'package:nexora_tutor/features/settings/domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl({required this.remote, required this.local});

  final SettingsRemoteDataSource remote;

  /// The session is kept on the phone after every change
  final AuthLocalDataSource local;

  @override
  Future<Session> saveSettings(Map<String, Object> changes) => _saved(() => remote.saveSettings(changes));


  Future<Session> _saved(Future<SessionModel> Function() call) => guardApi(() async {
        final session = await call();
        await local.saveSession(session);
        return session;
      });
}
