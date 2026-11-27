import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/doc_summary.dart';
import 'package:founder_os/domain/team/merge_gate.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/team/widgets/phase_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// "Senden beklenen" cümlesi: rol, belge ve öneri ("Şef kapsamı yazdı ve
/// “go” öneriyor."). Göreli zaman ayrı satırdır ([pendingTime]; A38 madde 4).
/// Öneri okunamazsa cümlenin ikinci yarısı düşer; ayrıntı yoksa (eski ya da
/// okunamamış) öneri aranmaz. Plan kapısında cümle mimarındır ("Mimar · Planı
/// yazdı").
String pendingSentence(
  AppLocalizations l,
  TeamProjectSummary project,
  TeamProject? detail,
  DateTime now,
) {
  final job = detail == null ? null : gateJob(detail);
  final stage = job?.stage ?? project.stage;
  // Plan önce denetlenir (`decisionKind` ile aynı sıra); plan kapısında
  // kapsam özetinden öneri aranmaz.
  if (isPlanGate(project.gate, stage)) {
    return l.teamDotPair(agentName(l, 'mimar'), l.activityPlanFinished);
  }
  final merge = isMergeGate(project.gate, stage);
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
  return sentence;
}

/// Kartın göreli zamanı ("3 dk önce"): kapıdaki işin son değişimi, yoksa
/// projenin son olayı.
String pendingTime(
  AppLocalizations l,
  TeamProjectSummary project,
  TeamProject? detail,
  DateTime now,
) {
  final job = detail == null ? null : gateJob(detail);
  return agoText(
    l,
    job?.updatedAt ?? project.lastEventAt ?? project.createdAt,
    now,
  );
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
          const SizedBox(height: AppSpacing.xs),
          Text(
            pendingTime(l, project, detail, now),
            style: AppTextStyles.chip.copyWith(
              color: c.textMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: AppSpacing.group),
          PrimaryButton(label: l.todayDecide, onPressed: onDecide),
        ],
      ),
    );
  }
}
