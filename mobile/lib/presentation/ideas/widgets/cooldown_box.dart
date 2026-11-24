import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/ideas/event_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// A3 bekleme kutusu: kalan saat ve havuza giriş zamanı.
class CooldownBox extends StatelessWidget {
  const CooldownBox({
    required this.hoursLeft,
    required this.pooledAt,
    required this.now,
    super.key,
  });

  final int hoursLeft;
  final DateTime pooledAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.statusHoldBg,
        borderRadius: BorderRadius.circular(AppRadius.listCard),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Row(
          children: [
            Icon(
              LucideIcons.hourglass,
              size: AppIconSize.l,
              color: c.statusHoldFg,
            ),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.cooldownBox(hoursLeft),
                    style: AppTextStyles.button.copyWith(color: c.statusHoldFg),
                  ),
                  Text(
                    l.pooledAtLine(whenText(l, pooledAt, now)),
                    style: AppTextStyles.label.copyWith(
                      color: c.statusHoldFg,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
