import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';

/// "Your share %" for a class at an institute that keeps part of the fees.
/// Empty = 100% (no institute). Shows what Rs 1,000 becomes.
class ClassShareField extends StatelessWidget {
  const ClassShareField({super.key, required this.controller});

  final TextEditingController controller;

  /// The typed % (empty or bad = 100)
  static double parse(String text) {
    final v = double.tryParse(text.trim());
    return v == null ? 100 : v;
  }

  /// The field text for a class (100 = empty)
  static String text(double percent) => percent >= 100
      ? ''
      : (percent == percent.roundToDouble() ? percent.toInt().toString() : percent.toString());

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final p = parse(value.text);
        final split = p > 0 && p < 100;
        final tutor = (1000 * p / 100).round();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('tutor-percent'),
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                LengthLimitingTextInputFormatter(5),
              ],
              decoration: const InputDecoration(
                labelText: 'Your share (optional)',
                hintText: '100',
                suffixText: '%',
                prefixIcon: Icon(Icons.pie_chart_outline),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              split
                  ? 'Rs 1,000 fee: you Rs $tutor, institute Rs ${1000 - tutor}'
                  : 'For a class at an institute that keeps part of the fees, e.g. 80. Empty = 100% yours.',
              style: TextStyle(fontSize: 12, color: split ? AppColors.navy : AppColors.muted),
            ),
          ],
        );
      },
    );
  }
}
