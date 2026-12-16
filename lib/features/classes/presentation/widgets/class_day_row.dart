import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/class_form_fields.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/class_form_drafts.dart';

/// One day of a category: day, start, end, hall
class ClassDayRow extends StatelessWidget {
  const ClassDayRow({super.key, required this.category, required this.day, required this.onChanged});

  final ClassFormCategoryDraft category;
  final ClassFormDayDraft day;
  final VoidCallback onChanged;

  /// Changes a draft, then the page redraws
  void _set(VoidCallback change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final c = category;
    final d = day;
    return Container(
      key: d.key,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: d.day,
                  decoration: const InputDecoration(labelText: 'Day', isDense: true),
                  items: [
                    for (var day = 1; day <= 7; day++)
                      DropdownMenuItem(value: day, child: Text(ClassSchedule.dayNames[day - 1])),
                  ],
                  onChanged: (value) => _set(() => d.day = value ?? d.day),
                ),
              ),
              if (c.days.length > 1)
                IconButton(
                  tooltip: 'Remove day',
                  onPressed: () {
                    _set(() => c.days.remove(d));
                    d.dispose();
                  },
                  icon: const Icon(Icons.close, color: AppColors.muted),
                )
              else
                const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  child: ClassFormPickerField(
                    label: 'Start',
                    value: d.start.format(context),
                    icon: Icons.schedule,
                    onTap: () async {
                      final picked = await showTimePicker(context: context, initialTime: d.start);
                          if (picked != null) _set(() => d.start = picked);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClassFormPickerField(
                    label: 'End',
                    value: d.end.format(context),
                    icon: Icons.schedule,
                    onTap: () async {
                      final picked = await showTimePicker(context: context, initialTime: d.end);
                          if (picked != null) _set(() => d.end = picked);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextField(
              controller: d.hall,
              decoration: const InputDecoration(labelText: 'Hall (optional)', hintText: 'Hall A', isDense: true),
            ),
          ),
        ],
      ),
    );
  }
}
