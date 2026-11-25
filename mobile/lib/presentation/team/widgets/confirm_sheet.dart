import 'package:flutter/material.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Onay alt sayfası (P3 menüsü): başlık, gövde, "Vazgeç" / [confirmLabel].
/// Onaylanırsa true.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final c = AppColors.of(context);
  final l = AppLocalizations.of(context);
  final result = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    barrierColor: c.scrim,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.l,
        AppSpacing.screen,
        AppSpacing.screen,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: AppTextStyles.titleM.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            body,
            style: AppTextStyles.body.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.l),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: l.cancel,
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                ),
              ),
              const SizedBox(width: AppSpacing.inner),
              Expanded(
                child: SecondaryButton(
                  key: const ValueKey('confirm-sheet-ok'),
                  label: confirmLabel,
                  warning: true,
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}
