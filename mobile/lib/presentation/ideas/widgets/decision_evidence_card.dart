import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Karar ekranında gösterilen en çok çelişen iddia sayısı.
const decisionContradictionLimit = 3;

/// Karar ekranı kanıt özeti (ALPHA-A4): sayılar ve en çok üç çelişen iddia.
/// Yükleniyorken boş, hata verirse tek satır uyarı.
class DecisionEvidenceCard extends StatelessWidget {
  const DecisionEvidenceCard({required this.evidence, super.key});

  final AsyncValue<List<Evidence>> evidence;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final muted = AppTextStyles.bodySmall.copyWith(color: c.textSecondary);
    final List<Widget> body;
    switch (evidence) {
      case AsyncError():
        body = [
          Text(
            l.decisionEvidenceError,
            style: AppTextStyles.bodySmall.copyWith(color: c.statusNoGoFg),
          ),
        ];
      case AsyncValue(:final value?):
        final summary = summarize(value);
        final contradicting = value
            .where((e) => e.polarity == Polarity.contradicts)
            .take(decisionContradictionLimit)
            .toList();
        body = [
          Text(
            value.isEmpty
                ? l.decisionEvidenceNone
                : l.decisionEvidenceCounts(
                    summary.supports,
                    summary.contradicts,
                    summary.score,
                  ),
            style: muted,
          ),
          if (contradicting.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.inner),
            Text(
              l.decisionEvidenceContradictsHeading,
              style: AppTextStyles.label.copyWith(color: c.textPrimary),
            ),
            for (final e in contradicting)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        LucideIcons.circle_minus,
                        size: AppIconSize.s,
                        color: c.statusNoGoFg,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(child: Text(e.claim, style: muted)),
                  ],
                ),
              ),
          ],
        ];
      default:
        body = const [];
    }
    return DecoratedBox(
      key: const ValueKey('decision-evidence'),
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.decisionEvidenceTitle,
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
            if (body.isNotEmpty) const SizedBox(height: AppSpacing.s),
            ...body,
          ],
        ),
      ),
    );
  }
}
