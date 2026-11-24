import 'package:flutter/material.dart';
import 'package:founder_os/domain/ideas/limits.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Tonlu kutu: büyük değer ve altında etiket (A1 sayaçları, C1 adımları).
class ToneTile extends StatelessWidget {
  const ToneTile({
    required this.value,
    required this.label,
    required this.tone,
    this.centered = false,
    this.onTap,
    super.key,
  });

  final String value;
  final String label;
  final StatusTone tone;
  final bool centered;

  /// Verilirse kutu dokunulabilir (A1 "Karar" sayacı A10'u açar).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = toneColors(AppColors.of(context), tone);
    final radius = BorderRadius.circular(AppRadius.infoBox);
    return Material(
      color: bg,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.inner),
          child: Column(
            crossAxisAlignment: centered
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: (centered ? AppTextStyles.titleL : AppTextStyles.titleXl)
                    .copyWith(color: fg),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: centered ? TextAlign.center : TextAlign.start,
                style:
                    (centered ? AppTextStyles.label : AppTextStyles.bodySmall)
                        .copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A1 sayaçları: Araştırmada (oran), Havuzda, Karar.
class CountersRow extends StatelessWidget {
  const CountersRow({
    required this.researching,
    required this.pool,
    required this.decided,
    this.onDecidedTap,
    super.key,
  });

  final int researching;
  final int pool;
  final int decided;
  final VoidCallback? onDecidedTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: ToneTile(
            key: const ValueKey('counter-researching'),
            value: l.researchingRatio(researching, Limits.maxResearching),
            label: l.counterResearching,
            tone: StatusTone.research,
          ),
        ),
        const SizedBox(width: AppSpacing.tileGap),
        Expanded(
          child: ToneTile(
            key: const ValueKey('counter-pool'),
            value: pool.toString(),
            label: l.counterPool,
            tone: StatusTone.pool,
          ),
        ),
        const SizedBox(width: AppSpacing.tileGap),
        Expanded(
          child: ToneTile(
            key: const ValueKey('counter-decided'),
            value: decided.toString(),
            label: l.counterDecided,
            tone: StatusTone.go,
            onTap: onDecidedTap,
          ),
        ),
      ],
    );
  }
}
