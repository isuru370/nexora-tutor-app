import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';

/// ID cards from Nexora: Issued · Given · In stock · Replaced.
/// In stock below 15: call Nexora (the number can be copied).
class CardStockBanner extends StatelessWidget {
  const CardStockBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthCubit>().state.session;
    if (session == null || !session.user.isOwner) return const SizedBox.shrink();

    final stock = session.tenant.cardStock;
    final border = stock.low ? AppColors.danger.withValues(alpha: 0.35) : AppColors.border;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: stock.low ? AppColors.danger.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.badge_outlined, color: AppColors.navy, size: 18),
              ),
              const SizedBox(width: 6),
              _Count('In stock', stock.free, warn: stock.low, strong: true),
              _Count('Given', stock.given),
              _Count('Issued', stock.issued),
              _Count('Replaced', stock.replaced),
            ],
          ),
          if (stock.low) _LowStock(stock: stock),
        ],
      ),
    );
  }
}

/// One small number: "17 / In stock"
class _Count extends StatelessWidget {
  const _Count(this.label, this.value, {this.warn = false, this.strong = false});

  final String label;
  final int value;
  final bool warn;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final color = warn ? AppColors.danger : (strong ? AppColors.cyanDark : AppColors.navy);

    return Expanded(
      child: Column(
        children: [
          Text('$value', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _LowStock extends StatelessWidget {
  const _LowStock({required this.stock});

  final CardStock stock;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'කාඩ්පත් ${stock.lowLimit} කට වඩා අඩුයි. අලුත් කාඩ්පත් සඳහා Nexora අමතන්න: ${stock.contact}',
              style: const TextStyle(color: AppColors.danger, height: 1.4, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            tooltip: 'Copy number',
            icon: const Icon(Icons.copy, size: 18, color: AppColors.danger),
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
