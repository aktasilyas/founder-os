import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/widgets/decision_evidence_card.dart';
import 'package:founder_os/presentation/ideas/widgets/verdict_selector.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_motion.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// Yeniden bakma tarihi en geç bugünden bu kadar yıl sonra seçilebilir.
const _revisitMaxYears = 2;

/// A9 · Karar ver. Seçim yok ve gerekçe boş başlar; ajanın önerisi buraya
/// taşınmaz.
class DecisionScreen extends ConsumerStatefulWidget {
  const DecisionScreen({required this.ideaId, super.key});

  final String ideaId;

  @override
  ConsumerState<DecisionScreen> createState() => _DecisionScreenState();
}

class _DecisionScreenState extends ConsumerState<DecisionScreen> {
  final _rationale = TextEditingController();
  final _rejected = TextEditingController();
  Verdict? _verdict;
  DateTime? _revisitAt;
  bool _busy = false;
  bool _stale = false;
  UnexpectedIssue? _unexpected;
  String? _error;

  @override
  void initState() {
    super.initState();
    _rationale.addListener(_changed);
    _rejected.addListener(_changed);
  }

  void _changed() => setState(() => _error = null);

  @override
  void dispose() {
    _rationale.dispose();
    _rejected.dispose();
    super.dispose();
  }

  bool _canSubmit() {
    final v = _verdict;
    if (v == null || _busy) return false;
    if (_rationale.text.trim().isEmpty) return false;
    if (v == Verdict.go && _rejected.text.trim().isEmpty) return false;
    return true;
  }

  Future<void> _pickRevisit() async {
    final now = ref.read(clockProvider).now().toLocal();
    final first = DateTime(now.year, now.month, now.day + 1);
    final last = DateTime(now.year + _revisitMaxYears, now.month, now.day);
    final current = _revisitAt;
    final initial = current == null
        ? first
        : DateTime(current.year, current.month, current.day);
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: initial.isBefore(first) ? first : initial,
    );
    if (picked == null || !mounted) return;
    setState(
      () => _revisitAt = DateTime.utc(picked.year, picked.month, picked.day),
    );
  }

  Future<void> _submit(Idea shown) async {
    final verdict = _verdict;
    if (verdict == null || !_canSubmit()) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _stale = false;
      _unexpected = null;
      _error = null;
    });
    final repo = ref.read(ideaRepositoryProvider);
    var left = false;
    String? overrideReason;
    try {
      while (true) {
        final outcome = await repo.decide(
          shown.id,
          verdict: verdict,
          rationale: _rationale.text.trim(),
          rejectedAlternative: verdict == Verdict.go
              ? _rejected.text.trim()
              : null,
          revisitAt: verdict == Verdict.parked ? _revisitAt : null,
          overrideReason: overrideReason,
          expectedStatus: shown.status,
        );
        if (!mounted) return;
        switch (outcome) {
          case Applied():
            left = true;
            context.go('/fikirler');
            return;
          case Blocked(:final violations):
            var backToBrief = false;
            overrideReason = await showRuleSheet(
              context,
              violations: violations,
              // K3: araştırmadaki fikrin dosyasına dönüş (karar yazılmaz).
              onBackToBrief: shown.status == IdeaStatus.researching
                  ? () => backToBrief = true
                  : null,
            );
            if (!mounted) return;
            if (backToBrief) {
              left = true;
              _backToIdea(shown.id);
              return;
            }
            if (overrideReason == null) return;
        }
      }
    } on ValidationError catch (e) {
      _error = e.field == IdeaField.rejectedAlternative
          ? l.fieldErrorRejected
          : l.fieldErrorRationale;
    } on Object catch (e) {
      switch (mapActionError(e, code: 'decide')) {
        case StaleIssue():
          _stale = true;
        case NotFoundIssue():
          if (mounted) {
            left = true;
            context.go('/fikirler');
          }
        case final UnexpectedIssue unexpected:
          _unexpected = unexpected;
      }
    } finally {
      // Ekran açık kalıyorsa düğme her durumda yeniden etkin olur.
      if (mounted && !left) setState(() => _busy = false);
    }
  }

  /// Karar ekranını kapatır ve fikrin detayına gider; detay zaten altta ise
  /// yalnız kapatır (geri, önceki ekrana döner).
  void _backToIdea(String ideaId) {
    final router = GoRouter.of(context);
    final target = '/fikir/$ideaId';
    if (router.canPop()) router.pop();
    if (router.routerDelegate.currentConfiguration.uri.path != target) {
      router.push(target);
    }
  }

  void _refresh() {
    ref.invalidate(ideaProvider(widget.ideaId));
    setState(() {
      _stale = false;
      _unexpected = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final async = ref.watch(ideaProvider(widget.ideaId));
    // Yükleme hatası ya da fikrin artık olmaması formu gizler; ikisi de
    // yenileme eylemiyle gösterilir.
    final failure = async is AsyncError<Idea?> ? async.error : null;
    final idea = failure == null ? async.value : null;
    final missing = failure == null && async.hasValue && idea == null;
    final goEnabled = idea?.status == IdeaStatus.researching;
    // Durum değişip Go geçersiz kaldıysa seçim düşer.
    if (!goEnabled && _verdict == Verdict.go) _verdict = null;
    final evidence = ref.watch(ideaEvidenceProvider(widget.ideaId));
    final contradicts = evidence.value == null
        ? 0
        : summarize(evidence.value!).contradicts;
    final labelStyle = AppTextStyles.label.copyWith(color: c.textPrimary);
    final helperStyle = AppTextStyles.label.copyWith(
      color: c.textMuted,
      fontWeight: FontWeight.w400,
    );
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
              children: [
                ScreenHeader(title: l.decide),
                if (failure != null) ...[
                  const SizedBox(height: AppSpacing.m),
                  LoadFailure(
                    error: failure,
                    code: 'decision-load',
                    onRefresh: _refresh,
                  ),
                ],
                if (missing) ...[
                  const SizedBox(height: AppSpacing.m),
                  StaleNotice(onRefresh: _refresh),
                ],
                if (idea != null) ...[
                  const SizedBox(height: AppSpacing.m),
                  _IdeaTitleCard(
                    title: idea.title,
                    briefAccepted:
                        idea.status == IdeaStatus.researching &&
                        ref
                                .watch(currentBriefProvider(idea.id))
                                .value
                                ?.status ==
                            BriefStatus.accepted,
                  ),
                  const SizedBox(height: AppSpacing.m),
                  DecisionEvidenceCard(evidence: evidence),
                  const SizedBox(height: AppSpacing.section),
                  Text(l.decisionVerdictLegend, style: labelStyle),
                  const SizedBox(height: AppSpacing.s),
                  VerdictSelector(
                    value: _verdict,
                    goEnabled: goEnabled,
                    onChanged: (v) => setState(() {
                      _verdict = v;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    goEnabled
                        ? l.decisionEvidenceGoMeaning
                        : l.goOnlyFromResearch,
                    style: helperStyle,
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Text(l.decisionRationaleLabel, style: labelStyle),
                  const SizedBox(height: AppSpacing.s),
                  _Field(
                    fieldKey: const ValueKey('decision-rationale'),
                    controller: _rationale,
                    hint: l.decisionRationaleHint,
                    minLines: 3,
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Text(l.decisionOwnWords, style: helperStyle),
                  AnimatedSize(
                    duration: AppMotion.of(context),
                    curve: AppMotion.curve,
                    alignment: Alignment.topCenter,
                    child: switch (_verdict) {
                      Verdict.go => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Yalnız hatırlatma; karar denetimi yapmaz.
                          if (contradicts > 0) ...[
                            const SizedBox(height: AppSpacing.inner),
                            Text(
                              l.decisionEvidenceContradictNote(contradicts),
                              key: const ValueKey('decision-contradict-note'),
                              style: AppTextStyles.label.copyWith(
                                color: c.statusHoldFg,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.section),
                          Text(l.decisionRejectedLabel, style: labelStyle),
                          const SizedBox(height: AppSpacing.s),
                          _Field(
                            fieldKey: const ValueKey('decision-rejected'),
                            controller: _rejected,
                            hint: l.decisionRejectedHint,
                            minLines: 1,
                          ),
                        ],
                      ),
                      Verdict.parked => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: AppSpacing.section),
                          Text(l.decisionRevisitLabel, style: labelStyle),
                          const SizedBox(height: AppSpacing.s),
                          _DateField(
                            text: _revisitAt == null
                                ? l.decisionRevisitPick
                                : utcDate(_revisitAt!),
                            picked: _revisitAt != null,
                            onTap: _pickRevisit,
                          ),
                        ],
                      ),
                      _ => const SizedBox(width: double.infinity),
                    },
                  ),
                ],
              ],
            ),
          ),
          if (idea != null)
            _ActionBar(
              stale: _stale,
              unexpected: _unexpected,
              error: _error,
              onRefresh: _refresh,
              submit: PrimaryButton(
                label: l.decisionSubmit,
                onPressed: _canSubmit() ? () => _submit(idea) : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _IdeaTitleCard extends StatelessWidget {
  const _IdeaTitleCard({required this.title, required this.briefAccepted});

  final String title;

  /// Bu turda kabul edilmiş dosya var: başlığın altında go tonunda satır.
  /// Ajanın önerisi karar alanlarına taşınmaz (K7).
  final bool briefAccepted;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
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
              title,
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
            if (briefAccepted) ...[
              const SizedBox(height: AppSpacing.s),
              Row(
                children: [
                  Icon(
                    LucideIcons.circle_check,
                    size: AppIconSize.s,
                    color: c.statusGoFg,
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context).briefDecisionAccepted,
                      style: AppTextStyles.label.copyWith(
                        color: c.statusGoFg,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.fieldKey,
    required this.controller,
    required this.hint,
    required this.minLines,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String hint;
  final int minLines;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.listCard),
      borderSide: BorderSide(color: color),
    );
    return TextField(
      key: fieldKey,
      controller: controller,
      minLines: minLines,
      maxLines: null,
      textCapitalization: TextCapitalization.sentences,
      style: AppTextStyles.body.copyWith(color: c.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        fillColor: c.bgCard,
        enabledBorder: border(c.line),
        focusedBorder: border(c.accent),
      ),
    );
  }
}

/// Park için isteğe bağlı yeniden bakma tarihi; dokununca takvim açılır.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.text,
    required this.picked,
    required this.onTap,
  });

  final String text;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.listCard);
    return Material(
      color: c.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: c.line),
      ),
      child: InkWell(
        key: const ValueKey('decision-revisit'),
        onTap: onTap,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.m,
              vertical: AppSpacing.inner,
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.calendar,
                  size: 18,
                  color: picked ? c.textPrimary : c.textMuted,
                ),
                const SizedBox(width: AppSpacing.inner),
                Expanded(
                  child: Text(
                    text,
                    style: AppTextStyles.body.copyWith(
                      color: picked ? c.textPrimary : c.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sabit eylem çubuğu: bayat durum ya da hata satırı ve "Kararı kaydet".
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.stale,
    required this.unexpected,
    required this.error,
    required this.onRefresh,
    required this.submit,
  });

  final bool stale;
  final UnexpectedIssue? unexpected;
  final String? error;
  final VoidCallback onRefresh;
  final Widget submit;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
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
            if (stale) ...[
              StaleNotice(onRefresh: onRefresh),
              const SizedBox(height: AppSpacing.s),
            ],
            if (unexpected case final u?) ...[
              LoadFailure(
                error: u.error ?? u.code,
                code: u.code,
                onRefresh: onRefresh,
              ),
              const SizedBox(height: AppSpacing.s),
            ],
            if (error != null) ...[
              Text(
                error!,
                style: AppTextStyles.bodySmall.copyWith(color: c.statusNoGoFg),
              ),
              const SizedBox(height: AppSpacing.s),
            ],
            submit,
          ],
        ),
      ),
    );
  }
}
