import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/presentation/bloc/students_cubit.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_detail_page.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/card_stock_banner.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_avatar.dart';

/// The students tab: search + list.
class StudentsView extends StatelessWidget {
  const StudentsView({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StudentsCubit>();
    final state = context.watch<StudentsCubit>().state;
    final students = state.filtered;

    return RefreshIndicator(
      onRefresh: cubit.load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            sliver: SliverList.list(
              children: [
                const CardStockBanner(),
                const SizedBox(height: 12),
                TextField(
                  onChanged: cubit.search,
                  decoration: const InputDecoration(
                    hintText: 'Search name, card or parent mobile',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  [
                    '${state.students.length} students',
                    if (state.pendingCount > 0) '${state.pendingCount} waiting for internet',
                  ].join(' · '),
                  style: const TextStyle(color: AppColors.muted),
                ),
                if (state.error != null) ...[
                  const SizedBox(height: 8),
                  Text(state.error!, style: const TextStyle(color: AppColors.danger)),
                ],
              ],
            ),
          ),
          if (state.loading && state.students.isEmpty)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (students.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  state.query.isEmpty ? 'No students yet. Tap "New student".' : 'No student found.',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
              sliver: SliverList.builder(
                itemCount: students.length,
                itemBuilder: (context, i) => _StudentTile(student: students[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _StudentTile extends StatelessWidget {
  const _StudentTile({required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    final s = student;

    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: () async {
        final cubit = context.read<StudentsCubit>();
        final changed = await Navigator.push<Student>(
          context,
          MaterialPageRoute(builder: (_) => StudentDetailPage(student: s)),
        );
        if (changed != null) cubit.updated(changed);
      },
      leading: StudentAvatar(student: s),
      title: Text(s.initialName, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
      subtitle: Text(
        [if (s.grade != null) 'Grade ${s.grade}', Phone.display(s.guardianMobile)].join(' · '),
        style: const TextStyle(color: AppColors.muted),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!s.isSynced)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(Icons.cloud_upload_outlined, size: 18, color: AppColors.muted),
            ),
          if (!s.isActive)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
              child: const Text('INACTIVE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.warning)),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(8)),
            child: Text(
              s.cardNumber,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.navy),
            ),
          ),
        ],
      ),
    );
  }
}
