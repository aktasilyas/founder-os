import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/experiments/hypothesis_sheet.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// V1-DENEY-1a-3 · GO fikrin ayrıntısındaki deney bölümü: hipotezler, yeniden
/// eskiye. Kart biçimi kanıt bölümüyle aynı.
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
      ],
    );
  }
}
