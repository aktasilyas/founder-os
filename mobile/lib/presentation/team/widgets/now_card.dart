import 'dart:async';

import 'package:flutter/material.dart';
import 'package:founder_os/domain/common/clock.dart';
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

/// Süre satırının yenilenme aralığı (A38): olay gelmese de dakikada bir.
const nowCardTick = Duration(minutes: 1);

/// D3 "Şu an" kartı: koşan işin rolü ("Geliştirici çalışıyor", köprünün
/// işinde "Köprü çalışıyor") ve altında şimdiki etkinlik ile süre. Süre ayrı
/// metindir: uzun etkinlik kesilse de görünür. Kart ekrandayken dakikada bir
/// yenilenir; kart kalkınca zamanlayıcı durur.
class NowCard extends StatefulWidget {
  const NowCard({
    required this.job,
    required this.activity,
    required this.clock,
    this.featureTitles = const {},
    super.key,
  });

  final TeamJob job;

  /// Koşan işin son etkinliği; yoksa yalnız süre yazılır.
  final TeamEvent? activity;
  final Clock clock;

  /// Yol haritası maddelerinin adları (`featureTitles(project)`).
  final Map<int, String> featureTitles;

  @override
  State<NowCard> createState() => _NowCardState();
}

class _NowCardState extends State<NowCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(nowCardTick, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final job = widget.job;
    final agent = stageAgent(job.stage);
    final elapsed = widget.clock.now().difference(job.updatedAt);
    final duration = durationText(
      l,
      elapsed.isNegative ? Duration.zero : elapsed,
    );
    final event = widget.activity;
    final style = AppTextStyles.bodySmall.copyWith(color: c.statusResearchFg);
    final durationLabel = Text(
      duration,
      key: const ValueKey('now-card-duration'),
      maxLines: 1,
      style: style,
    );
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
                  if (event == null)
                    durationLabel
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            activitySentence(
                              l,
                              activityText(
                                event,
                                tense: ActivityTense.present,
                                featureTitles: widget.featureTitles,
                              ),
                            ),
                            key: const ValueKey('now-card-activity'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          ),
                        ),
                        Text(l.teamDotSeparator, style: style),
                        durationLabel,
                      ],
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
