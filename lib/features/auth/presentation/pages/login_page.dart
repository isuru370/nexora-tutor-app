import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/login_cubit.dart';

/// Step 1: mobile number. Step 2: the code from the SMS.
class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.message});

  /// e.g. "Please log in again." after a 401
  final String? message;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LoginCubit>(),
      child: BlocConsumer<LoginCubit, LoginState>(
        listenWhen: (previous, current) => previous.session != current.session,
        listener: (context, state) {
          if (state.session != null) {
            context.read<AuthCubit>().loggedIn(state.session!);
          }
        },
        builder: (context, state) {
          return Scaffold(
            appBar: state.step == LoginStep.code
                ? AppBar(
                    leading: BackButton(
                      onPressed: () => context.read<LoginCubit>().changeNumber(),
                    ),
                  )
                : null,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: state.step == LoginStep.phone
                      ? _PhoneStep(key: const ValueKey('phone'), notice: message)
                      : const _CodeStep(key: ValueKey('code')),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PhoneStep extends StatefulWidget {
  const _PhoneStep({super.key, this.notice});

  final String? notice;

  @override
  State<_PhoneStep> createState() => _PhoneStepState();
}

class _PhoneStepState extends State<_PhoneStep> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<LoginCubit>().sendCode(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LoginCubit>().state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BrandHeader(
          title: 'Welcome to Nexora Tutor',
          subtitle: 'Enter your mobile number. We will send you a code by SMS.',
        ),
        const SizedBox(height: 32),
        if (widget.notice != null) ...[
          Text(widget.notice!, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _controller,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
            LengthLimitingTextInputFormatter(15),
          ],
          style: const TextStyle(fontSize: 18, letterSpacing: 1),
          decoration: const InputDecoration(
            labelText: 'Mobile number',
            hintText: '077 123 4567',
            prefixIcon: Icon(Icons.phone_iphone),
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        if (state.error != null) ...[
          ErrorBox(state.error!),
          const SizedBox(height: 16),
        ],
        LoadingButton(label: 'Send code', loading: state.loading, onPressed: _submit),
      ],
    );
  }
}

class _CodeStep extends StatefulWidget {
  const _CodeStep({super.key});

  @override
  State<_CodeStep> createState() => _CodeStepState();
}

class _CodeStepState extends State<_CodeStep> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    context.read<LoginCubit>().verify(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoginCubit>();
    final state = context.watch<LoginCubit>().state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BrandHeader(
          title: 'Enter the code',
          subtitle: 'We sent a 6-digit code to ${Phone.display(state.mobile)}.',
        ),
        const SizedBox(height: 32),
        TextField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          textAlign: TextAlign.center,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          style: const TextStyle(fontSize: 28, letterSpacing: 12, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(hintText: '000000', counterText: ''),
          onChanged: (value) {
            // Log in as soon as the 6th digit is typed (or auto-filled)
            if (value.length == 6 && !state.loading) _submit();
          },
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        if (state.error != null) ...[
          ErrorBox(state.error!),
          const SizedBox(height: 16),
        ],
        LoadingButton(label: 'Log in', loading: state.loading, onPressed: _submit),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: state.resendIn > 0 || state.loading
                  ? null
                  : () {
                      _controller.clear();
                      cubit.resend();
                    },
              child: Text(
                state.resendIn > 0 ? 'Send again in ${state.resendIn}s' : 'Send the code again',
              ),
            ),
            TextButton(
              onPressed: state.loading ? null : cubit.changeNumber,
              child: const Text('Change number'),
            ),
          ],
        ),
      ],
    );
  }
}
