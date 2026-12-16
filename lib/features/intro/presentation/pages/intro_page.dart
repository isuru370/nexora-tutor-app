import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/intro/presentation/bloc/intro_cubit.dart';
import 'package:nexora_tutor/features/intro/presentation/widgets/intro_illustration.dart';

class _Slide {
  const _Slide({
    required this.icon,
    required this.title,
    required this.body,
    required this.chips,
  });

  final IconData icon;
  final String title;
  final String body;
  final List<IntroChip> chips;
}

const _slides = [
  _Slide(
    icon: Icons.class_outlined,
    title: 'Create your classes',
    body: 'Add each class with its day, time and fee. Your timetable is ready in seconds.',
    chips: [
      IntroChip(icon: Icons.calendar_today_outlined, label: 'Grade 10 Maths', alignment: Alignment(-0.95, -0.55)),
      IntroChip(icon: Icons.schedule, label: 'Sat 8:00 AM', alignment: Alignment(0.95, 0.6)),
    ],
  ),
  _Slide(
    icon: Icons.qr_code_scanner,
    title: 'Attendance with one scan',
    body: 'Give every student a QR card. Scan it at the door and attendance is marked, even without internet.',
    chips: [
      IntroChip(
        icon: Icons.check_circle,
        label: 'Present',
        alignment: Alignment(0.9, -0.6),
        color: AppColors.success,
      ),
      IntroChip(icon: Icons.groups_outlined, label: '32 / 35 today', alignment: Alignment(-0.95, 0.62)),
    ],
  ),
  _Slide(
    icon: Icons.payments_outlined,
    title: 'Fees and SMS receipts',
    body: 'Mark a payment and the parent gets an SMS receipt. See who has not paid this month.',
    chips: [
      IntroChip(
        icon: Icons.verified_outlined,
        label: 'Rs. 2,000 paid',
        alignment: Alignment(-0.95, -0.58),
        color: AppColors.success,
      ),
      IntroChip(icon: Icons.sms_outlined, label: 'SMS sent', alignment: Alignment(0.92, 0.6)),
    ],
  ),
];

/// The 3 welcome slides, shown once before the first login.
class IntroPage extends StatefulWidget {
  const IntroPage({super.key});

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  int _index = 0;

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    _float.dispose();
    super.dispose();
  }

  /// Current page as a decimal while swiping (1.4 = between slide 2 and 3)
  double get _page =>
      _pages.hasClients && _pages.position.haveDimensions ? _pages.page ?? 0 : _index.toDouble();

  void _next() {
    if (_isLast) {
      context.read<IntroCubit>().finish();
      return;
    }
    _pages.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Logo + Skip
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
              child: Row(
                children: [
                  Image.asset('assets/logo/logo.png', height: 32),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: _isLast ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(
                      onPressed: _isLast ? null : () => context.read<IntroCubit>().finish(),
                      child: const Text('Skip'),
                    ),
                  ),
                ],
              ),
            ),

            // Slides
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];

                  return AnimatedBuilder(
                    animation: _pages,
                    builder: (context, _) {
                      final offset = (index - _page).clamp(-1.0, 1.0);
                      final visible = 1 - offset.abs();

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 340),
                                child: IntroIllustration(
                                  icon: slide.icon,
                                  chips: slide.chips,
                                  float: _float,
                                  pageOffset: offset,
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            // Text slides in a little behind the picture
                            Opacity(
                              opacity: visible,
                              child: Transform.translate(
                                offset: Offset(offset * 120, (1 - visible) * 16),
                                child: Column(
                                  children: [
                                    Text(
                                      slide.title,
                                      textAlign: TextAlign.center,
                                      style: text.headlineSmall,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      slide.body,
                                      textAlign: TextAlign.center,
                                      style: text.bodyLarge?.copyWith(
                                        color: AppColors.muted,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Dots + button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _slides.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 8,
                          width: i == _index ? 28 : 8,
                          decoration: BoxDecoration(
                            color: i == _index ? AppColors.cyan : AppColors.border,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _next,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        _isLast ? 'Get started' : 'Next',
                        key: ValueKey(_isLast),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
