import 'package:flutter/material.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

enum StatusTone { research, pool, go, noGo, hold, neutral }

/// Ton -> (zemin, metin). Her durum etiketi metinlidir; renk tek başına
/// anlam taşımaz.
(Color, Color) toneColors(AppColors c, StatusTone tone) => switch (tone) {
  StatusTone.research => (c.statusResearchBg, c.statusResearchFg),
  StatusTone.pool => (c.statusPoolBg, c.statusPoolFg),
  StatusTone.go => (c.statusGoBg, c.statusGoFg),
  StatusTone.noGo => (c.statusNoGoBg, c.statusNoGoFg),
  StatusTone.hold => (c.statusHoldBg, c.statusHoldFg),
  StatusTone.neutral => (c.bgField, c.textSecondary),
};

class StatusTag extends StatelessWidget {
  const StatusTag({
    required this.label,
    required this.tone,
    this.small = false,
    super.key,
  });

  final String label;
  final StatusTone tone;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = toneColors(AppColors.of(context), tone);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: small ? AppSpacing.s : AppSpacing.titleGap,
          vertical: small ? 3 : AppSpacing.xs,
        ),
        child: Text(
          label,
          style: (small ? AppTextStyles.chip : AppTextStyles.label).copyWith(
            color: fg,
          ),
        ),
      ),
    );
  }
}
