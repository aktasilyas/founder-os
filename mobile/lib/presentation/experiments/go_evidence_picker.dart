import 'package:flutter/material.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/evidence/evidence_section.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// "Devam" kararının dayanacağı kanıtın seçimi. [evidence] uygun kanıtlardır
/// ve verilen sırayla çizilir; parça süzmez, sıralamaz, ön seçim yapmaz.
class GoEvidencePicker extends StatelessWidget {
  const GoEvidencePicker({
    required this.evidence,
    required this.selectedId,
    required this.onChanged,
    required this.pendingAt,
    required this.onAdd,
    super.key,
  });

  final List<Evidence> evidence;
  final String? selectedId;

  /// Dokunulan kanıtın kimliği.
  final ValueChanged<String> onChanged;

  /// Bekleyen kanıtın seçilebileceği an; bekleyen yoksa null.
  final DateTime? pendingAt;

  /// "Kanıt ekle"; null ise düğme pasiftir.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final note = AppTextStyles.bodySmall.copyWith(color: c.textSecondary);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.experimentDecisionEvidenceTitle,
          style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.inner),
        if (evidence.isEmpty) ...[
          Text(l.experimentDecisionEvidenceNeeded, style: note),
          const SizedBox(height: AppSpacing.inner),
          SecondaryButton(label: l.evidenceAdd, onPressed: onAdd),
        ] else
          for (final (i, e) in evidence.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.s),
            _EvidenceChoice(
              evidence: e,
              selected: e.id == selectedId,
              onTap: () => onChanged(e.id),
            ),
          ],
        if (pendingAt case final at?) ...[
          const SizedBox(height: AppSpacing.inner),
          Text(l.experimentDecisionEvidencePending(clockTime(at)), style: note),
        ],
      ],
    );
  }
}

class _EvidenceChoice extends StatelessWidget {
  const _EvidenceChoice({
    required this.evidence,
    required this.selected,
    required this.onTap,
  });

  final Evidence evidence;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.listCard);
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: true,
        selected: selected,
        child: Material(
          color: selected ? c.statusResearchBg : c.bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? c.accent : c.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.listCardPadding),
                child: EvidenceRow(evidence: evidence),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
