import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/app.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/intro/presentation/bloc/intro_cubit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  initDependencies();

  final introCubit = sl<IntroCubit>()..load();
  final authCubit = sl<AuthCubit>()..start();

  runApp(NexoraTutorApp(authCubit: authCubit, introCubit: introCubit));
}
