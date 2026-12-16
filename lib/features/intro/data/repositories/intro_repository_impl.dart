import 'package:nexora_tutor/features/intro/data/datasources/intro_local_data_source.dart';
import 'package:nexora_tutor/features/intro/domain/repositories/intro_repository.dart';

class IntroRepositoryImpl implements IntroRepository {
  const IntroRepositoryImpl(this._local);

  final IntroLocalDataSource _local;

  @override
  Future<bool> isSeen() => _local.isSeen();

  @override
  Future<void> setSeen() => _local.setSeen();
}
