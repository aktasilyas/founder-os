import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_rules.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_card.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/importance_dots.dart';
import 'package:founder_os/presentation/common/importance_selector.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/ideas/idea_actions.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/widgets/cooldown_box.dart';
import 'package:founder_os/presentation/ideas/widgets/decision_card.dart';
import 'package:founder_os/presentation/ideas/widgets/history_list.dart';
import 'package:founder_os/presentation/ideas/widgets/verdict_selector.dart';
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
/// karara bağlanan (salt okunur, karar kartı, "Havuza geri al").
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
      ..invalidate(ideaDecisionProvider(widget.ideaId));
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
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screen,
                MediaQuery.paddingOf(context).top + AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.l,
              ),
              children: children,
            ),
          ),
          if (idea != null && (actions != null || issue != null))
            _ActionBar(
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
            ),
        ],
      ),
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

  /// Duruma göre eylemler; Go'da geri alma geçişi olmadığından eylem yok.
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
        return null;
    }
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

/// Sabit eylem çubuğu: varsa bayat durum ya da hata satırı, sonra eylemler.
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.issue,
    required this.onRefresh,
    required this.child,
  });

  final ActionIssue? issue;
  final VoidCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final issue = this.issue;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.bar),
        ),
        boxShadow: AppShadows.sheet,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.m,
          AppSpacing.screen,
          AppSpacing.l + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            switch (issue) {
              StaleIssue() => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s),
                child: StaleNotice(onRefresh: onRefresh),
              ),
              UnexpectedIssue(:final code, :final error) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s),
                child: LoadFailure(
                  error: error ?? code,
                  code: code,
                  onRefresh: onRefresh,
                ),
              ),
              // Bulunamadı eylemde `/fikirler`'e gider; çubukta satır yok.
              NotFoundIssue() || null => const SizedBox.shrink(),
            },
            child,
          ],
        ),
      ),
    );
  }
}
