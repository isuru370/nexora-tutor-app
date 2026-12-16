import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/data/models/category_type.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/month_picker.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/class_form_fields.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/class_form_drafts.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/class_day_row.dart';

/// One category of the class form: name, months, days, fee type, fee options
class ClassCategoryCard extends StatelessWidget {
  const ClassCategoryCard({
    super.key,
    required this.category,
    required this.index,
    required this.types,
    required this.onRemove,
    required this.onNewType,
    required this.onRemoveType,
    required this.onRemoveOption,
    required this.onChanged,
  });

  final ClassFormCategoryDraft category;
  final int index;

  /// Category names to pick from (Theory, Revision...)
  final List<CategoryType> types;

  /// null: the only category, it cannot be removed
  final VoidCallback? onRemove;
  final VoidCallback onNewType;
  final ValueChanged<CategoryType> onRemoveType;
  final ValueChanged<ClassFormOptionDraft> onRemoveOption;
  final VoidCallback onChanged;

  /// Changes a draft, then the page redraws
  void _set(VoidCallback change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final c = category;
    final monthFormat = DateFormat('MMM yyyy');

    return ClassFormSection(
      key: c.key,
      title: c.name.text.trim().isEmpty ? 'Category ${index + 1}' : c.name.text.trim(),
      action: onRemove != null
          ? TextButton(
              onPressed: onRemove,
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('Remove'),
            )
          : null,
      children: [
        // Name
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final t in types)
              GestureDetector(
                onLongPress: () => onRemoveType(t),
                child: ChoiceChip(
                  label: Text(t.name),
                  avatar: t.isSynced ? null : const Icon(Icons.cloud_upload_outlined, size: 16),
                  selected: c.name.text == t.name,
                  onSelected: (_) => _set(() => c.name.text = t.name),
                ),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('New'),
              onPressed: onNewType,
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            'Tap "New" to add your own. Long press a name to remove it.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: c.name,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => _set(() {}),
          decoration: const InputDecoration(labelText: 'Category name'),
        ),
        const SizedBox(height: 16),

        // Months
        Row(
          children: [
            Expanded(
              child: ClassFormPickerField(
                label: 'From month',
                value: monthFormat.format(c.startMonth),
                icon: Icons.calendar_month_outlined,
                onTap: () async {
                  final picked = await showMonthPicker(context, initial: c.startMonth);
                  if (picked == null) return;
                  _set(() {
                    c.startMonth = picked;
                    if (c.endMonth.isBefore(picked)) c.endMonth = picked;
                  });
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ClassFormPickerField(
                label: 'To month',
                value: monthFormat.format(c.endMonth),
                icon: Icons.calendar_month_outlined,
                onTap: () async {
                  final picked = await showMonthPicker(context, initial: c.endMonth, first: c.startMonth);
                  if (picked != null) _set(() => c.endMonth = picked);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Days (one or more a week)
        const Text('Days and times', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
        const Text(
          'Add every day this category meets in a week.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        for (final d in c.days) ClassDayRow(category: c, day: d, onChanged: onChanged),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _set(() {
              final last = c.days.isEmpty ? null : c.days.last;
              c.days.add(ClassFormDayDraft(
                day: last == null ? 6 : (last.day % 7) + 1,
                start: last?.start ?? const TimeOfDay(hour: 8, minute: 0),
                end: last?.end ?? const TimeOfDay(hour: 10, minute: 0),
                hall: last?.hall.text ?? '',
              ));
            }),
            icon: const Icon(Icons.add),
            label: const Text('Add another day'),
          ),
        ),
        const SizedBox(height: 8),

        // Fee type
        const Text('How students pay', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final type in FeeType.values) ...[
              Expanded(
                child: ClassFormFeeTypeButton(
                  type: type,
                  selected: c.feeType == type,
                  onTap: () => _set(() => c.feeType = type),
                ),
              ),
              if (type != FeeType.values.last) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),

        // Fee options
        const Text('Fee options', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
        const Text(
          'E.g. Normal 2000, 50% discount 1000, With theory 1800. Tap the circle to pick the default.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        for (final o in c.options)
          Padding(
            key: o.key,
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Default',
                  onPressed: () => _set(() {
                    for (final other in c.options) {
                      other.isDefault = identical(other, o);
                    }
                  }),
                  icon: Icon(
                    o.isDefault ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: o.isDefault ? AppColors.cyan : AppColors.border,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: o.name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'Normal', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: o.amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    decoration: const InputDecoration(prefixText: 'Rs. ', hintText: '2000', isDense: true),
                  ),
                ),
                if (c.options.length > 1)
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: () => onRemoveOption(o),
                    icon: const Icon(Icons.close, color: AppColors.muted),
                  ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _set(() => c.options.add(ClassFormOptionDraft())),
            icon: const Icon(Icons.add),
            label: const Text('Add fee option'),
          ),
        ),
      ],
    );
  }
}
