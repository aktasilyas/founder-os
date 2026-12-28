import 'package:flutter/material.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Tek seçimli seçenek kutuları (önem seçicisiyle aynı görünüm, noktasız).
/// Yan yana kutular genişliği eşit paylaşır; alt alta her kutu tam
/// genişliktedir. [selected] boşsa hiçbir kutu seçili değildir.
class ChoiceBoxes<T extends Object> extends StatelessWidget {
  const ChoiceBoxes({
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
    this.axis = Axis.horizontal,
    super.key,
  });

  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final Axis axis;

  @override
  Widget build(BuildContext context) => switch (axis) {
    Axis.horizontal => Row(
      children: [
        for (final (i, v) in values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s),
          Expanded(child: _box(context, v)),
        ],
      ],
    ),
    Axis.vertical => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, v) in values.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s),
          _box(context, v),
        ],
      ],
    ),
  };

  Widget _box(BuildContext context, T v) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.field);
    return Semantics(
      button: true,
      selected: v == selected,
      child: Material(
        color: v == selected ? c.statusResearchBg : c.bgField,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: v == selected ? c.accent : c.bgField,
            width: 1.5,
          ),
        ),
        child: InkWell(
          onTap: () => onChanged(v),
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            child: Center(
              child: Text(
                label(v),
                textAlign: TextAlign.center,
                style: AppTextStyles.label.copyWith(
                  color: v == selected ? c.statusResearchFg : c.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
