import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/storage/app_preferences.dart';
import 'package:nexora_tutor/features/intro/presentation/bloc/intro_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a new phone sees the intro', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = IntroCubit(AppPreferences());

    await cubit.load();

    expect(cubit.state, isFalse);
  });

  test('the intro is shown only once', () async {
    SharedPreferences.setMockInitialValues({});
    await IntroCubit(AppPreferences()).finish();

    final next = IntroCubit(AppPreferences());
    await next.load();

    expect(next.state, isTrue);
  });
}
