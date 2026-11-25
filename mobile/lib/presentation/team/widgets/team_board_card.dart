import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// P3 takım kartı: dört rol, iki sütun, sabit sıra (`teamBoard`).
class TeamBoardCard extends StatelessWidget {
  const TeamBoardCard({required this.members, super.key});

  final List<TeamMember> members;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < members.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: AppSpacing.inner));
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Member(member: members[i])),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: i + 1 < members.length
                  ? _Member(member: members[i + 1])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return DetailCard(
      title: l.teamBoardTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}

class _Member extends StatelessWidget {
  const _Member({required this.member});

  final TeamMember member;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final (icon, color, stateLabel) = switch (member.state) {
      MemberState.done => (
        LucideIcons.circle_check,
        c.statusGoFg,
        l.teamMemberDone,
      ),
      MemberState.working => (
        LucideIcons.loader_circle,
        c.statusResearchFg,
        l.teamMemberWorking,
      ),
      MemberState.idle => (LucideIcons.circle, c.textMuted, l.teamMemberIdle),
      MemberState.failed => (
        LucideIcons.triangle_exclamation_point,
        c.statusNoGoFg,
        l.teamMemberFailed,
      ),
      MemberState.rejected => (
        LucideIcons.circle_x,
        c.statusNoGoFg,
        l.teamMemberRejected,
      ),
    };
    // "çalışıyor", "takıldı", "reddedildi" satırda yazılır; tamam ve boşta
    // yalnız simgedir (anlamı Semantics taşır).
    final showState = switch (member.state) {
      MemberState.working || MemberState.failed || MemberState.rejected => true,
      _ => false,
    };
    final activity = member.state == MemberState.working
        ? member.lastActivity
        : null;
    final name = agentName(l, member.agent);
    return Semantics(
      label: '$name, $stateLabel',
      excludeSemantics: activity == null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppIconSize.m, color: color),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
                ),
                if (showState)
                  Text(
                    stateLabel,
                    style: AppTextStyles.label.copyWith(color: color),
                  ),
                if (activity != null && activity.isNotEmpty)
                  Text(
                    activity,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
