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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
                    if (state.query.isNotEmpty) '${students.length} found' else '${state.students.length} students',
                    if (state.pendingCount > 0) '${state.pendingCount} waiting for internet',
                  ].join(' · '),
                  style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13),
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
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

/// One student: picture, name, grade + parent mobile, card number
class _StudentTile extends StatelessWidget {
  const _StudentTile({required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    final s = student;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            final cubit = context.read<StudentsCubit>();
            final changed = await Navigator.push<Student>(
              context,
              MaterialPageRoute(builder: (_) => StudentDetailPage(student: s)),
            );
            if (changed != null) cubit.updated(changed);
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Opacity(
              opacity: s.isActive ? 1 : 0.6,
              child: Row(
                children: [
                  StudentAvatar(student: s, size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.initialName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: AppColors.navy),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (s.grade != null) ...[
                              _Tag('Grade ${s.grade}', AppColors.cyanDark),
                              const SizedBox(width: 8),
                            ],
                            const Icon(Icons.phone_outlined, size: 13, color: AppColors.muted),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                Phone.display(s.guardianMobile),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        s.cardNumber,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.navy),
                      ),
                      if (!s.isActive || !s.isSynced) ...[
                        const SizedBox(height: 4),
                        !s.isSynced ? const _Tag('NOT SENT', AppColors.muted) : const _Tag('INACTIVE', AppColors.warning),
                      ],
                    ],
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.border),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      );
}
