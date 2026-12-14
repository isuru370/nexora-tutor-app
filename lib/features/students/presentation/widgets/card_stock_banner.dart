import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';

/// "ID cards in stock: 12". Below 15: call Nexora (number can be copied).
class CardStockBanner extends StatelessWidget {
  const CardStockBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthCubit>().state.session;
    if (session == null || !session.user.isOwner) return const SizedBox.shrink();

    final stock = session.tenant.cardStock;
    final color = stock.low ? AppColors.danger : AppColors.cyanDark;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.badge_outlined, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: 'ID cards in stock: ',
                    style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
                    children: [
                      TextSpan(text: '${stock.free}', style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                if (stock.low) ...[
                  const SizedBox(height: 4),
                  Text(
                    'කාඩ්පත් ${stock.lowLimit} කට වඩා අඩුයි. අලුත් කාඩ්පත් සඳහා Nexora අමතන්න: ${stock.contact}',
                    style: const TextStyle(color: AppColors.navy, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
          if (stock.low)
            IconButton(
              tooltip: 'Copy number',
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: stock.contact));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${stock.contact} copied.')));
              },
            ),
        ],
      ),
    );
  }
}
