import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D3 ve D12 takım şeridi: beş rol yan yana (sabit sıra, `teamBoard`; mimar
/// şefle geliştirici arasında); avatar 40, ad ve durum metni ("Bitti",
/// "Çalışıyor", "Sırada", "Takıldı", "Seni bekliyor"). Sıradaki rolün avatarı
/// soluk. Dar ekranda (320 dp) uzun adlar tek satırda kısaltılır.
class TeamStrip extends StatelessWidget {
  const TeamStrip({required this.members, super.key});

  final List<TeamMember> members;

  @override
  Widget build(BuildContext context) {
    return DetailCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s,
        vertical: AppSpacing.listCardPadding,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final m in members) Expanded(child: _Member(member: m)),
        ],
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
    final (label, color) = switch (member.state) {
      MemberState.done => (l.teamMemberDone, c.statusGoFg),
      MemberState.working => (l.teamMemberWorking, c.statusResearchFg),
      MemberState.queued => (l.teamMemberQueued, c.textMuted),
      MemberState.stuck => (l.teamMemberFailed, c.statusNoGoFg),
      MemberState.awaitingYou => (l.teamMemberAwaiting, c.statusHoldFg),
    };
    final name = agentName(l, member.agent);
    return Semantics(
      label: l.teamDotPair(name, label),
      excludeSemantics: true,
      child: Column(
        children: [
          AgentAvatar(
            agent: member.agent,
            size: AppAvatar.team,
            dimmed: member.state == MemberState.queued,
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.chip.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs / 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.nav.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
