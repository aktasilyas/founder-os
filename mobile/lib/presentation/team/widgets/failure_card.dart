import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Takıldı kartındaki metin: işin hatası; yoksa iptal ya da genel ileti.
String failureText(AppLocalizations l, TeamJob? job) {
  final error = job?.error?.trim();
  if (error != null && error.isNotEmpty) return error;
  return job?.status == TeamJobStatus.cancelled
      ? l.failureCancelled
      : l.failureUnknown;
}

/// P3 takıldı kartı: hatanın ilk satırı kalın, kalanı en çok 6 satır,
/// "Tümünü gör" (kalan varsa) ve birincil "Yeniden dene".
class FailureCard extends StatelessWidget {
  const FailureCard({
    required this.text,
    required this.busy,
    required this.onSeeAll,
    required this.onRetry,
    super.key,
  });

  final String text;
  final bool busy;
  final VoidCallback onSeeAll;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final newline = text.indexOf('\n');
    final first = newline < 0 ? text : text.substring(0, newline);
    final rest = newline < 0 ? '' : text.substring(newline + 1).trim();
    return DetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                LucideIcons.triangle_exclamation_point,
                size: AppIconSize.m,
                color: c.statusNoGoFg,
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  first,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(
                    color: c.statusNoGoFg,
                  ),
                ),
              ),
            ],
          ),
          if (rest.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              rest,
              maxLines: AppTeam.failureLines,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouch,
                    AppSpacing.minTouch,
                  ),
                  padding: EdgeInsets.zero,
                  foregroundColor: c.accentStrong,
                  textStyle: AppTextStyles.button,
                ),
                child: Text(l.failureSeeAll),
              ),
            ),
          ] else
            const SizedBox(height: AppSpacing.m),
          PrimaryButton(
            label: l.retry,
            icon: LucideIcons.rotate_ccw,
            onPressed: busy ? null : onRetry,
          ),
        ],
      ),
    );
  }
}
