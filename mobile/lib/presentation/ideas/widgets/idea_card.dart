import 'package:flutter/material.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_rules.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/importance_dots.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Havuz kartı: başlık, açıklamanın ilk satırı, önem, bekleme çipi.
class IdeaCard extends StatelessWidget {
  const IdeaCard({
    required this.idea,
    required this.now,
    required this.onTap,
    this.shortlistScore,
    super.key,
  });

  final Idea idea;
  final DateTime now;
  final VoidCallback onTap;

  /// Kısa listedeyse kanıt puanı (ALPHA-A3); değilse null, etiket yok.
  final int? shortlistScore;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadius.listCard);
    final pitch = idea.pitch.trim().split('\n').first.trim();
    final hoursLeft = cooldownHoursLeft(idea.pooledAt, now);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: c.bgCard,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.listCardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  idea.title,
                  style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
                ),
                if (pitch.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    pitch,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.inner),
                Row(
                  children: [
                    ImportanceDots(idea.importance),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.s,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (shortlistScore case final score?) ...[
                            StatusTag(
                              label: l.evidenceShortlist,
                              tone: StatusTone.go,
                              small: true,
                            ),
                            Text(
                              l.evidenceScore(score),
                              style: AppTextStyles.label.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                          if (hoursLeft > 0)
                            StatusTag(
                              label: l.cooldownChip(hoursLeft),
                              tone: StatusTone.hold,
                              small: true,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
