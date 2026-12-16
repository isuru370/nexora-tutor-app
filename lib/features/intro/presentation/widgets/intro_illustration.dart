import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';

/// A small card floating around the main circle ("Present", "Rs. 2,000 paid" ...)
class IntroChip {
  const IntroChip({
    required this.icon,
    required this.label,
    required this.alignment,
    this.color = AppColors.cyanDark,
  });

  final IconData icon;
  final String label;
  final Alignment alignment;
  final Color color;
}

/// Big gradient circle with an icon, soft rings and floating chips.
///
/// [float] runs 0 -> 1 forever (gentle up / down movement).
/// [pageOffset] is how far this slide is from the centre of the screen
/// (0 = fully shown), used for the parallax / fade while swiping.
class IntroIllustration extends StatelessWidget {
  const IntroIllustration({
    super.key,
    required this.icon,
    required this.chips,
    required this.float,
    required this.pageOffset,
  });

  final IconData icon;
  final List<IntroChip> chips;
  final Animation<double> float;
  final double pageOffset;

  @override
  Widget build(BuildContext context) {
    final visible = (1 - pageOffset.abs()).clamp(0.0, 1.0);

    return AspectRatio(
      aspectRatio: 1,
      child: AnimatedBuilder(
        animation: float,
        builder: (context, _) {
          final wave = math.sin(float.value * 2 * math.pi);

          return Stack(
            alignment: Alignment.center,
            children: [
              // Soft rings
              for (final size in [1.0, 0.78])
                FractionallySizedBox(
                  widthFactor: size * (0.92 + 0.08 * visible),
                  heightFactor: size * (0.92 + 0.08 * visible),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.cyan.withValues(alpha: size == 1.0 ? 0.08 : 0.14),
                    ),
                  ),
                ),

              // Main circle (moves a little against the swipe)
              Transform.translate(
                offset: Offset(pageOffset * 60, wave * 6),
                child: Transform.scale(
                  scale: 0.85 + 0.15 * visible,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    heightFactor: 0.5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.navy, AppColors.cyan],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.navy.withValues(alpha: 0.25),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Icon(icon, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Floating chips (each moves at its own rhythm, faster parallax)
              for (var i = 0; i < chips.length; i++)
                Align(
                  alignment: chips[i].alignment,
                  child: Transform.translate(
                    offset: Offset(
                      pageOffset * (110 + 40 * i),
                      math.sin((float.value + i * 0.33) * 2 * math.pi) * 8,
                    ),
                    child: Opacity(
                      opacity: visible,
                      child: _Chip(chips[i]),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.chip);

  final IntroChip chip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(chip.icon, size: 18, color: chip.color),
          const SizedBox(width: 6),
          Text(
            chip.label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}
