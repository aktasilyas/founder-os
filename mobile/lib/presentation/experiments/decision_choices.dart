import 'package:flutter/material.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/decision_options.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Deney kararının dört seçeneği, alt alta. Açık olanı ve kapalı olanın
/// nedenini yalnız [options] söyler; kapalı kutu dokunuşu bildirmez ve
/// [selected] olsa da seçili çizilmez.
class DecisionChoices extends StatelessWidget {
  const DecisionChoices({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final DecisionOptions options;
  final Decision? selected;
  final ValueChanged<Decision> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, d) in Decision.values.indexed) ...[
        if (i > 0) const SizedBox(height: AppSpacing.s),
        _Choice(
          decision: d,
          enabled: options.open.contains(d),
          block: options.closed[d],
          selected: d == selected,
          onTap: () => onChanged(d),
        ),
      ],
    ],
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.decision,
    required this.enabled,
    required this.block,
    required this.selected,
    required this.onTap,
  });

  final Decision decision;
  final bool enabled;
  final DecisionBlock? block;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.listCard);
    final isSelected = enabled && selected;
    // Seçili renk kararın tonunu taşımaz: "Riskle ilerle" yeşil görünmez.
    final (bg, border, nameFg, textFg) = switch ((enabled, isSelected)) {
      (false, _) => (c.bgField, c.bgField, c.textMuted, c.textSecondary),
      (true, true) => (
        c.statusResearchBg,
        c.accent,
        c.statusResearchFg,
        c.statusResearchFg,
      ),
      (true, false) => (c.bgCard, c.line, c.textSecondary, c.textSecondary),
    };
    final textStyle = AppTextStyles.bodySmall.copyWith(color: textFg);
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: isSelected,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: border, width: isSelected ? 1.5 : 1),
          ),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.listCardPadding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      experimentDecisionText(l, decision),
                      style: AppTextStyles.button.copyWith(color: nameFg),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l.experimentDecisionDescription(decision.json),
                      style: textStyle,
                    ),
                    if (block case final b?) ...[
                      const SizedBox(height: AppSpacing.s),
                      Text(decisionBlockText(l, b), style: textStyle),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
