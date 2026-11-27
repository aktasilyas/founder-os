import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/feed_highlights.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D3 "Akış" başlığı; sağında "Tüm adımlar (N)" → D10.
class FeedHeading extends StatelessWidget {
  const FeedHeading({required this.count, required this.onAll, super.key});

  final int count;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SectionHeading(
      title: l.feedTitle,
      action: l.feedAllSteps(count),
      onAction: onAll,
    );
  }
}

/// D ekranlarında bölüm başlığı (15/21 SemiBold) ve sağında metin eylemi
/// ("Tüm adımlar (N)", "Tümü (n)").
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    required this.title,
    required this.action,
    required this.onAction,
    this.actionKey,
    super.key,
  });

  final String title;
  final String action;
  final VoidCallback onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
          ),
        ),
        TextButton(
          key: actionKey,
          onPressed: onAction,
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            foregroundColor: c.accentStrong,
            textStyle: AppTextStyles.label,
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// D3-D6 akış kartı: öne çıkan olaylar (`feedHighlights`), yeni → eski, en
/// çok 6 satır. Koşan işin son etkinliği şimdiki zamanla ve "şimdi" ile;
/// belgesi olan satır dokununca D7'yi açar.
class HighlightFeed extends StatelessWidget {
  const HighlightFeed({
    required this.project,
    required this.events,
    required this.onOpen,
    super.key,
  });

  final TeamProject project;
  final List<TeamEvent> events;
  final ValueChanged<ProjectDocument> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final rows = feedHighlights(project, events, max: AppTeam.highlights);
    final current = currentActivity(project, events);
    final titles = featureTitles(project);
    return DetailCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.listCardPadding,
        vertical: AppSpacing.s,
      ),
      child: rows.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
              child: Text(
                l.feedEmpty,
                style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final e in rows)
                  HighlightRow(
                    event: e,
                    now: e.globalId == current?.globalId,
                    featureTitles: titles,
                    onTap: switch (documentForEvent(l, project, e)) {
                      final doc? => () => onOpen(doc),
                      null => null,
                    },
                  ),
              ],
            ),
    );
  }
}

/// Akış satırı: avatar 28, insan diliyle metin, altında `<saat> · <Aşama>`;
/// belgesi olan satırda sağda ok.
class HighlightRow extends StatelessWidget {
  const HighlightRow({
    required this.event,
    required this.now,
    this.onTap,
    this.featureTitles = const {},
    super.key,
  });

  final TeamEvent event;

  /// Koşan işin son etkinliği: şimdiki zaman ve "şimdi".
  final bool now;
  final VoidCallback? onTap;

  /// Yol haritası maddelerinin adları (`featureTitles(project)`).
  final Map<int, String> featureTitles;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final e = event;
    final a = activityText(
      e,
      tense: now ? ActivityTense.present : ActivityTense.past,
      featureTitles: featureTitles,
    );
    final color = switch (e.type) {
      TeamEventType.error => c.statusNoGoFg,
      _ when a.muted => c.textMuted,
      _ => c.textPrimary,
    };
    final meta = l.teamDotPair(
      now ? l.teamNow : clockTime(e.ts),
      stageName(l, e.stage),
    );
    return TapRow(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
        child: Row(
          children: [
            AgentAvatar(agent: e.agent, size: AppAvatar.feed),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activitySentence(l, a),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(color: color),
                  ),
                  Text(
                    meta,
                    style: AppTextStyles.chip.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.s),
              Icon(
                LucideIcons.chevron_right,
                size: AppIconSize.m,
                color: c.textMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
