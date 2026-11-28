import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage_summary.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/team/project_detail_notifier.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';
import 'package:founder_os/presentation/team/project_detail_screen.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/team/widgets/feature_parts.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:intl/intl.dart';

/// "980 bin", "1,8 Mn", "999".
String tokenText(AppLocalizations l, int n) {
  final c = compactTokens(n);
  return switch (c.unit) {
    TokenUnit.none => c.text,
    TokenUnit.thousand => l.tokensThousand(c.text),
    TokenUnit.million => l.tokensMillion(c.text),
  };
}

/// "4,10" (iki ondalık, Türkçe ayırıcı).
String costText(double usd) => NumberFormat('#,##0.00', 'tr').format(usd);

/// Aşama adının cümle içi biçimi ("araştırma", "inceleme").
String _lowerStage(AppLocalizations l, TeamStage s) =>
    lowerFirstTr(stageName(l, s));

/// Süre metni; sıfır süre "0 dk" (`durationText` en az "1 dk" yazar).
String _duration(AppLocalizations l, Duration d) =>
    d == Duration.zero ? l.teamDurationMinutes(0) : durationText(l, d);

/// D17 · Harcama: projenin toplam, role ve işe göre kullanımı. Proje
/// ekranının durumunu okur, ayrıca istek atmaz.
class UsageScreen extends ConsumerWidget {
  const UsageScreen({required this.projectId, super.key});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(projectDetailProvider(projectId));
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final project = s.project;
    final terminal = isTerminal(s);
    final top = MediaQuery.paddingOf(context).top + AppSpacing.xs;
    final bottom = MediaQuery.paddingOf(context).bottom + AppSpacing.l;
    return Scaffold(
      backgroundColor: c.bgPage,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screen,
              top,
              AppSpacing.screen,
              AppSpacing.s,
            ),
            child: ScreenHeader(title: l.usageTitle),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.s,
                AppSpacing.screen,
                bottom,
              ),
              children: terminal || project == null
                  ? [
                      ProjectStatusView(
                        state: s,
                        onReload: ref
                            .read(projectDetailProvider(projectId).notifier)
                            .reload,
                      ),
                    ]
                  : _content(context, project),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, TeamProject project) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final summary = usageSummary(project);
    final title = Text(
      project.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.titleL.copyWith(color: c.textPrimary),
    );
    if (summary == null || summary.runs == 0) {
      return [
        title,
        const SizedBox(height: AppSpacing.l),
        Text(
          l.usageEmpty,
          key: const ValueKey('usage-empty'),
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: c.textSecondary),
        ),
      ];
    }
    return [
      title,
      const SizedBox(height: AppSpacing.xs),
      Text(
        l.usageSubtitle(summary.runs),
        style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
      ),
      const SizedBox(height: AppSpacing.inner),
      _TotalsCard(summary: summary),
      const SizedBox(height: AppSpacing.group),
      _Heading(l.usageByAgent),
      DetailCard(
        child: Column(
          children: [
            for (final (i, a) in summary.agents.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.inner),
              _AgentRow(usage: a),
            ],
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.group),
      _Heading(l.usageByFeature),
      DetailCard(
        child: Column(
          children: [
            for (final (i, f) in summary.features.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.inner),
              _FeatureRow(usage: f),
            ],
          ],
        ),
      ),
    ];
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: AppTextStyles.cardTitle.copyWith(
          color: AppColors.of(context).textPrimary,
        ),
      ),
    ),
  );
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.summary});

  final UsageSummary summary;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final s = summary;
    final total = s.featureTotal;
    // İki ondalığa yuvarlanınca sıfırsa ("0,00") ikinci cümle yazılmaz.
    final cost = costText(s.costUsd);
    final note = s.costUsd > 0 && cost != costText(0)
        ? '${l.usageFree} ${l.usageApiCost(cost)}'
        : l.usageFree;
    return DetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Tile(
                  value: tokenText(l, s.totalTokens),
                  label: l.usageTokenLabel,
                ),
              ),
              const SizedBox(width: AppSpacing.tileGap),
              Expanded(
                child: _Tile(
                  value: _duration(l, s.duration),
                  label: l.usageDurationLabel,
                ),
              ),
              if (total != null) ...[
                const SizedBox(width: AppSpacing.tileGap),
                Expanded(
                  child: _Tile(
                    value: l.usageJobsValue(s.merged ?? 0, total),
                    label: l.usageJobsLabel,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.inner),
          Text(
            note,
            key: const ValueKey('usage-note'),
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bgField,
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.fieldPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTextStyles.titleM.copyWith(color: c.textPrimary),
              ),
              Text(
                label,
                style: AppTextStyles.chip.copyWith(
                  color: c.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgentRow extends StatelessWidget {
  const _AgentRow({required this.usage});

  final AgentUsage usage;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final model = usage.model;
    return Row(
      children: [
        AgentAvatar(agent: usage.agent, size: AppAvatar.feed),
        const SizedBox(width: AppSpacing.inner),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            agentName(l, usage.agent),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (model != null) ...[
                          const SizedBox(width: AppSpacing.s),
                          Text(
                            model,
                            style: AppTextStyles.chip.copyWith(
                              color: c.textMuted,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Text(
                    tokenText(l, usage.tokens),
                    style: AppTextStyles.label.copyWith(color: c.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              // Ad ve token satırda okunur; çubuk yalnız görseldir.
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: usage.share,
                    minHeight: AppStageBar.height,
                    color: c.accent,
                    backgroundColor: c.bgField,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.usage});

  final FeatureUsage usage;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final u = usage;
    final seq = u.seq;
    final tokens = l.usageTokens(tokenText(l, u.tokens));
    final String line;
    if (seq == null) {
      final stages = u.stages.map((s) => _lowerStage(l, s)).join(', ');
      line = stages.isEmpty ? tokens : l.teamDotPair(tokens, stages);
    } else if (u.running) {
      line = l.teamDotPair(tokens, u.stuck ? l.usageStuck : l.usageRunning);
    } else {
      // Süresi sıfır olan işte süre yazılmaz.
      final base = u.duration == Duration.zero
          ? tokens
          : l.teamDotPair(tokens, durationText(l, u.duration));
      line = u.fixRounds == 0
          ? base
          : l.teamDotPair(base, l.usageFixRounds(u.fixRounds));
    }
    final title = seq == null ? l.usageSetup : (u.title ?? '#$seq');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (seq == null)
          ExcludeSemantics(
            child: Container(
              width: AppAvatar.feed,
              height: AppAvatar.feed,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.bgField,
                shape: BoxShape.circle,
              ),
              child: Text(
                l.usageSetupBadge,
                style: AppTextStyles.label.copyWith(color: c.textSecondary),
              ),
            ),
          )
        else
          FeatureSeqBadge(
            seq: seq,
            status: u.stuck
                ? FeatureStatus.stuck
                : u.running
                ? FeatureStatus.working
                : FeatureStatus.merged,
          ),
        const SizedBox(width: AppSpacing.inner),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                line,
                style: AppTextStyles.chip.copyWith(
                  color: c.textMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
