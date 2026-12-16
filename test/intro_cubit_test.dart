import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/features/intro/data/datasources/intro_local_data_source.dart';
import 'package:nexora_tutor/features/intro/data/repositories/intro_repository_impl.dart';
import 'package:nexora_tutor/features/intro/domain/usecases/intro_usecases.dart';
import 'package:nexora_tutor/core/storage/app_preferences.dart';
import 'package:nexora_tutor/features/intro/presentation/bloc/intro_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a new phone sees the intro', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = _cubit();

    await cubit.load();

    expect(cubit.state, isFalse);
  });

  test('the intro is shown only once', () async {
    SharedPreferences.setMockInitialValues({});
    await _cubit().finish();

    final next = _cubit();
    await next.load();

    expect(next.state, isTrue);
  });
}

IntroCubit _cubit() {
  final repo = IntroRepositoryImpl(IntroLocalDataSource(AppPreferences()));
  return IntroCubit(isSeen: IsIntroSeen(repo), finishIntro: FinishIntro(repo));
}
