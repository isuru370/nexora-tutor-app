import 'package:nexora_tutor/features/intro/domain/repositories/intro_repository.dart';

class IsIntroSeen {
  const IsIntroSeen(this._repository);

  final IntroRepository _repository;

  Future<bool> call() => _repository.isSeen();
}

class FinishIntro {
  const FinishIntro(this._repository);

  final IntroRepository _repository;

  Future<void> call() => _repository.setSeen();
}
