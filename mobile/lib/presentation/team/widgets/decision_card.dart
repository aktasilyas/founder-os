import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/doc_summary.dart';
import 'package:founder_os/domain/team/merge_gate.dart';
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

/// Karar kartının türü: kapsam (D4), plan (ara çözüm; D11 değil) ve
/// birleştirme (D5). Plan önce denetlenir: kapı adı `plan` ise kesin plandır.
enum DecisionKind { scope, plan, merge }

DecisionKind decisionKind(TeamProject project, TeamJob job) {
  if (isPlanGate(project.gate, job.stage)) return DecisionKind.plan;
  if (isMergeGate(project.gate, job.stage)) return DecisionKind.merge;
  return DecisionKind.scope;
}

/// D4, D5 ve plan kapısı karar kartı. Özet belgenin başlıklarından çıkarılır;
/// bulunamayan parça çizilmez, kart yine çalışır. Eylemler kartta değil,
/// eylem çubuğundadır.
class DecisionCard extends StatelessWidget {
  const DecisionCard({
    required this.project,
    required this.job,
    required this.onReadDocument,
    super.key,
  });

  final TeamProject project;

  /// Kapıda bekleyen iş.
  final TeamJob job;

  /// Kapıdaki işin belgesinin tamamını D7'de açar (kapsam ve plan kapısında).
  final VoidCallback onReadDocument;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final kind = decisionKind(project, job);
    return DetailCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(switch (kind) {
              DecisionKind.scope => l.scopeQuestion,
              DecisionKind.plan => l.planQuestion,
              DecisionKind.merge => l.mergeQuestion,
            }, style: AppTextStyles.focusTitle.copyWith(color: c.textPrimary)),
          ),
          const SizedBox(height: AppSpacing.inner),
          ...switch (kind) {
            DecisionKind.scope => _scopeBody(context),
            DecisionKind.plan => _planBody(context),
            DecisionKind.merge => _mergeBody(context),
          },
        ],
      ),
    );
  }

  bool get _hasDocument => (job.result ?? '').trim().isNotEmpty;

  List<Widget> _scopeBody(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final s = scopeSummary(job.result);
    final feature = s.firstFeature;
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
      if (_hasDocument) ...[
        const SizedBox(height: AppSpacing.s),
        _ReadAllRow(label: l.scopeReadAll, onTap: onReadDocument),
      ],
    ];
  }

  /// Plan kapısı (ara çözüm): mimar satırı ve belgenin tamamına bağlantı.
  /// D11'in yol haritası kutusu ve "Düzelt" düğmesi S2'dedir.
  List<Widget> _planBody(BuildContext context) {
    final l = AppLocalizations.of(context);
    return [
      _JudgeRow(agent: 'mimar', label: l.planArchitectLabel),
      if (_hasDocument) ...[
        const SizedBox(height: AppSpacing.s),
        _ReadAllRow(label: l.planReadAll, onTap: onReadDocument),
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
    final issues = [
      for (final issue in job.quality?.issues ?? const <String>[])
        if (issue.trim().isNotEmpty) issue.trim(),
    ];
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
      if (issues.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.inner),
        _SummaryBox(
          key: const ValueKey('merge-quality-issues'),
          title: l.mergeQualityIssues,
          items: issues,
          itemMaxLines: 2,
        ),
      ],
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

/// "… belgesinin tamamını oku" satırı: metin ve ok, dokununca D7.
class _ReadAllRow extends StatelessWidget {
  const _ReadAllRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return TapRow(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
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
    );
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

/// Özet kutusu (`bgField`, köşe 14): başlık, maddeler ([itemMaxLines]
/// satır; özetlerde 1, köprünün eşik maddelerinde 2) ve alt satır.
class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.title,
    required this.items,
    this.footer,
    this.itemMaxLines = 1,
    super.key,
  });

  final String title;
  final List<String> items;
  final Widget? footer;
  final int itemMaxLines;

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
                  crossAxisAlignment: itemMaxLines > 1
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                        top: itemMaxLines > 1 ? AppBrief.bulletTop : 0,
                      ),
                      child: Container(
                        width: AppDot.bullet,
                        height: AppDot.bullet,
                        decoration: BoxDecoration(
                          color: c.textPrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Text(
                        text,
                        maxLines: itemMaxLines,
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
