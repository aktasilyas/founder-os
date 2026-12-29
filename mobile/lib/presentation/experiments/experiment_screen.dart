import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/experiments/experiment_number.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/experiments/result_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// V1-DENEY-1c · Deney ayrıntısı (M5): etiket, ölçüt, hipotez, yöntem,
/// eşikler, son gün, yazılmışsa sonuç ve verilmişse kararın gerekçesi.
/// Alt çubuk: karar yokken "Karar ver" (karar ekranını açar), sonuç yokken
/// karar verilmemişse ya da "Riskle ilerle" ise "Sonucu yaz"; ikisi de yoksa
/// çubuk çizilmez. Hangi kararın açık olduğunu karar ekranı söyler.
/// Kayıt, fikrin ve hipotezin listesinde kimlikle bulunur; başka fikrin
/// hipotezi "kayıt yok" sayılır.
class ExperimentScreen extends ConsumerWidget {
  const ExperimentScreen({
    required this.ideaId,
    required this.hypothesisId,
    required this.experimentId,
    super.key,
  });

  final String ideaId;
  final String hypothesisId;
  final String experimentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final hypotheses = ref.watch(ideaHypothesesProvider(ideaId));
    final experiments = ref.watch(hypothesisExperimentsProvider(hypothesisId));
    final decision = ref.watch(experimentDecisionProvider(experimentId));
    void refresh() => ref
      ..invalidate(ideaHypothesesProvider(ideaId))
      ..invalidate(hypothesisExperimentsProvider(hypothesisId))
      ..invalidate(experimentDecisionProvider(experimentId));

    final hypothesis = hypotheses.value?.firstWhereOrNull(
      (h) => h.id == hypothesisId,
    );
    final experiment = experiments.value?.firstWhereOrNull(
      (e) => e.id == experimentId,
    );
    final listed = hypotheses.hasValue && experiments.hasValue;
    final missing = listed && (hypothesis == null || experiment == null);
    // Kararın hatası ve yüklenmesi "kayıt yok" uyarısının önüne geçmez.
    final failure = switch ((hypotheses, experiments, decision)) {
      (AsyncError(:final error), _, _) ||
      (_, AsyncError(:final error), _) => error,
      (_, _, AsyncError(:final error)) when listed && !missing => error,
      _ => null,
    };

    final List<Widget> body;
    // Yalnız bilgisi çizilen ve yapılacak işi kalan deneyde dolar.
    Widget? actions;
    if (failure != null) {
      body = [
        const SizedBox(height: AppSpacing.m),
        LoadFailure(
          error: failure,
          code: 'experiment-load',
          onRefresh: refresh,
        ),
      ];
    } else if (!listed || (!missing && !decision.hasValue)) {
      // Kararı bilmeden etiket göstermek yanıltır.
      body = const [
        SizedBox(height: AppSpacing.m),
        Center(child: CircularProgressIndicator()),
      ];
    } else if (hypothesis == null || experiment == null) {
      body = [
        const SizedBox(height: AppSpacing.m),
        StaleNotice(onRefresh: refresh),
      ];
    } else {
      // Gün dönünce etiket kendiliğinden yenilenir.
      final now =
          ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
      final decided = decision.value;
      body = _details(context, hypothesis, experiment, decided, now);
      final writable = switch (decided?.decision) {
        null || Decision.riskProceed => true,
        Decision.go || Decision.pivot || Decision.stop => false,
      };
      actions = _actions(
        context,
        l,
        canDecide: decided == null,
        open: !experiment.hasResult && writable ? experiment : null,
      );
    }

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.l,
        ),
        children: [
          ScreenHeader(title: l.experimentSectionTitle),
          ...body,
        ],
      ),
      bottomNavigationBar: actions == null
          ? null
          : IssueActionBar(issue: null, onRefresh: refresh, child: actions),
    );
  }

  /// [open]: sonucu yazılabilecek deney. Yapılacak iş yoksa null.
  Widget? _actions(
    BuildContext context,
    AppLocalizations l, {
    required bool canDecide,
    required Experiment? open,
  }) {
    final decide = canDecide
        ? SecondaryButton(
            label: l.decide,
            onPressed: () => context.push(
              '/fikir/$ideaId/deney/$hypothesisId/$experimentId/karar',
            ),
          )
        : null;
    final write = open == null
        ? null
        : PrimaryButton(
            label: l.experimentResultTitle,
            onPressed: () => showResultSheet(context, open),
          );
    if (decide == null || write == null) return decide ?? write;
    return Row(
      children: [
        Expanded(child: decide),
        const SizedBox(width: AppSpacing.inner),
        Expanded(child: write),
      ],
    );
  }

  List<Widget> _details(
    BuildContext context,
    Hypothesis hypothesis,
    Experiment e,
    ExperimentDecision? decided,
    DateTime now,
  ) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final (label, tone) = experimentTag(l, e, now, decision: decided?.decision);
    // Tür her zaman yazılır: başarısız ya da belirsiz etiketi sonucun sentetik
    // olduğunu söylemez.
    final source = [
      resultSourceText(l, e.resultSource ?? ResultSource.unknown),
      ?e.resultRef,
    ].join(' · ');
    final labelStyle = AppTextStyles.label.copyWith(color: c.textSecondary);
    final bodyStyle = AppTextStyles.body.copyWith(color: c.textPrimary);
    return [
      const SizedBox(height: AppSpacing.inner),
      Align(
        alignment: Alignment.centerLeft,
        child: StatusTag(label: label, tone: tone, small: true),
      ),
      const SizedBox(height: AppSpacing.titleGap),
      Text(
        e.metric,
        style: AppTextStyles.titleL.copyWith(color: c.textPrimary),
      ),
      const SizedBox(height: AppSpacing.m),
      Text(hypothesisKindText(l, hypothesis.kind), style: labelStyle),
      const SizedBox(height: AppSpacing.xs),
      Text(hypothesis.statement, style: bodyStyle),
      const SizedBox(height: AppSpacing.m),
      DecoratedBox(
        decoration: BoxDecoration(
          color: c.bgCard,
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: AppShadows.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.experimentMethodLabel, style: labelStyle),
              const SizedBox(height: AppSpacing.xs),
              Text(e.method, style: bodyStyle),
              const SizedBox(height: AppSpacing.inner),
              Text(
                l.experimentSuccessLine(
                  e.direction.json,
                  formatExperimentValue(e.successValue),
                  e.unit,
                ),
                style: bodyStyle,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l.experimentStopLine(
                  e.direction.json,
                  formatExperimentValue(e.stopValue),
                  e.unit,
                ),
                style: bodyStyle,
              ),
              const SizedBox(height: AppSpacing.inner),
              Text(l.experimentDeadlineLabel, style: labelStyle),
              const SizedBox(height: AppSpacing.xs),
              Text(utcDate(e.deadline), style: bodyStyle),
              if (e.resultValue case final value? when e.hasResult) ...[
                const SizedBox(height: AppSpacing.inner),
                Text(
                  l.experimentResultLine(formatExperimentValue(value), e.unit),
                  style: bodyStyle,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(l.experimentResultSourceLine(source), style: bodyStyle),
              ],
              if (decided != null) ...[
                const SizedBox(height: AppSpacing.inner),
                Text(l.decisionRationaleLabel, style: labelStyle),
                const SizedBox(height: AppSpacing.xs),
                Text(decided.rationale, style: bodyStyle),
              ],
            ],
          ),
        ),
      ),
    ];
  }
}
