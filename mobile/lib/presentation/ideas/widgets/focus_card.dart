import 'package:flutter/material.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/importance_dots.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Araştırmadaki fikrin odak kartı. M1: etiket, önem, başlık, "Karar ver".
/// Dosya durumu satırı ve "Ajana ver" M2'de gelir.
class FocusCard extends StatelessWidget {
  const FocusCard({
    required this.idea,
    required this.onTap,
    required this.onDecide,
    super.key,
  });

  final Idea idea;
  final VoidCallback onTap;
  final VoidCallback onDecide;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadius.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.focusCard,
      ),
      child: Material(
        color: c.bgCard,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusTag(
                      label: l.statusResearching,
                      tone: StatusTone.research,
                    ),
                    const Spacer(),
                    ImportanceDots(idea.importance),
                  ],
                ),
                const SizedBox(height: AppSpacing.inner),
                Text(
                  idea.title,
                  style: AppTextStyles.focusTitle.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.m),
                SizedBox(
                  width: double.infinity,
                  child: SecondaryButton(label: l.decide, onPressed: onDecide),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
