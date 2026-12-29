import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/decision_options.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/choice_boxes.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/evidence/evidence_sheet.dart';
import 'package:founder_os/presentation/experiments/decision_choices.dart';
import 'package:founder_os/presentation/experiments/experiment_number.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/experiments/go_evidence_picker.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// V1-DENEY-2b-4, 2c-2 · Deneyin kararını bir kez verme. Seçim yok ve gerekçe
/// boş başlar. "Devam" kurucunun seçtiği uygun kanıtla verilir; kanıt yoksa bu
/// ekrandan eklenir.
class ExperimentDecisionScreen extends ConsumerStatefulWidget {
  const ExperimentDecisionScreen({
    required this.ideaId,
    required this.hypothesisId,
    required this.experimentId,
    super.key,
  });

  final String ideaId;
  final String hypothesisId;
  final String experimentId;

  @override
  ConsumerState<ExperimentDecisionScreen> createState() =>
      _ExperimentDecisionScreenState();
}

class _ExperimentDecisionScreenState
    extends ConsumerState<ExperimentDecisionScreen> {
  final _keys = {
    IdeaField.rationale: GlobalKey(),
    IdeaField.statement: GlobalKey(),
  };
  final _rationale = TextEditingController();
  final _statement = TextEditingController();
  Decision? _decision;

  /// Seçili kanıt; başka karara geçince silinmez, yalnız "Devam"da gönderilir.
  String? _evidenceId;

  /// Kurucu seçene dek boş (hipotez sayfasındaki gibi).
  HypothesisKind? _kind;

  /// Yazma sürerken ve başarıdan sonra doğru: karar akışı kaydı `decide`
  /// dönmeden yayımlayabilir, kurucunun kendi kaydı uyarı göstermez.
  bool _busy = false;

  /// Depo kararın zaten verildiğini söyledi.
  bool _exists = false;
  bool _notAllowed = false;
  Map<IdeaField, String> _errors = const {};
  ActionIssue? _issue;

  @override
  void dispose() {
    _rationale.dispose();
    _statement.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_busy &&
      _decision != null &&
      _rationale.text.trim().isNotEmpty &&
      (_decision != Decision.go || _evidenceId != null) &&
      (_decision != Decision.pivot ||
          (_kind != null && _statement.text.trim().isNotEmpty));

  void _clearErrors() {
    _notAllowed = false;
    _errors = const {};
    _issue = null;
  }

  void _refresh() {
    ref
      ..invalidate(ideaProvider(widget.ideaId))
      ..invalidate(ideaHypothesesProvider(widget.ideaId))
      ..invalidate(hypothesisExperimentsProvider(widget.hypothesisId))
      ..invalidate(experimentDecisionProvider(widget.experimentId))
      ..invalidate(ideaEvidenceProvider(widget.ideaId));
    setState(_clearErrors);
  }

  Future<void> _submit() async {
    final decision = _decision;
    if (!_canSubmit || decision == null) return;
    final l = AppLocalizations.of(context);
    final pivot = decision == Decision.pivot;
    setState(() {
      _busy = true;
      _clearErrors();
    });
    var done = false;
    try {
      await ref
          .read(experimentRepositoryProvider)
          .decide(
            experimentId: widget.experimentId,
            decision: decision,
            rationale: _rationale.text,
            evidenceId: decision == Decision.go ? _evidenceId : null,
            pivotKind: pivot ? _kind : null,
            pivotStatement: pivot ? _statement.text : null,
          );
      if (!mounted) return;
      final route = ModalRoute.of(context);
      // Kapanan ekran bir daha kapatılmaz (yoksa alttaki kapanır). Üstüne
      // başka ekran açıldıysa kalır; dönünce karar verilmiş görünür.
      done = route == null || route.isCurrent || !route.isActive;
      if (route?.isCurrent ?? false) context.pop();
    } on Object catch (e) {
      switch (e) {
        case ExperimentStateError():
          _exists = true;
        case DecisionGateError():
          _notAllowed = true;
        case ValidationError(field: IdeaField.rationale && final field):
          _showError(
            field,
            l.experimentTextInvalid(
              l.decisionRationaleLabel,
              decisionRationaleMaxLength,
            ),
          );
        case ValidationError(field: IdeaField.statement && final field):
          _showError(field, l.hypothesisStatementInvalid);
        case NotFoundError():
          if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
            done = true;
            context.go('/fikirler');
          }
        default:
          _issue = mapActionError(e, code: 'experiment-decide');
      }
    } finally {
      if (mounted && !done) setState(() => _busy = false);
    }
  }

  /// Hatayı alanın altına yazar; alan kaydırma dışında kalmışsa gösterir.
  void _showError(IdeaField field, String error) {
    _errors = {field: error};
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final shown = _keys[field]?.currentContext;
      if (shown != null) Scrollable.ensureVisible(shown, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final note = AppTextStyles.bodySmall.copyWith(color: c.textSecondary);
    final warning = AppTextStyles.body.copyWith(color: c.statusNoGoFg);
    final idea = ref.watch(ideaProvider(widget.ideaId));
    final hypotheses = ref.watch(ideaHypothesesProvider(widget.ideaId));
    final experiments = ref.watch(
      hypothesisExperimentsProvider(widget.hypothesisId),
    );
    final decided = ref.watch(experimentDecisionProvider(widget.experimentId));
    final evidence = ref.watch(ideaEvidenceProvider(widget.ideaId));
    // Dakikada bir yeniden çizdirir; an, her çizimde saatten okunur.
    ref.watch(nowProvider);

    final records = <AsyncValue<Object?>>[idea, hypotheses, experiments];
    final listed = records.every((r) => r.hasValue);
    final status = idea.value?.status;
    final hypothesis = hypotheses.value?.firstWhereOrNull(
      (h) => h.id == widget.hypothesisId,
    );
    final experiment = experiments.value?.firstWhereOrNull(
      (e) => e.id == widget.experimentId,
    );
    final missing =
        listed && (status == null || hypothesis == null || experiment == null);
    // Kararın ve kanıtın hatası ve yüklenmesi "kayıt yok" uyarısının önüne
    // geçmez.
    final failure = [
      ...records,
      if (listed && !missing) ...[decided, evidence],
    ].whereType<AsyncError<Object?>>().firstOrNull;

    final List<Widget> body;
    var form = false;
    if (failure != null) {
      body = [
        LoadFailure(
          error: failure.error,
          code: 'experiment-load',
          onRefresh: _refresh,
        ),
      ];
    } else if (!listed ||
        (!missing && !(decided.hasValue && evidence.hasValue))) {
      body = const [Center(child: CircularProgressIndicator())];
    } else if (status == null || hypothesis == null || experiment == null) {
      body = [StaleNotice(onRefresh: _refresh)];
    } else {
      form = _busy || !(_exists || decided.value != null);
      DecisionOptions optionsAt(DateTime at) => decisionOptions(
        experiment: experiment,
        ideaId: widget.ideaId,
        ideaStatus: status,
        evidence: evidence.requireValue,
        now: at,
      );
      final now = ref.watch(clockProvider).now().toUtc();
      final options = optionsAt(now);
      // Seçili karar kapandıysa, seçili kanıt uygun değilse seçim düşer.
      if (!options.open.contains(_decision)) _decision = null;
      if (!options.goEvidence.any((e) => e.id == _evidenceId)) {
        _evidenceId = null;
      }
      // Kanıt günü UTC gün başıdır: bugün eklenen kanıt ancak o an uygun
      // olabilir.
      final nextDay = DateTime.utc(now.year, now.month, now.day + 1);
      final pending = !optionsAt(nextDay).goEvidence
          .every(options.goEvidence.contains);
      body = [
        _summary(context, hypothesis, experiment),
        const SizedBox(height: AppSpacing.section),
        if (form) ...[
          ..._form(context, options, pending ? nextDay : null),
          const SizedBox(height: AppSpacing.m),
          Text(l.experimentDecisionScopeNote, style: note),
        ] else
          Text(l.experimentDecisionExists, style: warning),
      ];
    }

    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.l,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(title: l.experimentDecisionTitle),
            const SizedBox(height: AppSpacing.m),
            ...body,
          ],
        ),
      ),
      bottomNavigationBar: !form
          ? null
          : IssueActionBar(
              issue: _issue,
              onRefresh: _refresh,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_notAllowed) ...[
                    Text(l.experimentDecisionNotAllowed, style: warning),
                    const SizedBox(height: AppSpacing.s),
                  ],
                  Text(l.experimentDecisionImmutable, style: note),
                  const SizedBox(height: AppSpacing.s),
                  PrimaryButton(
                    label: l.decisionSubmit,
                    onPressed: _canSubmit ? _submit : null,
                  ),
                ],
              ),
            ),
    );
  }

  List<Widget> _form(
    BuildContext context,
    DecisionOptions options,
    DateTime? pendingAt,
  ) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return [
      DecisionChoices(
        options: options,
        selected: _decision,
        onChanged: (d) => setState(() {
          _decision = d;
          _clearErrors();
        }),
      ),
      const SizedBox(height: AppSpacing.section),
      if (_decision == Decision.go ||
          options.closed[Decision.go] == DecisionBlock.noEvidence) ...[
        GoEvidencePicker(
          evidence: options.goEvidence,
          selectedId: _evidenceId,
          onChanged: (id) => setState(() {
            _evidenceId = id;
            _clearErrors();
          }),
          pendingAt: pendingAt,
          onAdd: _busy ? null : () => showEvidenceSheet(context, widget.ideaId),
        ),
        const SizedBox(height: AppSpacing.section),
      ],
      _field(l, IdeaField.rationale),
      if (_decision == Decision.pivot) ...[
        const SizedBox(height: AppSpacing.section),
        Text(
          l.experimentDecisionPivotTitle,
          style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.inner),
        Text(
          l.hypothesisKindLegend,
          style: AppTextStyles.label.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.s),
        ChoiceBoxes<HypothesisKind>(
          axis: Axis.vertical,
          values: HypothesisKind.values,
          selected: _kind,
          label: (k) => hypothesisKindText(l, k),
          onChanged: (k) => setState(() {
            _kind = k;
            _clearErrors();
          }),
        ),
        const SizedBox(height: AppSpacing.m),
        _field(l, IdeaField.statement),
      ],
    ];
  }

  Widget _field(AppLocalizations l, IdeaField field) {
    final statement = field == IdeaField.statement;
    return TextField(
      key: _keys[field],
      controller: statement ? _statement : _rationale,
      onChanged: (_) => setState(_clearErrors),
      maxLength: statement
          ? hypothesisStatementMaxLength
          : decisionRationaleMaxLength,
      minLines: 2,
      maxLines: null,
      textCapitalization: TextCapitalization.sentences,
      style: AppTextStyles.body.copyWith(
        color: AppColors.of(context).textPrimary,
      ),
      decoration: InputDecoration(
        labelText: statement
            ? l.hypothesisStatementLabel
            : l.decisionRationaleLabel,
        hintText: statement ? l.hypothesisStatementHint : null,
        errorText: _errors[field],
        // Dar ekranda ve büyük metinde hata kısalmasın.
        errorMaxLines: 12,
      ),
    );
  }

  /// Kararın dayanağı: hipotez, ölçüt, iki eşik ve varsa sonuç ile kaynağı.
  Widget _summary(BuildContext context, Hypothesis hypothesis, Experiment e) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final direction = e.direction.json;
    final success = formatExperimentValue(e.successValue);
    final stop = formatExperimentValue(e.stopValue);
    final source = [
      resultSourceText(l, e.resultSource ?? ResultSource.unknown),
      ?e.resultRef,
    ].join(' · ');
    final label = AppTextStyles.label.copyWith(color: c.textSecondary);
    final body = AppTextStyles.body.copyWith(color: c.textPrimary);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Text(l.hypothesisStatementLabel, style: label),
          Text(hypothesis.statement, style: body),
          const SizedBox(height: AppSpacing.xs),
          Text(l.experimentMetricLabel, style: label),
          for (final line in [
            e.metric,
            l.experimentSuccessLine(direction, success, e.unit),
            l.experimentStopLine(direction, stop, e.unit),
            if (e.resultValue case final value? when e.hasResult) ...[
              l.experimentResultLine(formatExperimentValue(value), e.unit),
              l.experimentResultSourceLine(source),
            ],
          ])
            Text(line, style: body),
        ],
      ),
    );
  }
}
