import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// Alt gezinmesiz ekranların üst satırı: solda yuvarlak geri düğmesi,
/// ortada başlık (A9, A10); isteğe bağlı sağda tek düğme (P3 menü, P4 kopyala).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({required this.title, this.trailing, super.key});

  final String title;

  /// Sağdaki 48×48 düğme.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: AppSpacing.minTouch,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: l.back,
              style: IconButton.styleFrom(
                minimumSize: const Size(
                  AppSpacing.minTouch,
                  AppSpacing.minTouch,
                ),
                backgroundColor: c.bgCard,
              ),
              onPressed: () => context.pop(),
              icon: Icon(LucideIcons.chevron_left, color: c.textPrimary),
            ),
          ),
          if (trailing case final trailing?)
            Align(alignment: Alignment.centerRight, child: trailing),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.minTouch + AppSpacing.s,
            ),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
