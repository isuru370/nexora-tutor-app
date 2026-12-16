import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/image_pick.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/sms_sender/data/models/sms_balance.dart';
import 'package:nexora_tutor/features/sms_sender/domain/usecases/sms_sender_usecases.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/widgets/sms_balance_card.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/widgets/sms_history_list.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/widgets/sms_topup_form.dart';

/// SMS left, top-up (bank receipt) and history. Needs internet.
class SmsBalancePage extends StatefulWidget {
  const SmsBalancePage({super.key});

  @override
  State<SmsBalancePage> createState() => _SmsBalancePageState();
}

class _SmsBalancePageState extends State<SmsBalancePage> {
  SmsBalance? _sms;
  String? _error;
  bool _busy = false;
  String? _receipt;
  final _amount = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final sms = await sl<GetSmsBalance>()();
      if (mounted) setState(() => _sms = sms);
    } on Failure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _pick() async {
    final picked = await pickImage(context, canRemove: false, maxSide: 2000);
    if (picked is ImagePicked && mounted) setState(() => _receipt = picked.base64);
  }

  Future<void> _send() async {
    final now = _sms;
    if (now == null) return;
    setState(() => (_busy = true, _error = null));
    try {
      final sms = await sl<TopUpSms>()(now, _amount.text, _receipt);
      if (!mounted) return;
      setState(() => (_sms = sms, _receipt = null));
      _amount.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt sent to Nexora. The SMS are added when it is checked.')),
      );
    } on Failure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sms = _sms;
    final owner = context.watch<AuthCubit>().state.session?.user.isOwner ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('SMS balance')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            if (sms == null && _error == null)
              const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator())),
            if (_error != null) ...[
              ErrorBox(_error!),
              if (sms == null) TextButton(onPressed: _load, child: const Text('Try again')),
              const SizedBox(height: 12),
            ],
            if (sms != null) ...[
              SmsBalanceCard(sms: sms),
              const SizedBox(height: 16),
              if (owner && sms.canTopUp)
                if (sms.pending)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(14)),
                    child: const Text('Nexora is checking your receipt. The SMS are added when it is approved.',
                        style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600)),
                  )
                else
                  SmsTopupForm(
                    sms: sms,
                    amount: _amount,
                    receipt: _receipt,
                    busy: _busy,
                    onPickReceipt: _pick,
                    onSend: _send,
                  ),
              const SizedBox(height: 16),
              SmsHistoryList(sms: sms),
            ],
          ],
        ),
      ),
    );
  }
}
