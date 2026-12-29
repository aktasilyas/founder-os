import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_rules.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/project_seed.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_actions.dart';
import 'package:founder_os/presentation/brief/brief_card.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/importance_dots.dart';
import 'package:founder_os/presentation/common/importance_selector.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/evidence/evidence_section.dart';
import 'package:founder_os/presentation/experiments/experiment_notice_row.dart';
import 'package:founder_os/presentation/experiments/experiment_section.dart';
import 'package:founder_os/presentation/ideas/idea_actions.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/widgets/cooldown_box.dart';
import 'package:founder_os/presentation/ideas/widgets/decision_card.dart';
import 'package:founder_os/presentation/ideas/widgets/history_list.dart';
import 'package:founder_os/presentation/ideas/widgets/verdict_selector.dart';
import 'package:founder_os/presentation/team/new_project_sheet.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_motion.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

(String, StatusTone) _statusTag(AppLocalizations l, IdeaStatus s) =>
    switch (s) {
      IdeaStatus.pool => (l.statusPool, StatusTone.pool),
      IdeaStatus.researching => (l.statusResearching, StatusTone.research),
      IdeaStatus.go => (l.statusGo, verdictTone(Verdict.go)),
      IdeaStatus.noGo => (l.statusNoGo, verdictTone(Verdict.noGo)),
      IdeaStatus.parked => (l.statusParked, verdictTone(Verdict.parked)),
    };

/// A3 · Fikir detayı. Üç hâl: havuzda (bekleme kutusu, önem, "Araştırmaya
/// al"), araştırmada (A5: dosya bölümü, alt çubukta ikincil "Karar ver") ve
/// karara bağlanan (salt okunur, karar kartı, "Havuza geri al"; Go'da
/// RADAR-1 "Projeye dönüştür").
class IdeaDetailScreen extends ConsumerStatefulWidget {
  const IdeaDetailScreen({required this.ideaId, super.key});

  final String ideaId;

  @override
  ConsumerState<IdeaDetailScreen> createState() => _IdeaDetailScreenState();
}

class _IdeaDetailScreenState extends ConsumerState<IdeaDetailScreen> {
  /// Bir eylem sürerken düğmeler pasif (çift dokunma).
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refresh() {
    ref
      ..invalidate(ideaProvider(widget.ideaId))
      ..invalidate(ideaHistoryProvider(widget.ideaId))
      ..invalidate(ideaDecisionProvider(widget.ideaId))
      ..invalidate(currentBriefProvider(widget.ideaId));
    ref.read(ideaActionIssueProvider(widget.ideaId).notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final async = ref.watch(ideaProvider(widget.ideaId));
    final failure = async is AsyncError<Idea?> ? async.error : null;
    final idea = failure == null ? async.value : null;
    final missing = failure == null && async.hasValue && idea == null;
    final issue = ref.watch(ideaActionIssueProvider(widget.ideaId));
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    // Riverpod hata durumunda `.value` null döner; hata ayrıca gösterilir.
    final historyAsync = ref.watch(ideaHistoryProvider(widget.ideaId));
    final historyError = historyAsync is AsyncError<List<IdeaEvent>>
        ? historyAsync.error
        : null;
    final history = historyError == null ? historyAsync.value : null;
    final decisionAsync = idea != null && idea.status.isDecided
        ? ref.watch(ideaDecisionProvider(widget.ideaId))
        : null;
    final decisionError = decisionAsync is AsyncError<IdeaDecision?>
        ? decisionAsync.error
        : null;
    final decision = decisionError == null ? decisionAsync?.value : null;
    final motion = AppMotion.of(context);

    final children = <Widget>[
      ScreenHeader(title: l.ideaDetailTitle),
      if (failure != null) ...[
        const SizedBox(height: AppSpacing.m),
        LoadFailure(error: failure, code: 'idea-load', onRefresh: _refresh),
      ],
      if (missing) ...[
        const SizedBox(height: AppSpacing.m),
        StaleNotice(onRefresh: _refresh),
      ],
      if (idea != null) ...[
        const SizedBox(height: AppSpacing.inner),
        Row(
          children: [
            AnimatedSwitcher(
              duration: motion,
              switchInCurve: AppMotion.curve,
              switchOutCurve: AppMotion.curve,
              child: _tag(l, idea.status),
            ),
            const SizedBox(width: AppSpacing.inner),
            ImportanceDots(idea.importance),
          ],
        ),
        const SizedBox(height: AppSpacing.titleGap),
        Text(
          idea.title,
          style: AppTextStyles.titleL.copyWith(color: c.textPrimary),
        ),
        if (idea.pitch.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s),
          Text(
            idea.pitch.trim(),
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
        ],
        AnimatedSize(
          duration: motion,
          curve: AppMotion.curve,
          alignment: Alignment.topCenter,
          child: _statusBlock(idea, decision, now),
        ),
        if (decisionError != null) ...[
          const SizedBox(height: AppSpacing.section),
          LoadFailure(
            error: decisionError,
            code: 'idea-decision',
            onRefresh: _refresh,
          ),
        ],
        const SizedBox(height: AppSpacing.m),
        EvidenceSection(ideaId: idea.id),
        if (idea.status == IdeaStatus.go) ...[
          const SizedBox(height: AppSpacing.m),
          ExperimentSection(ideaId: idea.id),
        ],
        if (!idea.status.isDecided) ...[
          const SizedBox(height: AppSpacing.m),
          _ImportanceCard(
            value: idea.importance,
            onChanged: _busy
                ? null
                : (i) => _run(() => setImportanceFlow(context, ref, idea, i)),
          ),
        ],
        if (history != null && history.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.m),
          HistoryList(events: history, now: now),
        ],
        if (historyError != null) ...[
          const SizedBox(height: AppSpacing.m),
          LoadFailure(
            error: historyError,
            code: 'idea-history',
            onRefresh: _refresh,
          ),
        ],
      ],
    ];

    final actions = idea == null ? null : _actions(l, idea);
    // Eylem çubuğu `bottomNavigationBar`'da: bildirimler (SnackBar) çubuğun
    // üstünde açılır, düğmeleri örtmez.
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.l,
        ),
        children: children,
      ),
      bottomNavigationBar: idea != null && (actions != null || issue != null)
          ? IssueActionBar(
              issue: issue,
              onRefresh: _refresh,
              child: AnimatedSwitcher(
                duration: motion,
                switchInCurve: AppMotion.curve,
                switchOutCurve: AppMotion.curve,
                child: KeyedSubtree(
                  key: ValueKey(idea.status),
                  // Geçiş sırasında da düğmeler tam genişlikte kalsın.
                  child: SizedBox(width: double.infinity, child: actions),
                ),
              ),
            )
          : null,
    );
  }

  Widget _tag(AppLocalizations l, IdeaStatus status) {
    final (label, tone) = _statusTag(l, status);
    return StatusTag(
      key: ValueKey(status),
      label: label,
      tone: tone,
      small: true,
    );
  }

  /// Havuzda: kalan süre varsa bekleme kutusu. Araştırmada: dosya bölümü.
  /// Karara bağlanan: karar kartı.
  Widget _statusBlock(Idea idea, IdeaDecision? decision, DateTime now) {
    if (idea.status == IdeaStatus.researching) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.section),
        child: ResearchBriefSection(idea: idea),
      );
    }
    if (idea.status == IdeaStatus.pool) {
      final hoursLeft = cooldownHoursLeft(idea.pooledAt, now);
      if (hoursLeft > 0) {
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.m),
          child: CooldownBox(
            hoursLeft: hoursLeft,
            pooledAt: idea.pooledAt,
            now: now,
          ),
        );
      }
    }
    if (idea.status.isDecided && decision != null) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.section),
        child: DecisionCard(decision: decision, revisitAt: idea.revisitAt),
      );
    }
    return const SizedBox(width: double.infinity);
  }

  /// Duruma göre eylemler. Go'da geri alma geçişi yok; geçerli kararı "go"
  /// olan fikirde tek eylem "Projeye dönüştür" (RADAR-1), fikirden açılmış
  /// aktif proje köprünün listesinde görünüyorsa "Projeye git" (RADAR-2b).
  Widget? _actions(AppLocalizations l, Idea idea) {
    void decide() => context.push('/fikir/${idea.id}/karar');
    final disabled = _busy;
    switch (idea.status) {
      case IdeaStatus.pool:
        return Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: l.decide,
                onPressed: disabled ? null : decide,
              ),
            ),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: PrimaryButton(
                label: l.startResearch,
                onPressed: disabled
                    ? null
                    : () => _run(() => startResearchFlow(context, ref, idea)),
              ),
            ),
          ],
        );
      case IdeaStatus.researching:
        // A7: bekleyen dosyada Reddet / Kabul et, kabul edilmişte birincil
        // Karar ver; dosya yokken (A5) ikincil Karar ver.
        final record = ref.watch(currentBriefProvider(idea.id)).value;
        if (BriefActions.hasActions(record)) {
          return BriefActions(record: record!);
        }
        return SecondaryButton(
          label: l.decide,
          onPressed: disabled ? null : decide,
        );
      case IdeaStatus.noGo || IdeaStatus.parked:
        return SecondaryButton(
          label: l.reopen,
          onPressed: disabled
              ? null
              : () => _run(() => reopenFlow(context, ref, idea)),
        );
      case IdeaStatus.go:
        final decision = ref.watch(ideaDecisionProvider(idea.id)).value;
        if (decision == null || decision.verdict != Verdict.go) return null;
        // Liste yüklenirken, hatada ya da köprü kurulmamışken `.value` null:
        // bugünkü düğme kalır, köprü hatası burada gösterilmez.
        final projects = ref.watch(projectsProvider).value;
        final existing = projects == null
            ? null
            : projectForIdea(projects, idea.id);
        if (existing != null) {
          return PrimaryButton(
            key: const ValueKey('go-to-project'),
            label: l.goToProject,
            onPressed: disabled
                ? null
                : () => context.push(
                    '/proje/${Uri.encodeComponent(existing.id)}',
                  ),
          );
        }
        // Deney uyarısı yalnız bilgidir; düğme her hâlde etkindir.
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExperimentNoticeRow(ideaId: idea.id),
            PrimaryButton(
              key: const ValueKey('convert-to-project'),
              label: l.convertToProject,
              onPressed: disabled
                  ? null
                  : () => _run(() => _convertToProject(l, idea, decision)),
            ),
          ],
        );
    }
  }

  /// Yeni proje sayfasını fikir, karar gerekçesi, (yalnız güncel dosya kabul
  /// edilmişse) araştırma özeti ve kanıtlarla doldurulmuş açar. Dosya
  /// okunamazsa özetsiz, kanıt okunamazsa kanıtsız açılır. Proje açmayı kurucu
  /// sayfadan kendisi gönderir.
  Future<void> _convertToProject(
    AppLocalizations l,
    Idea idea,
    IdeaDecision decision,
  ) async {
    String? summary;
    try {
      final record = await ref.read(briefRepositoryProvider).current(idea.id);
      if (record != null && record.status == BriefStatus.accepted) {
        summary = record.brief.summary;
      }
    } on Object {
      summary = null;
    }
    List<Evidence> evidence;
    try {
      evidence = await ref
          .read(evidenceRepositoryProvider)
          .watchForIdea(idea.id)
          .first;
    } on Object {
      evidence = const [];
    }
    if (!mounted) return;
    final seed = projectSeed(
      idea: idea,
      decision: decision,
      briefSummary: summary,
      rationaleLine: l.projectSeedRationale,
      summaryLine: l.projectSeedBriefSummary,
      evidence: (
        items: evidence,
        title: l.projectSeedEvidenceTitle,
        line: (e) => l.projectSeedEvidenceLine(
          evidencePolarityTag(l, e.polarity).$1,
          l.evidenceStrength(e.strength.json),
          evidenceSourceText(e.sourceRef),
          e.claim,
        ),
        omittedLine: l.projectSeedEvidenceOmitted,
      ),
    );
    await showNewProjectSheet(
      context,
      initialName: seed.name,
      initialIdea: seed.idea,
      sourceIdeaId: idea.id,
    );
  }
}

class _ImportanceCard extends StatelessWidget {
  const _ImportanceCard({required this.value, required this.onChanged});

  final Importance value;
  final ValueChanged<Importance>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.importanceLegend,
              style: AppTextStyles.button.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: AppSpacing.titleGap),
            ImportanceSelector(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
