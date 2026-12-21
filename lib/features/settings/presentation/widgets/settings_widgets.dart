import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';

class SettingsHeading extends StatelessWidget {
  const SettingsHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
      );
}

class SettingsHint extends StatelessWidget {
  const SettingsHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      );
}

/// Students: "Inactive after 60 days"
class AutoInactiveCard extends StatelessWidget {
  const AutoInactiveCard({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Card(
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          secondary: const Icon(Icons.person_off_outlined),
          title: const Text('Inactive after 60 days'),
          subtitle: const Text('A student who does not come for 60 days becomes inactive (not deleted). '
              'Scanning the card makes them active again.'),
        ),
      );
}
