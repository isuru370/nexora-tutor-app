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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: stock.low ? AppColors.danger.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.badge_outlined, color: AppColors.navy, size: 20),
              SizedBox(width: 8),
              Text('ID cards', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Count('Issued', stock.issued),
              _Count('Given', stock.given),
              _Count('In stock', stock.free, warn: stock.low),
              _Count('Replaced', stock.replaced),
            ],
          ),
          if (stock.low) _LowStock(stock: stock),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value, {this.warn = false});

  final String label;
  final int value;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final color = warn ? AppColors.danger : AppColors.navy;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: warn ? AppColors.danger.withValues(alpha: 0.1) : AppColors.navyLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text('$value', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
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
