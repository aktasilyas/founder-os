import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/presentation/team/widgets/phase_tag.dart';
import 'package:founder_os/presentation/team/widgets/stage_segments.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D1 aktif proje kartı (karar beklemeyen): ad, etiket, aşama çubuğu.
class ActiveProjectCard extends StatelessWidget {
  const ActiveProjectCard({
    required this.project,
    required this.onTap,
    super.key,
  });

  final TeamProjectSummary project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.infoBox);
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        project.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    PhaseTag(project: project),
                  ],
                ),
                const SizedBox(height: AppSpacing.inner),
                StageSegments(
                  progress: stageProgress(project),
                  showCaption: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
