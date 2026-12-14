import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/domain/usecases/auth_usecases.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../../../sms_sender/presentation/pages/sms_sender_page.dart';

/// Tutor settings: receipt printing and receipt SMS.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _busy = false;

  Future<void> _save({bool? print, bool? sms}) async {
    final auth = context.read<AuthCubit>();
    final current = auth.state.session;
    if (current == null) return;

    setState(() => _busy = true);
    try {
      final session = await sl<SaveSettings>()(current, printReceipts: print, smsReceipts: sms);
      auth.profileSaved(session);
    } on Failure catch (f) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthCubit>().state.session;
    if (session == null) return const Scaffold();
    final tenant = session.tenant;
    final hasSender = tenant.hasSenderId;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const Text('Receipts', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                // Print
                SwitchListTile(
                  value: tenant.printReceipts,
                  onChanged: _busy ? null : (on) => _save(print: on),
                  secondary: const Icon(Icons.print_outlined),
                  title: const Text('Print receipts'),
                  subtitle: const Text('ON: every receipt prints on the Bluetooth printer. OFF: shown on the screen only.'),
                ),
                const Divider(height: 1),

                // SMS (only with the tutor's own approved sender ID)
                SwitchListTile(
                  value: hasSender && tenant.smsReceipts,
                  onChanged: _busy || !hasSender ? null : (on) => _save(sms: on),
                  secondary: Icon(hasSender ? Icons.sms_outlined : Icons.lock_outline),
                  title: const Text('Receipt SMS to parents'),
                  subtitle: Text(
                    hasSender
                        ? 'Sent in your name: ${tenant.smsSenderName}'
                        : 'Locked: you need an approved SMS Sender ID.',
                  ),
                ),
                if (!hasSender)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(builder: (_) => const SmsSenderPage()),
                        ),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Get an SMS Sender ID'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Changing settings needs internet.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
