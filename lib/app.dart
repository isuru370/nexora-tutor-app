import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/brand_header.dart';
import 'features/auth/presentation/bloc/auth_cubit.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/onboarding_page.dart';
import 'features/home/presentation/pages/home_page.dart';

class NexoraTutorApp extends StatelessWidget {
  const NexoraTutorApp({super.key, required this.authCubit});

  final AuthCubit authCubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: authCubit,
      child: MaterialApp(
        title: 'Nexora Tutor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const _AuthGate(),
      ),
    );
  }
}

/// Shows the right screen for the login state.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        return switch (state.status) {
          AuthStatus.checking => const _SplashPage(),
          AuthStatus.loggedOut => LoginPage(message: state.message),
          AuthStatus.onboarding => OnboardingPage(session: state.session!),
          AuthStatus.loggedIn => HomePage(session: state.session!, isOffline: state.isOffline),
          AuthStatus.offline => _OfflinePage(message: state.message),
        };
      },
    );
  }
}

class _SplashPage extends StatelessWidget {
  const _SplashPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Image.asset('assets/logo/logo.png', width: 160)),
    );
  }
}

class _OfflinePage extends StatelessWidget {
  const _OfflinePage({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BrandHeader(
                title: 'No internet',
                subtitle: 'Connect once so the app can load your account. After that it also works offline.',
              ),
              const SizedBox(height: 24),
              if (message != null) ...[
                Text(message!, style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 24),
              ],
              FilledButton(
                onPressed: () => context.read<AuthCubit>().refresh(),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
