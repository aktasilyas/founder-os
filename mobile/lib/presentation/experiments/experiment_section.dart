import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_sheet.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/experiments/hypothesis_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// V1-DENEY-1a-3 · GO fikrin ayrıntısındaki deney bölümü: hipotezler, yeniden
/// eskiye; altında deneyleri (1b-3). Kart biçimi kanıt bölümüyle aynı.
class ExperimentSection extends ConsumerWidget {
  const ExperimentSection({required this.ideaId, super.key});

  final String ideaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final async = ref.watch(ideaHypothesesProvider(ideaId));

    final Widget body;
    if (async is AsyncError<List<Hypothesis>>) {
      body = LoadFailure(
        error: async.error,
        code: 'experiment-load',
        onRefresh: () => ref.invalidate(ideaHypothesesProvider(ideaId)),
      );
    } else if (async.value case final list?) {
      body = list.isEmpty
          ? Text(
              l.hypothesisEmpty,
              style: AppTextStyles.body.copyWith(color: c.textSecondary),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, h) in list.reversed.indexed) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.inner,
                      ),
                      child: Divider(height: 1, thickness: 1, color: c.line),
                    ),
                  _HypothesisRow(hypothesis: h),
                ],
              ],
            );
    } else {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.s),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return DecoratedBox(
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
            // Dar ekranda ve büyük metinde düğme başlığın altına iner.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l.experimentSectionTitle,
                  style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
                ),
                TextButton.icon(
                  key: const ValueKey('hypothesis-add'),
                  onPressed: () => showHypothesisSheet(context, ideaId),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTouch,
                      AppSpacing.minTouch,
                    ),
                    foregroundColor: c.accentStrong,
                    textStyle: AppTextStyles.button,
                  ),
                  icon: const Icon(LucideIcons.plus, size: AppIconSize.m),
                  label: Text(l.hypothesisAdd),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            body,
          ],
        ),
      ),
    );
  }
}

class _HypothesisRow extends StatelessWidget {
  const _HypothesisRow({required this.hypothesis});

  final Hypothesis hypothesis;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hypothesisKindText(l, hypothesis.kind),
          style: AppTextStyles.label.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          hypothesis.statement,
          style: AppTextStyles.body.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.inner),
        _Experiments(hypothesis: hypothesis),
        // Deneyler yüklenirken ve okunamazken de etkindir.
        TextButton.icon(
          key: ValueKey('experiment-add-${hypothesis.id}'),
          onPressed: () => showExperimentSheet(context, hypothesis.id),
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
            foregroundColor: c.accentStrong,
            textStyle: AppTextStyles.button,
          ),
          icon: const Icon(LucideIcons.plus, size: AppIconSize.m),
          label: Text(l.experimentAdd),
        ),
      ],
    );
  }
}

/// Hipotezin deneyleri, yeniden eskiye. Her hipotez kendi sağlayıcısını okur:
/// birinin hatası ötekini etkilemez.
class _Experiments extends ConsumerWidget {
  const _Experiments({required this.hypothesis});

  final Hypothesis hypothesis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final provider = hypothesisExperimentsProvider(hypothesis.id);
    final async = ref.watch(provider);

    if (async is AsyncError<List<Experiment>>) {
      return LoadFailure(
        error: async.error,
        code: 'experiment-load',
        onRefresh: () => ref.invalidate(provider),
      );
    }
    final list = async.value;
    if (list == null) {
      return const SizedBox.square(
        dimension: AppIconSize.l,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (list.isEmpty) {
      return Text(
        l.experimentEmpty,
        style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
      );
    }
    // An yalnız çizilecek deney varken okunur; gün dönünce etiket yenilenir.
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, e) in list.reversed.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.inner),
          _ExperimentRow(
            experiment: e,
            now: now,
            onTap: () => context.push(
              '/fikir/${hypothesis.ideaId}/deney/${hypothesis.id}/${e.id}',
            ),
          ),
        ],
      ],
    );
  }
}

/// Deney ayrıntısını açan satır. Etiket ölçütün üstündedir: dar ekranda ve
/// büyük metinde yan yana sığmaz. Her satır kendi deneyinin kararını okur;
/// karar bilinmeden etiket çizilmez, birinin hatası ötekini etkilemez.
class _ExperimentRow extends ConsumerWidget {
  const _ExperimentRow({
    required this.experiment,
    required this.now,
    required this.onTap,
  });

  final Experiment experiment;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final provider = experimentDecisionProvider(experiment.id);
    final async = ref.watch(provider);
    final failed = async is AsyncError<ExperimentDecision?>;
    final tag = failed || !async.hasValue
        ? null
        : experimentTag(l, experiment, now, decision: async.value?.decision);
    final date = utcDate(experiment.deadline);
    final meta = l.experimentMeta(experiment.metric, date);
    final row = Semantics(
      container: true,
      excludeSemantics: true,
      label: tag == null
          ? meta
          : l.experimentRowSemantics(tag.$1, experiment.metric, date),
      button: true,
      // Alttaki InkWell'in eylemi gizlenir; ekran okuyucunun eylemi budur.
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.field),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tag case (final label, final tone)) ...[
                  StatusTag(label: label, tone: tone, small: true),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(
                  meta,
                  style: AppTextStyles.bodySmall.copyWith(color: c.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!failed) return row;
    // "Yenile" satırın dışındadır: ekran okuyucu ona ayrıca ulaşır.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LoadFailure(
          error: async.error,
          code: 'experiment-load',
          onRefresh: () => ref.invalidate(provider),
        ),
        row,
      ],
    );
  }
}
