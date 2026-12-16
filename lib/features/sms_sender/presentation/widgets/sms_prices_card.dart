import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/widgets/sms_status_card.dart';

final _rs = NumberFormat('#,##0.00');

String _money(double? v) => v == null ? '—' : 'රු. ${_rs.format(v)}';

const _title = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.navy);

/// What a sender ID is, prices, and a message cost check.
class SmsPricesCard extends StatefulWidget {
  const SmsPricesCard({super.key, required this.pricing});

  final SmsPricing pricing;

  @override
  State<SmsPricesCard> createState() => _SmsPricesCardState();
}

class _SmsPricesCardState extends State<SmsPricesCard> {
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

    return SmsBox(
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
          SmsPriceRow('Sender ID (එක් වරක් පමණයි)', _money(p.senderIdFee), big: true),
          SmsPriceRow('ඉංග්‍රීසි SMS 1 (අකුරු 160 දක්වා)', _money(p.englishRate)),
          SmsPriceRow('සිංහල / දෙමළ SMS 1 (අකුරු 70 දක්වා)', _money(p.sinhalaOrEnglish)),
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

class SmsPriceRow extends StatelessWidget {
  const SmsPriceRow(this.label, this.value, {super.key, this.big = false});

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
