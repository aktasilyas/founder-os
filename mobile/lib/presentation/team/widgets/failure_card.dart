import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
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

/// D6 takıldı kartı (`statusNoGoBg`): takılan işin rolü, başlık hatanın ilk
/// satırı, altında ikinci satırdan en çok 3 satır ve "Hata ayrıntısını gör".
/// "Yeniden dene" ve "Projeyi durdur" eylem çubuğundadır. [rejection] doluysa
/// (son retry'ı köprü reddetti, MA-2) kartın altında ayrı satırda durur.
class FailureCard extends StatelessWidget {
  const FailureCard({
    required this.text,
    required this.stage,
    required this.onDetails,
    this.rejection,
    super.key,
  });

  final String text;

  /// Takılan işin aşaması (avatar: işi yapan rol ya da köprü).
  final TeamStage stage;
  final VoidCallback onDetails;

  /// Köprünün son retry reddi; yoksa null.
  final String? rejection;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final first = lines.isEmpty ? text : lines.first;
    final rest = lines.skip(1).take(AppTeam.failureLines).join('\n');
    final fg = c.statusNoGoFg;
    return DetailCard(
      color: c.statusNoGoBg,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AgentAvatar(agent: stageAgent(stage), size: AppAvatar.decision),
              const SizedBox(width: AppSpacing.inner),
              Expanded(
                child: Text(
                  first,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(color: fg),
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
              style: AppTextStyles.bodySmall.copyWith(color: fg),
            ),
          ],
          TapRow(
            onTap: onDetails,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.failureSeeDetails,
                    style: AppTextStyles.button.copyWith(color: fg),
                  ),
                ),
                Icon(LucideIcons.chevron_right, size: AppIconSize.m, color: fg),
              ],
            ),
          ),
          if (rejection case final reason?) ...[
            const SizedBox(height: AppSpacing.s),
            Semantics(
              liveRegion: true,
              child: Text(
                l.retryRejected(reason),
                key: const ValueKey('failure-retry-rejection'),
                style: AppTextStyles.bodySmall.copyWith(color: fg),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
