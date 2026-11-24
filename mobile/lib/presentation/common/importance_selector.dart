import 'package:flutter/material.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/importance_dots.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Düşük, Orta, Yüksek seçenek kutuları; her birinde önem noktaları (A2, A3).
class ImportanceSelector extends StatelessWidget {
  const ImportanceSelector({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Importance value;

  /// `null` iken seçenekler pasif.
  final ValueChanged<Importance>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = {
      Importance.low: l.importanceLow,
      Importance.medium: l.importanceMedium,
      Importance.high: l.importanceHigh,
    };
    return Row(
      children: [
        for (final entry in labels.entries) ...[
          if (entry.key != Importance.low) const SizedBox(width: AppSpacing.s),
          Expanded(
            child: _Option(
              importance: entry.key,
              label: entry.value,
              selected: entry.key == value,
              onTap: onChanged == null ? null : () => onChanged!(entry.key),
            ),
          ),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.importance,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Importance importance;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.field);
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? c.statusResearchBg : c.bgField,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? c.accent : c.bgField, width: 1.5),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(child: ImportanceDots(importance)),
                  const SizedBox(width: AppSpacing.s),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.label.copyWith(
                        color: selected ? c.statusResearchFg : c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
