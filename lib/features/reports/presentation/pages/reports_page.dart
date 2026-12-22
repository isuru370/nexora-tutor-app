import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/class_attendance_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/class_report_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/day_attendance_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/day_collection_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/monthly_profit_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/web_report_page.dart';

/// Drawer "Reports": the class sheet on the phone, the rest from the web.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  static const _web = [
    ('ATTENDANCE', Icons.summarize_outlined, 'Class summary', 'Every class this month', '/reports/summary'),
    ('ATTENDANCE', Icons.event_available_outlined, 'Attendance sheet', 'Class days in a date range', '/reports/daily-attendance'),
    ('MONEY', Icons.account_balance_wallet_outlined, 'Monthly income', 'Income, expenses and profit', '/reports/income'),
    ('MONEY', Icons.today_outlined, 'Daily income', 'Money day by day', '/reports/daily-income'),
    ('MONEY', Icons.money_off_outlined, 'Fee dues', 'Who has not paid', '/reports/dues'),
    ('MONEY', Icons.badge_outlined, 'Admissions', 'Paid and not paid this month', '/unpaid-admissions'),
    ('MONEY', Icons.credit_card, 'Card replace', 'Cards replaced', '/cards/report'),
    ('STUDENTS', Icons.groups_outlined, 'Students by class', 'Every class with its students', '/reports/students'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _Tile(
            icon: Icons.fact_check_outlined,
            title: 'Class attendance & fees',
            subtitle: 'Each student: days present, paid or not · PDF · works offline',
            primary: true,
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ClassReportPage())),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 18, 4, 6),
            child: Text('QUICK · NEEDS INTERNET',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppColors.muted)),
          ),
          _Tile(
            key: const Key('report-day-attendance'),
            icon: Icons.how_to_reg_outlined,
            title: 'Daily attendance',
            subtitle: 'One day: each class, present and absent',
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const DayAttendancePage())),
          ),
          _Tile(
            key: const Key('report-class-attendance'),
            icon: Icons.leaderboard_outlined,
            title: 'Class attendance',
            subtitle: 'A month or dates: most present first',
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ClassAttendancePage())),
          ),
          _Tile(
            key: const Key('report-monthly-profit'),
            icon: Icons.account_balance_wallet_outlined,
            title: 'Monthly profit',
            subtitle: 'Fees paid %, institute share, expenses, profit · PDF',
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const MonthlyProfitPage())),
          ),
          _Tile(
            key: const Key('report-day-collection'),
            icon: Icons.point_of_sale_outlined,
            title: 'Daily collection',
            subtitle: 'One day: money taken and receipts',
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const DayCollectionPage())),
          ),
          for (var i = 0; i < _web.length; i++) ...[
            // A heading where the group changes
            if (i == 0 || _web[i].$1 != _web[i - 1].$1)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
                child: Text(_web[i].$1,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppColors.muted)),
              ),
            _Tile(
              icon: _web[i].$2,
              title: _web[i].$3,
              subtitle: _web[i].$4,
              trailing: const Icon(Icons.public, size: 16, color: AppColors.muted),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => WebReportPage(title: _web[i].$3, path: _web[i].$5)),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 16, 4, 0),
            child: Text('🌐 These open the web report and need the internet. Excel / PDF: use the website.',
                style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap, this.primary = false, this.trailing});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool primary;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Material(
          color: primary ? AppColors.navy : Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: primary ? null : Border.all(color: AppColors.border),
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: primary ? Colors.white.withValues(alpha: 0.12) : AppColors.cyanLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: primary ? AppColors.cyan : AppColors.cyanDark),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: primary ? Colors.white : AppColors.navy)),
                    Text(subtitle, style: TextStyle(fontSize: 12, color: primary ? Colors.white70 : AppColors.muted)),
                  ]),
                ),
                trailing ?? Icon(Icons.chevron_right, color: primary ? Colors.white70 : AppColors.muted),
              ]),
            ),
          ),
        ),
      );
}
