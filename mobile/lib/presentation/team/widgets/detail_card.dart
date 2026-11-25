import 'package:flutter/material.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// P3 kartı: beyaz zemin, liste kartı köşesi ve gölgesi, isteğe bağlı başlık.
class DetailCard extends StatelessWidget {
  const DetailCard({required this.child, this.title, super.key});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final title = this.title;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.listCard),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.listCardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title,
                style: AppTextStyles.label.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: AppSpacing.inner),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
