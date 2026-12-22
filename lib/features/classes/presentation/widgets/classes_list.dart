import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';
import 'package:nexora_tutor/features/classes/presentation/pages/class_detail_page.dart';

/// The classes on the home screen (as slivers for the home CustomScrollView).
class ClassesList extends StatelessWidget {
  const ClassesList({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ClassesCubit>().state;

    if (state.loading && state.classes.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return SliverList.list(
      children: [
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(state.error!, style: const TextStyle(color: AppColors.danger)),
          ),
        if (state.pendingCount > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '${state.pendingCount} saved on this phone, waiting for internet',
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
        if (state.classes.isEmpty) const _Empty(),
        for (final c in state.classes) _ClassCard(tutorClass: c),
      ],
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.tutorClass});

  final TutorClass tutorClass;

  @override
  Widget build(BuildContext context) {
    final c = tutorClass;
    final subtitle = [
      if (c.grade != null && c.grade!.isNotEmpty) 'Grade ${c.grade}',
      if (c.subject != null && c.subject!.isNotEmpty) c.subject!,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            // The class page is a new screen (no ClassesCubit there): reload
            // the list here when it closes, in case the class was edited
            final cubit = context.read<ClassesCubit>();
            await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassDetailPage(tutorClass: c)));
            cubit.load();
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(c.name, style: Theme.of(context).textTheme.titleMedium),
                    ),
                    if (!c.isSynced)
                      const Tooltip(
                        message: 'Waiting for internet',
                        child: Icon(Icons.cloud_upload_outlined, size: 20, color: AppColors.muted),
                      )
                    else if (c.nextSessionDate != null)
                      _Pill('Next ${DateFormat('EEE, d MMM').format(c.nextSessionDate!)}'),
                  ],
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: AppColors.muted)),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final cat in c.categories)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.navyLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${cat.name} · ${cat.daysSummary}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.navy),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: AppColors.cyanLight, borderRadius: BorderRadius.circular(20)),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.cyanDark),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.class_outlined, size: 40, color: AppColors.cyan),
          SizedBox(height: 12),
          Text('No classes yet', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
          SizedBox(height: 4),
          Text(
            'Tap "New class" to add your first class.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
