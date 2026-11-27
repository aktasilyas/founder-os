import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/team/widgets/feature_parts.dart';
import 'package:founder_os/presentation/team/widgets/section_heading.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Yapım sırasında (plan onaylı) kart çizilir; plan öncesi aşamalarda yok.
const _prePlanStages = {TeamStage.research, TeamStage.scope, TeamStage.plan};

/// D12 kartı çizilecek mi: görünen madde var ve proje plan sonrasında.
bool showsRoadmapCard(TeamProject project) =>
    !_prePlanStages.contains(project.stage) &&
    featureProgress(project).isNotEmpty;

/// D12 "Yol haritası" bölümü: başlık, sağında "Tümü (n)" → D13; kartta süren
/// iş ortada olmak üzere en çok 3 satır (`roadmapWindow`). Satır: sıra rozeti
/// 28, ad ve durum satırı, ok; satıra dokunmak da D13'ü açar.
class RoadmapCard extends StatelessWidget {
  const RoadmapCard({required this.project, required this.onOpen, super.key});

  final TeamProject project;

  /// D13'ü açar.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = featureProgress(project);
    final window = roadmapWindow(rows);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          title: l.roadmapTitle,
          action: l.roadmapAll(rows.length),
          onAction: onOpen,
          actionKey: const ValueKey('roadmap-all'),
        ),
        const SizedBox(height: AppSpacing.xs),
        DetailCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.listCardPadding,
            vertical: AppSpacing.s,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final row in window)
                _Row(
                  key: ValueKey('roadmap-card-row-${row.feature.seq}'),
                  row: row,
                  projectStage: project.stage,
                  onTap: onOpen,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.row,
    required this.projectStage,
    required this.onTap,
    super.key,
  });

  final FeatureProgress row;
  final TeamStage projectStage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final (status, color) = featureStatusLine(l, c, row, projectStage);
    return TapRow(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
        child: Row(
          children: [
            FeatureSeqBadge(seq: row.feature.seq, status: row.status),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.feature.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  Text(
                    status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.chip.copyWith(
                      color: color,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s),
            Icon(
              LucideIcons.chevron_right,
              size: AppIconSize.m,
              color: c.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
