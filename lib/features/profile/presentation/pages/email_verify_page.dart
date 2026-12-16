import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/profile/domain/usecases/profile_usecases.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';

/// Send a 6-digit code to the tutor's email and check it.
class EmailVerifyPage extends StatefulWidget {
  const EmailVerifyPage({super.key, required this.email});

  final String email;

  @override
  State<EmailVerifyPage> createState() => _EmailVerifyPageState();
}

class _EmailVerifyPageState extends State<EmailVerifyPage> {
  final _code = TextEditingController();
  bool _sending = false;
  bool _checking = false;
  bool _sent = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _send();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final message = await sl<SendEmailCode>()();
      if (!mounted) return;
      setState(() {
        _sent = true;
        _info = message;
      });
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verify() async {
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final session = await sl<VerifyEmail>()(_code.text);
      if (!mounted) return;
      context.read<AuthCubit>().profileSaved(session);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email verified.')));
      Navigator.pop(context);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify email')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          BrandHeader(
            title: 'Check your email',
            subtitle: _info ?? 'We send a 6-digit code to ${widget.email}.',
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            style: const TextStyle(fontSize: 28, letterSpacing: 12, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(hintText: '000000'),
            onChanged: (v) {
              if (v.length == 6 && !_checking) _verify();
            },
          ),
          const SizedBox(height: 16),
          if (_error != null) ...[
            ErrorBox(_error!),
            const SizedBox(height: 16),
          ],
          LoadingButton(label: 'Verify', loading: _checking, onPressed: _verify),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _sending ? null : _send,
            child: Text(_sending ? 'Sending...' : (_sent ? 'Send the code again' : 'Send code')),
          ),
          const Text(
            'Not there? Look in Spam / Promotions too.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
