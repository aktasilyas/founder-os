import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_actions.dart';
import 'package:founder_os/presentation/brief/brief_card.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/brief/widgets/brief_section.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/ideas/event_text.dart';
import 'package:founder_os/presentation/ideas/idea_actions.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// Dosyanın geliş yolu: "Panodan", "Dosyadan", "Paylaşımla"; tanınmazsa
/// kayıttaki `source`.
String briefViaLabel(AppLocalizations l, BriefRecord record) =>
    switch (record.via) {
      ImportVia.clipboard => l.briefViaClipboard,
      ImportVia.file => l.briefViaFile,
      ImportVia.share => l.briefViaShare,
      null => record.source,
    };

/// A8 · Araştırma dosyası (tam görünüm): fikrin bu turdaki dosyası, bütün
/// bölümler `TASARIM.md` A8 sırasıyla; ajanın önerisi sonda ve nötr. Alt
/// çubuk A7 ile aynı.
class BriefScreen extends ConsumerWidget {
  const BriefScreen({required this.ideaId, super.key});

  final String ideaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(currentBriefProvider(ideaId));
    final failure = async is AsyncError<BriefRecord?> ? async.error : null;
    final record = failure == null ? async.value : null;
    final missing = failure == null && async.hasValue && record == null;
    final ideaAsync = ref.watch(ideaProvider(ideaId));
    final Idea? idea = ideaAsync is AsyncError<Idea?> ? null : ideaAsync.value;
    final issue = ref.watch(ideaActionIssueProvider(ideaId));
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();

    void refresh() {
      ref
        ..invalidate(currentBriefProvider(ideaId))
        ..invalidate(ideaProvider(ideaId));
      ref.read(ideaActionIssueProvider(ideaId).notifier).clear();
    }

    // Eylemler yalnız araştırmadaki fikrin bekleyen ya da kabul edilmiş
    // dosyasında.
    final showActions =
        record != null &&
        idea?.status == IdeaStatus.researching &&
        BriefActions.hasActions(record);

    // Eylem çubuğu `bottomNavigationBar`'da: bildirimler çubuğun üstünde.
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.l,
        ),
        children: [
          ScreenHeader(title: l.briefCardTitle),
          if (failure != null) ...[
            const SizedBox(height: AppSpacing.m),
            LoadFailure(error: failure, code: 'brief-load', onRefresh: refresh),
          ],
          if (missing) ...[
            const SizedBox(height: AppSpacing.m),
            StaleNotice(onRefresh: refresh),
          ],
          if (record != null) ..._body(context, l, record, now),
        ],
      ),
      bottomNavigationBar: showActions || (record != null && issue != null)
          ? IssueActionBar(
              issue: issue,
              onRefresh: refresh,
              child: showActions
                  ? BriefActions(
                      record: record,
                      onRejected: () {
                        // Ret sonrası A5 adımlar kartı fikrin detayında.
                        if (context.mounted && context.canPop()) context.pop();
                      },
                    )
                  : const SizedBox.shrink(),
            )
          : null,
    );
  }

  List<Widget> _body(
    BuildContext context,
    AppLocalizations l,
    BriefRecord record,
    DateTime now,
  ) {
    final c = AppColors.of(context);
    final b = record.brief;
    String orEmpty(String s) => s.trim().isEmpty ? l.briefEmpty : s.trim();
    const gap = SizedBox(height: AppSpacing.m);
    return [
      const SizedBox(height: AppSpacing.inner),
      Wrap(
        spacing: AppSpacing.s,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          briefTag(l, record.status),
          Text(
            l.briefMeta(
              briefViaLabel(l, record),
              historyTime(l, record.createdAt, now),
            ),
            style: AppTextStyles.label.copyWith(
              color: c.textMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      gap,
      BriefSection(
        title: l.briefSummary,
        children: [
          Text(
            orEmpty(b.summary),
            style: AppTextStyles.body.copyWith(color: c.textPrimary),
          ),
        ],
      ),
      gap,
      BriefSection(
        title: l.briefProblem,
        children: [
          BriefField(label: l.briefWho, value: b.problem.who),
          const SizedBox(height: AppSpacing.inner),
          BriefField(label: l.briefPain, value: b.problem.pain),
          const SizedBox(height: AppSpacing.inner),
          BriefField(
            label: l.briefAlternatives,
            value: b.problem.currentAlternatives
                .map((a) => a.trim())
                .where((a) => a.isNotEmpty)
                .join(', '),
          ),
        ],
      ),
      gap,
      BriefSection(
        title: l.briefDemand,
        count: b.demandSignals.length,
        children: separated(context, [
          for (final d in b.demandSignals)
            BriefItem(
              title: d.claim,
              tag: StatusTag(
                label: l.briefStrength(d.strength.json),
                tone: strengthTone(d.strength),
                small: true,
              ),
              sourceUrl: d.sourceUrl,
              accessedAt: d.accessedAt,
            ),
        ]),
      ),
      gap,
      BriefSection(
        title: l.briefCompetitors,
        count: b.competitors.length,
        children: separated(context, [
          for (final x in b.competitors)
            BriefItem(
              title: x.name,
              lines: [
                if (x.pricing case final p? when p.trim().isNotEmpty)
                  l.briefPricing(p.trim()),
                for (final g in x.gaps)
                  if (g.trim().isNotEmpty) l.briefGap(g.trim()),
              ],
              sourceUrl: x.sourceUrl,
              accessedAt: x.accessedAt,
            ),
        ]),
      ),
      gap,
      BriefSection(
        title: l.briefComplaints,
        count: b.complaints.length,
        children: separated(context, [
          for (final x in b.complaints)
            BriefItem(
              title: x.theme,
              lines: [x.paraphrase],
              sourceUrl: x.sourceUrl,
              accessedAt: x.accessedAt,
            ),
        ]),
      ),
      gap,
      BriefSection(
        title: l.briefRegulatory,
        count: b.regulatory.length,
        footer: Text(
          l.briefLegalNote,
          style: AppTextStyles.label.copyWith(
            color: c.textMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
        children: separated(context, [
          for (final x in b.regulatory)
            BriefItem(
              title: x.topic,
              lines: [l.briefRisk(x.risk), l.briefMitigation(x.mitigation)],
              sourceUrl: x.sourceUrl,
              accessedAt: x.accessedAt,
            ),
        ]),
      ),
      gap,
      BriefSection(
        title: l.briefTrends,
        count: b.trends.length,
        children: separated(context, [
          for (final x in b.trends)
            BriefItem(
              title: x.term,
              lines: [l.briefDirection(x.direction.json)],
              // Trend her zaman zayıf sinyaldir (web inceleme sayfası).
              tag: StatusTag(
                label: l.briefWeakSignal,
                tone: StatusTone.hold,
                small: true,
              ),
              sourceUrl: x.sourceUrl,
              accessedAt: x.accessedAt,
            ),
        ]),
      ),
      gap,
      BriefSection(
        title: l.briefPlatforms,
        count: b.platformOptions.length,
        children: separated(context, [
          for (final x in b.platformOptions)
            BriefItem(
              title: x.platform,
              lines: [l.briefWhy(x.why), l.briefTradeoff(x.tradeoff)],
            ),
        ]),
      ),
      gap,
      BriefSection(title: l.briefRisks, children: bullets(context, b.risks)),
      gap,
      BriefSection(
        title: l.briefOpenQuestions,
        children: bullets(context, b.openQuestions),
      ),
      gap,
      RecommendationBox(
        verdict: b.recommendation.verdict,
        details: orEmpty(b.recommendation.rationale),
        confidence: b.recommendation.confidence,
        large: true,
      ),
      gap,
      BriefSection(
        title: l.briefSearchLog,
        count: b.searchLog.length,
        children: bullets(context, b.searchLog),
      ),
    ];
  }
}
