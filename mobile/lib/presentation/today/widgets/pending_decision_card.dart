import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/doc_summary.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/decision_card.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/team/widgets/phase_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// "Senden beklenen" cümlesi: rol, belge, öneri ve göreli zaman ("Şef
/// kapsamı yazdı ve “go” öneriyor. 3 dk önce"). Öneri okunamazsa cümlenin ikinci yarısı düşer;
/// ayrıntı yoksa (eski ya da okunamamış) öneri aranmaz.
String pendingSentence(
  AppLocalizations l,
  TeamProjectSummary project,
  TeamProject? detail,
  DateTime now,
) {
  final job = detail == null ? null : gateJob(detail);
  final merge = detail != null && job != null
      ? isMergeGate(detail, job)
      : project.gate == 'birlestirme' ||
            (project.gate != 'kapsam' && project.stage == TeamStage.review);
  final String? word;
  if (job == null) {
    word = null;
  } else if (merge) {
    word = switch (mergeSummary(reviewMarkdown: job.result).verdict) {
      Verdict.mergeable => l.verdictWordMergeable,
      Verdict.needsFix => l.verdictWordNeedsFix,
      null => null,
    };
  } else {
    word = switch (scopeSummary(job.result).recommendation) {
      Recommendation.go => l.recommendationWordGo,
      Recommendation.noGo => l.recommendationWordNoGo,
      Recommendation.unclear => l.recommendationWordUnclear,
      null => null,
    };
  }
  final sentence = switch ((merge, word)) {
    (true, final String w) => l.pendingReviewRecommends(w),
    (true, null) => l.pendingReviewWritten,
    (false, final String w) => l.pendingScopeRecommends(w),
    (false, null) => l.pendingScopeWritten,
  };
  final at = job?.updatedAt ?? project.lastEventAt ?? project.createdAt;
  return l.pendingWithTime(sentence, agoText(l, at, now));
}

/// D1 "Senden beklenen" kartı: ad, karar etiketi, cümle ve "Kararı ver".
class PendingDecisionCard extends StatelessWidget {
  const PendingDecisionCard({
    required this.project,
    required this.detail,
    required this.now,
    required this.onDecide,
    super.key,
  });

  final TeamProjectSummary project;
  final TeamProject? detail;
  final DateTime now;
  final VoidCallback onDecide;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return DetailCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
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
                  style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              PhaseTag(project: project),
            ],
          ),
          const SizedBox(height: AppSpacing.titleGap),
          Text(
            pendingSentence(l, project, detail, now),
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.group),
          PrimaryButton(label: l.todayDecide, onPressed: onDecide),
        ],
      ),
    );
  }
}
