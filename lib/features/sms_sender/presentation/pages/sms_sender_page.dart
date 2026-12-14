import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/image_pick.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../auth/domain/entities/session.dart';
import '../../../auth/domain/usecases/auth_usecases.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';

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
          _StatusCard(tenant: tenant),
          if (_error != null) ...[
            const SizedBox(height: 12),
            ErrorBox(_error!),
          ],

          // Pay + receipt
          if (status == 'payment' && session.user.isOwner) ...[
            const SizedBox(height: 16),
            _PayCard(pricing: session.smsPricing, senderName: tenant.smsSenderName ?? ''),
            const SizedBox(height: 12),
            const _ReceiptRules(),
            const SizedBox(height: 12),
            LoadingButton(label: 'රිසිට්පතේ ඡායාරූපය යවන්න', loading: _busy, onPressed: _receipt),
          ],

          const SizedBox(height: 16),
          _PricesCard(pricing: session.smsPricing),

          // Name + accept
          if (canChoose) ...[
            const SizedBox(height: 16),
            _Box(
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

class _Box extends StatelessWidget {
  const _Box({required this.child, this.color = Colors.white, this.border = AppColors.border});

  final Widget child;
  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }
}

/// Where the sender ID is now.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.tenant});

  final SessionTenant tenant;

  @override
  Widget build(BuildContext context) {
    final name = tenant.smsSenderName ?? '';
    final (Color color, IconData icon, String title, String? text) = switch (tenant.smsSenderStatus) {
      'approved' => (AppColors.success, Icons.verified_outlined, 'ඔබේ Sender ID එක අනුමතයි', 'දැන් SMS යන්නේ "$name" නමින්.'),
      'requested' => (
          AppColors.cyanDark,
          Icons.hourglass_top,
          'Nexora ඔබේ රිසිට්පත පරීක්ෂා කරනවා',
          'Sender ID: $name${tenant.smsReceipt?.uploadedAt != null ? '\nයැව්වේ ${DateFormat('d MMM y, h:mm a').format(tenant.smsReceipt!.uploadedAt!.toLocal())}' : ''}',
        ),
      'payment' => tenant.smsSenderNote != null
          ? (AppColors.danger, Icons.error_outline, 'ඔබ යැවූ රිසිට්පත පිළිගත නොහැක', '${tenant.smsSenderNote}\nකරුණාකර පැහැදිලි රිසිට්පතක් නැවත යවන්න.')
          : (Colors.orange.shade800, Icons.payments_outlined, 'ඊළඟට: ගෙවලා රිසිට්පත යවන්න', 'Sender ID: $name'),
      'rejected' => (AppColors.danger, Icons.block, '"$name" නම අනුමත වුණේ නැහැ', [tenant.smsSenderNote, 'වෙනත් නමක් පහළින් ඉල්ලන්න.'].whereType<String>().join('\n')),
      _ => (AppColors.navy, Icons.sms_outlined, 'දෙමාපියන්ට ඔබේ පන්තියේ නමින්ම SMS යවන්න', null),
    };

    return _Box(
      color: color.withValues(alpha: 0.07),
      border: color.withValues(alpha: 0.35),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: 15)),
                if (text != null) ...[
                  const SizedBox(height: 4),
                  Text(text, style: const TextStyle(color: AppColors.navy)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What a sender ID is, prices, and a message cost check.
class _PricesCard extends StatefulWidget {
  const _PricesCard({required this.pricing});

  final SmsPricing pricing;

  @override
  State<_PricesCard> createState() => _PricesCardState();
}

class _PricesCardState extends State<_PricesCard> {
  final _message = TextEditingController(text: "Dear parent, Kasun attended today's Maths class at 4.00 PM.");

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pricing;
    final cost = p.costOf(_message.text);

    return _Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sender ID එක කියන්නේ මොකක්ද?', style: _title),
          const SizedBox(height: 8),
          const Text(
            'ඔබ දෙමාපියන්ට SMS එකක් යවනකොට, ඒ SMS එක එවපු කෙනා විදිහට ඔවුන්ගේ ෆෝන් එකේ පෙනෙන නම තමයි Sender ID එක. '
            'උදාහරණයක් විදිහට "SamanMaths".',
            style: TextStyle(color: AppColors.navy, height: 1.5),
          ),
          const SizedBox(height: 14),
          _PriceRow('Sender ID (එක් වරක් පමණයි)', _money(p.senderIdFee), big: true),
          _PriceRow('ඉංග්‍රීසි SMS 1 (අකුරු 160 දක්වා)', _money(p.englishRate)),
          _PriceRow('සිංහල / දෙමළ SMS 1 (අකුරු 70 දක්වා)', _money(p.sinhalaOrEnglish)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'වැදගත්: ${_money(p.senderIdFee)} කියන්නේ Nexora පද්ධතියේ ගාස්තුවක් නොවේ. '
              'ඒක SMS සේවාව දෙන ආයතනය (දුරකථන ජාලය) ඔබේ Sender ID නම ලියාපදිංචි කරන්න අය කරන ගාස්තුවයි. '
              'ඒක ගෙවන්න තියෙන්නේ එක් වරක් පමණයි.',
              style: const TextStyle(color: AppColors.navy, height: 1.5),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'පණිවිඩය දිග නම් කොටස් කිහිපයකට බෙදී යනවා. එක කොටසකට ගාස්තුව එක SMS එකකට වගේමයි.',
            style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 14),
          const Text('පණිවිඩයක් ලියලා ගාස්තුව බලන්න', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
          const SizedBox(height: 6),
          TextField(
            controller: _message,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 6),
          Text(
            '${cost.unicode ? 'සිංහල / දෙමළ' : 'ඉංග්‍රීසි'} · අකුරු ${cost.letters} · SMS ${cost.parts} · '
            '${_money(cost.cost)} (එක් දෙමාපියෙකුට)',
            style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow(this.label, this.value, {this.big = false});

  final String label;
  final String value;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.navy))),
          Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: big ? 18 : 15)),
        ],
      ),
    );
  }
}

/// Bank account and the amount.
class _PayCard extends StatelessWidget {
  const _PayCard({required this.pricing, required this.senderName});

  final SmsPricing pricing;
  final String senderName;

  @override
  Widget build(BuildContext context) {
    final bank = pricing.bank;

    return _Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('1. මෙම ගිණුමට ගෙවන්න', style: _title),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ගෙවිය යුතු මුදල', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text(_money(pricing.senderIdFee), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!bank.isSet)
            const Text('බැංකු විස්තර තවම දාලා නැහැ. කරුණාකර Nexora අමතන්න.', style: TextStyle(color: AppColors.danger))
          else ...[
            _BankRow('බැංකුව', bank.bankName),
            _BankRow('ශාඛාව', bank.branch),
            _BankRow('ගිණුම් හිමියා', bank.accountName),
            _BankRow('ගිණුම් අංකය', bank.accountNumber, copy: true),
            const SizedBox(height: 8),
            Text(
              'ගෙවීමේ සටහනට (reference) "$senderName" ලියන්න.',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _BankRow extends StatelessWidget {
  const _BankRow(this.label, this.value, {this.copy = false});

  final String label;
  final String? value;
  final bool copy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(
            child: Text(
              value ?? '—',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy, fontSize: copy ? 17 : 15),
            ),
          ),
          if (copy && value != null)
            IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value!));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ගිණුම් අංකය copy කළා.')));
              },
            ),
        ],
      ),
    );
  }
}

class _ReceiptRules extends StatelessWidget {
  const _ReceiptRules();

  @override
  Widget build(BuildContext context) {
    return const _Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('2. රිසිට්පත යවන්න', style: _title),
          SizedBox(height: 8),
          Text(
            '• රිසිට්පතේ ගෙවූ මුදල, දිනය සහ ගිණුම් අංකය පැහැදිලිව පෙනෙන්න ඕනේ.\n'
            '• බොඳ වූ, අඳුරු හෝ කපා දැමූ ඡායාරූප පිළිගන්නේ නැහැ.\n'
            '• හොඳ එළියක තියලා, රිසිට්පත මුළුමනින්ම පෙනෙන්න ඡායාරූපය ගන්න.',
            style: TextStyle(color: AppColors.navy, height: 1.6),
          ),
        ],
      ),
    );
  }
}
