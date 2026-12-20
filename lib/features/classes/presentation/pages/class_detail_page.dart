import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nexora_tutor/features/classes/presentation/pages/class_form_page.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';

/// One class: its categories, schedule and fee options.
/// (Students and attendance come here next.)
class ClassDetailPage extends StatelessWidget {
  const ClassDetailPage({super.key, required this.tutorClass});

  final TutorClass tutorClass;

  @override
  Widget build(BuildContext context) {
    final c = tutorClass;
    final text = Theme.of(context).textTheme;
    final subtitle = [
      if (c.grade != null && c.grade!.isNotEmpty) 'Grade ${c.grade}',
      if (c.subject != null && c.subject!.isNotEmpty) c.subject!,
      if (c.tutorPercent < 100) 'Your share ${c.tutorPercentLabel}',
      if (c.isSynced) '${c.sessionsCount} class days',
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(
        title: Text(c.name),
        actions: [
          // Edit (saved classes; needs internet)
          if (c.isSynced && c.id != null)
            IconButton(
              tooltip: 'Edit class',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final saved = await Navigator.push<TutorClass>(
                  context,
                  MaterialPageRoute(builder: (_) => ClassFormPage(existing: c)),
                );
                if (saved != null && context.mounted) {
                  context.read<ClassesCubit>().load();
                  Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => ClassDetailPage(tutorClass: saved)));
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (subtitle.isNotEmpty)
            Text(subtitle, style: text.bodyLarge?.copyWith(color: AppColors.muted)),
          if (!c.isSynced) ...[
            const SizedBox(height: 12),
            const _Notice(
              icon: Icons.cloud_upload_outlined,
              text: 'Saved on this phone. It will be sent when you are online, then the class days are made.',
            ),
          ],
          const SizedBox(height: 16),
          for (final category in c.categories) _CategoryCard(category: category),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category});

  final ClassCategory category;

  @override
  Widget build(BuildContext context) {
    final month = DateFormat('MMM yyyy');
    final money = NumberFormat('#,##0.00');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(category.name, style: Theme.of(context).textTheme.titleMedium)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.cyanLight, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  category.feeType == FeeType.monthly ? 'Monthly fee' : 'Pay per class',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.cyanDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Row('Months', '${month.format(category.startMonth)} – ${month.format(category.endMonth)}'),
          const SizedBox(height: 8),
          for (final s in category.schedules)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  Expanded(
                    child: Text(s.dayName, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
                  ),
                  Text(
                    [
                      '${s.startTime} – ${s.endTime}',
                      if (s.hall != null && s.hall!.isNotEmpty) s.hall!,
                    ].join(' · '),
                    style: const TextStyle(color: AppColors.navy),
                  ),
                ],
              ),
            ),
          const Divider(height: 24),
          for (final o in category.feeOptions)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      o.isDefault ? '${o.name}  (default)' : o.name,
                      style: const TextStyle(color: AppColors.navy),
                    ),
                  ),
                  Text(
                    'Rs. ${money.format(o.amount)}',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.navy))),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.navyMid),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.navy))),
        ],
      ),
    );
  }
}
