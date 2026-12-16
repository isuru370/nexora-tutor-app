import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/sms_sender/presentation/pages/sms_balance_page.dart';
import 'package:nexora_tutor/features/sms_sender/domain/usecases/sms_sender_usecases.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/image_pick.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/widgets/sms_status_card.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/widgets/sms_prices_card.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/widgets/sms_pay_card.dart';

/// One line for the profile / home: where the sender ID is now.
String senderStatusLabel(SessionTenant tenant) => switch (tenant.smsSenderStatus) {
      'approved' => 'Active: ${tenant.smsSenderName}',
      'requested' => 'Nexora is checking your receipt',
      'payment' => tenant.smsSenderNote != null ? 'Receipt not clear. Send again.' : 'Next: pay and send the receipt',
      'rejected' => 'Name not approved. Ask another.',
      _ => 'Send SMS in your class name',
    };

final _rs = NumberFormat('#,##0.00');
String _money(double? v) => v == null ? '—' : 'රු. ${_rs.format(v)}';

/// SMS sender ID: what it is and its prices (Sinhala) -> choose a name and
/// accept -> bank details and the receipt photo -> Nexora checks it.
class SmsSenderPage extends StatefulWidget {
  const SmsSenderPage({super.key});

  @override
  State<SmsSenderPage> createState() => _SmsSenderPageState();
}

class _SmsSenderPageState extends State<SmsSenderPage> {
  final _name = TextEditingController();
  bool _accepted = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final tenant = context.read<AuthCubit>().state.session?.tenant;
    if (tenant != null && tenant.smsSenderStatus != 'rejected') _name.text = tenant.smsSenderName ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<Session> Function() action, String done) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await action();
      if (!mounted) return;
      context.read<AuthCubit>().profileSaved(session);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() => _run(
        () => sl<RequestSmsSender>()(_name.text, accepted: _accepted),
        'හරි. දැන් ගෙවලා රිසිට්පත යවන්න.',
      );

  Future<void> _receipt() async {
    // Big enough to read the amount and the date
    final picked = await pickImage(context, canRemove: false, maxSide: 2000);
    if (picked is! ImagePicked || !mounted) return;
    await _run(() => sl<UploadSmsReceipt>()(picked.base64), 'රිසිට්පත Nexora ට යැව්වා.');
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthCubit>().state.session;
    if (session == null) return const Scaffold();

    final tenant = session.tenant;
    final status = tenant.smsSenderStatus;
    final canChoose = session.user.isOwner && ['none', 'rejected', 'payment'].contains(status);

    return Scaffold(
      appBar: AppBar(title: const Text('SMS Sender ID')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SmsStatusCard(tenant: tenant),
          if (status == 'approved') ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SmsBalancePage())),
              icon: const Icon(Icons.account_balance_wallet_outlined),
              label: Text('SMS ${tenant.smsBalance} ක් ඉතුරුයි · Top up'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            ErrorBox(_error!),
          ],

          // Pay + receipt
          if (status == 'payment' && session.user.isOwner) ...[
            const SizedBox(height: 16),
            SmsPayCard(pricing: session.smsPricing, senderName: tenant.smsSenderName ?? ''),
            const SizedBox(height: 12),
            const SmsReceiptRules(),
            const SizedBox(height: 12),
            LoadingButton(label: 'රිසිට්පතේ ඡායාරූපය යවන්න', loading: _busy, onPressed: _receipt),
          ],

          const SizedBox(height: 16),
          SmsPricesCard(pricing: session.smsPricing),

          // Name + accept
          if (canChoose) ...[
            const SizedBox(height: 16),
            SmsBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(status == 'payment' ? 'නම වෙනස් කරන්න' : 'ඔබට අවශ්‍ය නම', style: _title),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _name,
                    // Sri Lankan SMS networks: at most 11 letters
                    maxLength: RequestSmsSender.maxLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9 ]'))],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'SamanMaths',
                      counterText: '${_name.text.trim().length}/${RequestSmsSender.maxLength}',
                      counterStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _name.text.trim().length >= RequestSmsSender.maxLength ? Colors.orange.shade800 : AppColors.muted,
                      ),
                    ),
                  ),
                  const Text(
                    'උපරිම අකුරු 11 යි (අවම 2). ඉංග්‍රීසි අකුරු සහ ඉලක්කම් පමණයි. '
                    'SMS ජාලයන් අකුරු 11 කට වඩා දිග නම් පිළිගන්නේ නැහැ.',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  if (_name.text.trim().length >= RequestSmsSender.maxLength)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'අකුරු 11 ම පිරිලා. තවත් අකුරු දාන්න බැහැ.',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.orange.shade800),
                      ),
                    ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: _accepted,
                    onChanged: (v) => setState(() => _accepted = v ?? false),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      'මම ගාස්තු කියෙව්වා. Sender ID එකට එක් වරක් ${_money(session.smsPricing.senderIdFee)} ක් '
                      '(SMS සේවා ආයතනයේ ගාස්තුව) සහ හැම SMS එකකටම ඉහත ගාස්තුව ගෙවන්න එකඟයි.',
                      style: const TextStyle(fontSize: 14, color: AppColors.navy),
                    ),
                  ),
                  const SizedBox(height: 8),
                  LoadingButton(label: 'එකඟයි, ඊළඟට ගෙවන්න', loading: _busy, onPressed: _start),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

const _title = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.navy);

