import 'package:flutter/material.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Tonlu kutu, simge, tek cümle.
class InfoRow extends StatelessWidget {
  const InfoRow({
    required this.icon,
    required this.text,
    required this.tone,
    super.key,
  });

  final IconData icon;
  final String text;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = toneColors(AppColors.of(context), tone);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.listCard),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.inner,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.bodySmall.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
