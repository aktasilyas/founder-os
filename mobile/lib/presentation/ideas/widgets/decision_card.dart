import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/ideas/widgets/verdict_selector.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Karara bağlanan fikrin karar kartı: karar etiketi ve tarihi, gerekçe,
/// varsa reddedilen alternatif ve yeniden bakma tarihi.
class DecisionCard extends StatelessWidget {
  const DecisionCard({
    required this.decision,
    required this.revisitAt,
    super.key,
  });

  final IdeaDecision decision;

  /// Yalnızca Park'ta dolu (UTC gün).
  final DateTime? revisitAt;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final rejected = decision.rejectedAlternative?.trim() ?? '';
    final revisit = revisitAt;
    final mutedLabel = AppTextStyles.label.copyWith(
      color: c.textMuted,
      fontWeight: FontWeight.w400,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  l.decisionCardTitle,
                  style: AppTextStyles.button.copyWith(color: c.textPrimary),
                ),
                const SizedBox(width: AppSpacing.s),
                StatusTag(
                  label: verdictLabel(l, decision.verdict),
                  tone: verdictTone(decision.verdict),
                  small: true,
                ),
                const Spacer(),
                Text(shortDate(decision.decidedAt), style: mutedLabel),
              ],
            ),
            const SizedBox(height: AppSpacing.titleGap),
            Text(
              decision.rationale,
              style: AppTextStyles.body.copyWith(color: c.textPrimary),
            ),
            if (rejected.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.inner),
              Text(l.decisionRejectedLabel, style: mutedLabel),
              const SizedBox(height: AppSpacing.xs),
              Text(
                rejected,
                style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
              ),
            ],
            if (revisit != null) ...[
              const SizedBox(height: AppSpacing.inner),
              Row(
                children: [
                  Icon(
                    LucideIcons.calendar,
                    size: AppIconSize.s,
                    color: c.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(
                      l.revisitOn(utcDate(revisit)),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
