import 'package:flutter/material.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

ButtonStyle _style({
  required Color bg,
  required Color fg,
  required AppColors c,
}) => FilledButton.styleFrom(
  minimumSize: const Size(AppSpacing.minTouch, AppSpacing.buttonHeight),
  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.buttonPaddingH),
  backgroundColor: bg,
  foregroundColor: fg,
  disabledBackgroundColor: c.bgField,
  disabledForegroundColor: c.textMuted,
  elevation: 0,
  textStyle: AppTextStyles.button,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
  ),
);

Widget _content(String label, IconData? icon) {
  final text = Text(label, textAlign: TextAlign.center);
  if (icon == null) return text;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18),
      const SizedBox(width: AppSpacing.s),
      Flexible(child: text),
    ],
  );
}

/// Birincil düğme (vurgu rengi). `onPressed == null` iken pasif görünür.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return FilledButton(
      onPressed: onPressed,
      style: _style(bg: c.accent, fg: c.onAccent, c: c),
      child: _content(label, icon),
    );
  }
}

/// İkincil düğme; `warning` "Gerekçeyle aş" için bekleme tonudur.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.warning = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return FilledButton(
      onPressed: onPressed,
      style: _style(
        bg: warning ? c.statusHoldBg : c.bgField,
        fg: warning ? c.statusHoldFg : c.textPrimary,
        c: c,
      ),
      child: _content(label, icon),
    );
  }
}
