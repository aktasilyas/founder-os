import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/decision_queue.dart';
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
/// “go” öneriyor."). Göreli zaman ayrı satırdır (A38 madde 4).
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

/// Kuyruk kaleminin cümlesi: K4'te kalite eşiği ve ilk nedeni ("Kalite eşiği
/// geçmedi: test eksik."), öbür kapılarda [pendingSentence].
String gateItemSentence(
  AppLocalizations l,
  DecisionQueueItem item,
  TeamProject? detail,
  DateTime now,
) {
  if (item.kind != DecisionKind.quality) {
    return pendingSentence(l, item.project, detail, now);
  }
  // Nokta metindedir; noktayla biten nedende ikincisi eklenmez.
  final reason = (item.qualityReason ?? '').trim();
  final bare = reason.endsWith('.')
      ? reason.substring(0, reason.length - 1)
      : reason;
  return bare.isEmpty
      ? l.pendingQualityFailed
      : l.pendingQualityFailedReason(bare);
}

/// D1 "Senden beklenen" kartı (kapı kalemi, K1–K4): ad, karar etiketi, cümle,
/// göreli zaman ve "Kararı ver". Ekran okuyucu metinleri tek etiket olarak
/// okur; düğme ayrı durur.
class PendingDecisionCard extends StatelessWidget {
  const PendingDecisionCard({
    required this.item,
    required this.detail,
    required this.now,
    required this.onDecide,
    super.key,
  });

  final DecisionQueueItem item;
  final TeamProject? detail;
  final DateTime now;
  final VoidCallback onDecide;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final project = item.project;
    final (tag, _) = phaseTagFor(l, project, detailed: false);
    final sentence = gateItemSentence(l, item, detail, now);
    final ago = agoText(l, item.waitingSince, now);
    return DetailCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            excludeSemantics: true,
            label: l.pendingCardSemantics(project.name, tag, sentence, ago),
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
                const SizedBox(height: AppSpacing.titleGap),
                Text(
                  sentence,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  ago,
                  style: AppTextStyles.chip.copyWith(
                    color: c.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.group),
          PrimaryButton(label: l.todayDecide, onPressed: onDecide),
        ],
      ),
    );
  }
}
