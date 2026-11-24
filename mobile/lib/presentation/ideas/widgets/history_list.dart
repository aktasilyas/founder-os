import 'package:flutter/material.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/ideas/event_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// "Geçmiş" kartı: olay kaydı, eskiden yeniye; her satırda metin ve zaman.
class HistoryList extends StatelessWidget {
  const HistoryList({required this.events, required this.now, super.key});

  final List<IdeaEvent> events;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final timeStyle = AppTextStyles.label.copyWith(
      color: c.textMuted,
      fontWeight: FontWeight.w400,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.history,
              style: AppTextStyles.button.copyWith(color: c.textPrimary),
            ),
            for (final e in events) ...[
              const SizedBox(height: AppSpacing.s),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.textPrimary,
                      ),
                      child: const SizedBox.square(dimension: AppDot.bullet),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(
                      eventText(l, e),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.inner),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs / 2),
                    child: Text(
                      historyTime(l, e.createdAt, now),
                      style: timeStyle,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
