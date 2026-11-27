import 'package:flutter/material.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D ekranlarında bölüm başlığı (15/21 SemiBold) ve sağında metin eylemi
/// ("Tüm adımlar (N)", "Tümü (n)").
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    required this.title,
    required this.action,
    required this.onAction,
    this.actionKey,
    super.key,
  });

  final String title;
  final String action;
  final VoidCallback onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
          ),
        ),
        TextButton(
          key: actionKey,
          onPressed: onAction,
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            foregroundColor: c.accentStrong,
            textStyle: AppTextStyles.label,
          ),
          child: Text(action),
        ),
      ],
    );
  }
}
