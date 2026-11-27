import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D3 "Şu an" kartı: koşan işin rolü ("Geliştirici çalışıyor", köprünün
/// işinde "Köprü çalışıyor") ve altında şimdiki etkinlik + süre.
class NowCard extends StatelessWidget {
  const NowCard({
    required this.job,
    required this.activity,
    required this.now,
    this.featureTitles = const {},
    super.key,
  });

  final TeamJob job;

  /// Koşan işin son etkinliği; yoksa yalnız süre yazılır.
  final TeamEvent? activity;
  final DateTime now;

  /// Yol haritası maddelerinin adları (`featureTitles(project)`).
  final Map<int, String> featureTitles;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final agent = stageAgent(job.stage);
    final elapsed = now.difference(job.updatedAt);
    final duration = durationText(
      l,
      elapsed.isNegative ? Duration.zero : elapsed,
    );
    final event = activity;
    final line = event == null
        ? duration
        : l.teamDotPair(
            activitySentence(
              l,
              activityText(
                event,
                tense: ActivityTense.present,
                featureTitles: featureTitles,
              ),
            ),
            duration,
          );
    final style = AppTextStyles.bodySmall.copyWith(color: c.statusResearchFg);
    return Semantics(
      container: true,
      child: DetailCard(
        color: c.statusResearchBg,
        shadow: false,
        child: Row(
          children: [
            AgentAvatar(agent: agent, size: AppAvatar.now),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.nowWorking(agentName(l, agent)),
                    style: AppTextStyles.cardTitle.copyWith(
                      color: c.statusResearchFg,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs / 2),
                  Text(
                    line,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: style,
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
