import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'features/auth/presentation/bloc/auth_cubit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  initDependencies();

  final authCubit = sl<AuthCubit>()..start();

  runApp(NexoraTutorApp(authCubit: authCubit));
}
