import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/classes_list.dart';

/// The classes list.
class HomeClassesTab extends StatelessWidget {
  const HomeClassesTab({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: () => context.read<ClassesCubit>().load(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            sliver: SliverList.list(
              children: [
                Text('Your classes', style: text.titleMedium),
                const SizedBox(height: 12),
              ],
            ),
          ),
          const SliverPadding(
            // Room for the "New class" button
            padding: EdgeInsets.fromLTRB(20, 0, 20, 96),
            sliver: ClassesList(),
          ),
        ],
      ),
    );
  }
}
