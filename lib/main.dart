import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'features/auth/presentation/bloc/auth_cubit.dart';
import 'features/intro/presentation/bloc/intro_cubit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  initDependencies();

  final introCubit = sl<IntroCubit>()..load();
  final authCubit = sl<AuthCubit>()..start();

  runApp(NexoraTutorApp(authCubit: authCubit, introCubit: introCubit));
}
