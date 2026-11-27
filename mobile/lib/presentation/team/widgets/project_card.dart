import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/phase_tag.dart';
import 'package:founder_os/presentation/team/widgets/stage_segments.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D2 kartı: ad ve evre etiketi; son durum satırı (avatar + insan dili);
/// aşama çubuğu; solda aşama yazısı, sağda göreli zaman.
class ProjectCard extends StatelessWidget {
  const ProjectCard({
    required this.project,
    required this.now,
    required this.onTap,
    super.key,
  });

  final TeamProjectSummary project;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadius.infoBox);
    final progress = stageProgress(project);
    final caption = stageProgressCaption(l, progress);
    final ago = project.phase == TeamPhase.working
        ? l.teamNow
        : agoText(l, project.lastEventAt ?? project.createdAt, now);
    final muted = AppTextStyles.label.copyWith(
      color: c.textMuted,
      fontWeight: FontWeight.w400,
    );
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
                _StatusLine(project: project),
                const SizedBox(height: AppSpacing.inner),
                StageSegments(progress: progress, showCaption: false),
                const SizedBox(height: AppSpacing.s),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: muted,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Text(ago, style: muted),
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

/// Son etkinlik varsa avatar ve cümlesi; yoksa fikir tek satır.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.project});

  final TeamProjectSummary project;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final activity = lastActivitySentence(l, project);
    final last = project.lastActivity;
    if (activity == null || last == null) {
      return Text(
        project.idea,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
      );
    }
    return Row(
      children: [
        AgentAvatar(agent: last.agent, size: AppAvatar.card),
        const SizedBox(width: AppSpacing.s),
        Expanded(
          child: Text(
            activity.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: activity.muted ? c.textMuted : c.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
