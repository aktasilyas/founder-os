import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Belgesi listelenen aşamalar, yeni → eski. Mimarın planı kapsamla
/// geliştirme arasındadır; görev tanımları (`spec`) listelenmez.
const _newestFirst = [
  TeamStage.review,
  TeamStage.verify,
  TeamStage.develop,
  TeamStage.plan,
  TeamStage.scope,
  TeamStage.research,
];

/// Projede sonucu olan aşamaların son işleri, yeni → eski.
List<TeamJob> documentJobs(TeamProject project) => [
  for (final stage in _newestFirst)
    if (lastJobOfStage(project, stage) case final job?
        when (job.result ?? '').trim().isNotEmpty)
      job,
];

/// D4, D5 ve bitmiş projede belgeler kartı: her belge bir satır (avatar 28,
/// ad, `<Rol> · <saat>`), dokununca D7. Belge yoksa çizilmez.
class DocumentsCard extends StatelessWidget {
  const DocumentsCard({required this.project, required this.onOpen, super.key});

  final TeamProject project;
  final ValueChanged<ProjectDocument> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final rows = <Widget>[];
    for (final job in documentJobs(project)) {
      final name = documentName(l, job.stage);
      final doc = documentForJob(l, project, job);
      if (name == null || doc == null) continue;
      final agent = stageAgent(job.stage);
      rows.add(
        TapRow(
          onTap: () => onOpen(doc),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
            child: Row(
              children: [
                AgentAvatar(agent: agent, size: AppAvatar.feed),
                const SizedBox(width: AppSpacing.inner),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: AppTextStyles.body.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        l.teamDotPair(
                          agentName(l, agent),
                          clockTime(job.updatedAt),
                        ),
                        style: AppTextStyles.chip.copyWith(
                          color: c.textMuted,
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
        ),
      );
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return DetailCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.listCardPadding,
        vertical: AppSpacing.s,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}
