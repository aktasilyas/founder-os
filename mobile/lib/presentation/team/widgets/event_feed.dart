import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Akışın tek öğesi: aşama başlığı ya da olay satırı.
sealed class FeedItem {
  const FeedItem();
}

final class FeedHeader extends FeedItem {
  const FeedHeader(this.stage);

  final TeamStage stage;
}

final class FeedEntry extends FeedItem {
  const FeedEntry(this.event);

  final TeamEvent event;
}

/// Olaylar (eski → yeni) aşama değiştikçe başlıkla bölünür.
List<FeedItem> feedItems(List<TeamEvent> events) {
  final items = <FeedItem>[];
  TeamStage? stage;
  for (final e in events) {
    if (e.stage != stage) {
      stage = e.stage;
      items.add(FeedHeader(e.stage));
    }
    items.add(FeedEntry(e));
  }
  return items;
}

/// Dokununca tam metni P4'te açılan olay: `message` ve `result`.
bool opensDocument(TeamEvent e) =>
    e.type == TeamEventType.message || e.type == TeamEventType.result;

class FeedStageHeader extends StatelessWidget {
  const FeedStageHeader({required this.stage, super.key});

  final TeamStage stage;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.m, bottom: AppSpacing.xs),
      child: Semantics(
        header: true,
        child: Text(
          stageName(l, stage),
          style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
        ),
      ),
    );
  }
}

/// Olay satırı: saat, ajan adı, metin (en çok 2 satır). `error` ret, `gate`
/// bekleme tonunda; "Reddedildi:" araç olayları soluk.
class FeedRow extends StatelessWidget {
  const FeedRow({required this.event, this.onTap, super.key});

  final TeamEvent event;
  final VoidCallback? onTap;

  static const _deniedPrefix = 'Reddedildi:';

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final e = event;
    final textColor = switch (e.type) {
      TeamEventType.error => c.statusNoGoFg,
      TeamEventType.gate => c.statusHoldFg,
      _ when e.text.startsWith(_deniedPrefix) => c.textMuted,
      _ => c.textPrimary,
    };
    final agentColor = e.text.startsWith(_deniedPrefix)
        ? c.textMuted
        : c.textSecondary;
    // Dokunulabilir satır en az 48 yüksek; içerik dikeyde ortalı.
    final row = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: onTap == null ? 0 : AppSpacing.minTouch,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppTeam.feedTime,
                child: Text(
                  clockTime(e.ts),
                  style: AppTextStyles.label.copyWith(
                    color: c.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              SizedBox(
                width: AppTeam.feedAgent,
                child: Text(
                  agentName(l, e.agent),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(color: agentColor),
                ),
              ),
              Expanded(
                child: Text(
                  e.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: textColor),
                ),
              ),
              if (onTap != null)
                Icon(
                  LucideIcons.chevron_right,
                  size: AppIconSize.s,
                  color: c.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.field),
      child: row,
    );
  }
}
