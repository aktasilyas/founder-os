import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/doc_summary.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Birleştirme kapısı mı: kapı adı `birlestirme`; ad bilinmiyorsa işin
/// aşaması `review`.
bool isMergeGate(TeamProject project, TeamJob job) =>
    project.gate == 'birlestirme' ||
    (project.gate != 'kapsam' && job.stage == TeamStage.review);

/// D4 ve D5 karar kartı. Özet belgenin başlıklarından çıkarılır; bulunamayan
/// parça çizilmez, kart yine çalışır. Eylemler kartta değil, eylem
/// çubuğundadır.
class DecisionCard extends StatelessWidget {
  const DecisionCard({
    required this.project,
    required this.job,
    required this.onReadScope,
    super.key,
  });

  final TeamProject project;

  /// Kapıda bekleyen iş.
  final TeamJob job;

  /// Kapsam belgesinin tamamını D7'de açar (yalnız kapsam kapısında).
  final VoidCallback onReadScope;

  bool get _merge => isMergeGate(project, job);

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
          Semantics(
            header: true,
            child: Text(
              _merge ? l.mergeQuestion : l.scopeQuestion,
              style: AppTextStyles.focusTitle.copyWith(color: c.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.inner),
          ...(_merge ? _mergeBody(context) : _scopeBody(context)),
        ],
      ),
    );
  }

  List<Widget> _scopeBody(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final s = scopeSummary(job.result);
    final feature = s.firstFeature;
    final hasDocument = (job.result ?? '').trim().isNotEmpty;
    return [
      _JudgeRow(
        agent: 'sef',
        label: l.scopeChiefRecommendation,
        tag: switch (s.recommendation) {
          Recommendation.go => (l.recommendationGo, StatusTone.go),
          Recommendation.noGo => (l.recommendationNoGo, StatusTone.noGo),
          Recommendation.unclear => (l.recommendationUnclear, StatusTone.hold),
          null => null,
        },
      ),
      if (s.scope.isNotEmpty || feature != null) ...[
        const SizedBox(height: AppSpacing.inner),
        _SummaryBox(
          title: l.scopeBoxTitle,
          items: s.scope,
          footer: feature == null
              ? null
              : Text(
                  l.scopeFirstFeature(feature),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(color: c.accentStrong),
                ),
        ),
      ],
      if (hasDocument) ...[
        const SizedBox(height: AppSpacing.s),
        TapRow(
          onTap: onReadScope,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.scopeReadAll,
                  style: AppTextStyles.button.copyWith(color: c.accentStrong),
                ),
              ),
              Icon(
                LucideIcons.chevron_right,
                size: AppIconSize.m,
                color: c.textMuted,
              ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _mergeBody(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final s = mergeSummary(
      reviewMarkdown: job.result,
      developMarkdown: lastJobOfStage(project, TeamStage.develop)?.result,
      verifyPassed: verifyPassed(project),
    );
    final finding = s.finding;
    return [
      _JudgeRow(
        agent: 'inceleyici',
        label: l.mergeReviewerVerdict,
        tag: switch (s.verdict) {
          Verdict.mergeable => (l.verdictMergeable, StatusTone.go),
          Verdict.needsFix => (l.verdictNeedsFix, StatusTone.hold),
          null => null,
        },
      ),
      const SizedBox(height: AppSpacing.s),
      _JudgeRow(
        agent: 'kopru',
        label: l.teamStageVerify,
        tag: switch (s.verifyPassed) {
          true => (l.verifyPassedTag, StatusTone.go),
          false => (l.activityTestsFailed, StatusTone.noGo),
          null => (l.verifyNotRunTag, StatusTone.hold),
        },
      ),
      if (s.built.isNotEmpty || finding != null) ...[
        const SizedBox(height: AppSpacing.inner),
        _SummaryBox(
          title: l.mergeBuilt,
          items: s.built,
          footer: finding == null
              ? null
              : Text(
                  l.mergeFinding(finding),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(color: c.statusHoldFg),
                ),
        ),
      ],
    ];
  }
}

/// Avatar 32, açıklama ve sağda varsa etiket ("Şefin önerisi" · "Go").
class _JudgeRow extends StatelessWidget {
  const _JudgeRow({required this.agent, required this.label, this.tag});

  final String agent;
  final String label;
  final (String, StatusTone)? tag;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tag = this.tag;
    return Row(
      children: [
        AgentAvatar(agent: agent, size: AppAvatar.decision),
        const SizedBox(width: AppSpacing.inner),
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.body.copyWith(color: c.textSecondary),
          ),
        ),
        if (tag != null) ...[
          const SizedBox(width: AppSpacing.s),
          StatusTag(label: tag.$1, tone: tag.$2),
        ],
      ],
    );
  }
}

/// Özet kutusu (`bgField`, köşe 14): başlık, en çok 3 madde (tek satır) ve
/// alt satır.
class _SummaryBox extends StatelessWidget {
  const _SummaryBox({required this.title, required this.items, this.footer});

  final String title;
  final List<String> items;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final footer = this.footer;
    final item = AppTextStyles.bodySmall.copyWith(color: c.textPrimary);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgField,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.fieldPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: AppTextStyles.chip.copyWith(
                color: c.textMuted,
                fontWeight: FontWeight.w400,
              ),
            ),
            for (final text in items)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Row(
                  children: [
                    Container(
                      width: AppDot.bullet,
                      height: AppDot.bullet,
                      decoration: BoxDecoration(
                        color: c.textPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: item,
                      ),
                    ),
                  ],
                ),
              ),
            if (footer != null) ...[
              const SizedBox(height: AppSpacing.xs),
              footer,
            ],
          ],
        ),
      ),
    );
  }
}
