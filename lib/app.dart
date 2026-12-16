import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/auth/presentation/pages/login_page.dart';
import 'package:nexora_tutor/features/home/presentation/pages/home_page.dart';
import 'package:nexora_tutor/features/intro/presentation/bloc/intro_cubit.dart';
import 'package:nexora_tutor/features/intro/presentation/pages/intro_page.dart';
import 'package:nexora_tutor/features/profile/presentation/pages/profile_page.dart';
import 'package:nexora_tutor/features/profile/presentation/pages/register_page.dart';
import 'package:nexora_tutor/features/profile/presentation/pages/waiting_page.dart';

class NexoraTutorApp extends StatelessWidget {
  const NexoraTutorApp({super.key, required this.authCubit, required this.introCubit});

  final AuthCubit authCubit;
  final IntroCubit introCubit;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: authCubit),
        BlocProvider.value(value: introCubit),
      ],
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
    final introSeen = context.watch<IntroCubit>().state;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final screen = switch (state.status) {
          AuthStatus.checking => const _SplashPage(),
          // First time on this phone: 3 welcome slides, then login
          AuthStatus.loggedOut when introSeen == null => const _SplashPage(),
          AuthStatus.loggedOut when introSeen == false => const IntroPage(),
          AuthStatus.loggedOut => LoginPage(message: state.message),
          AuthStatus.register => RegisterPage(session: state.session!),
          AuthStatus.profile => ProfilePage(session: state.session!),
          AuthStatus.waiting => WaitingPage(session: state.session!),
          AuthStatus.loggedIn => HomePage(session: state.session!, isOffline: state.isOffline),
          AuthStatus.offline => _OfflinePage(message: state.message),
        };

        // Soft fade between the main screens
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: KeyedSubtree(key: ValueKey(screen.runtimeType), child: screen),
        );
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
