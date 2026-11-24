import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Bayat durum: tek satırlık uyarı ve yenileme eylemi (AGENTS §11.3).
class StaleNotice extends StatelessWidget {
  const StaleNotice({required this.onRefresh, super.key});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.statusNoGoBg,
          borderRadius: BorderRadius.circular(AppRadius.listCard),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.m),
          child: Row(
            children: [
              Icon(LucideIcons.refresh_cw, size: 18, color: c.statusNoGoFg),
              const SizedBox(width: AppSpacing.inner),
              Expanded(
                child: Text(
                  l.staleIdea,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: c.statusNoGoFg,
                  ),
                ),
              ),
              TextButton(
                onPressed: onRefresh,
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouch,
                    AppSpacing.minTouch,
                  ),
                  foregroundColor: c.statusNoGoFg,
                  textStyle: AppTextStyles.button,
                ),
                child: Text(l.refresh),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
