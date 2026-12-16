import 'package:nexora_tutor/core/network/api_guard.dart';
import 'package:nexora_tutor/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';
import 'package:nexora_tutor/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:nexora_tutor/features/profile/data/models/profile_form.dart';
import 'package:nexora_tutor/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl({required this.remote, required this.local});

  final ProfileRemoteDataSource remote;

  /// The session is kept on the phone after every change
  final AuthLocalDataSource local;

  @override
  Future<Session> updateProfile(ProfileForm form) => _saved(() => remote.updateProfile(form.toJson()));

  @override
  Future<Session> setPhoto(String? base64) => _saved(() => remote.setImage('photo', base64));

  @override
  Future<Session> setLogo(String? base64) => _saved(() => remote.setImage('logo', base64));

  @override
  Future<String> sendEmailCode() => guardApi(remote.sendEmailCode);

  @override
  Future<Session> verifyEmail(String code) => _saved(() => remote.verifyEmail(code));

  @override
  Future<Session> requestAccountDeletion(String? reason) => _saved(() => remote.requestAccountDeletion(reason));

  @override
  Future<Session> cancelAccountDeletion() => _saved(() => remote.cancelAccountDeletion());


  Future<Session> _saved(Future<SessionModel> Function() call) => guardApi(() async {
        final session = await call();
        await local.saveSession(session);
        return session;
      });
}
