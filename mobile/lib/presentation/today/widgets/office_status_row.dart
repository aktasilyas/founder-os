import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/merge_gate.dart';
import 'package:founder_os/domain/team/office_state.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D1 durum satırının başlığı ve alt yazısı (D-EKRANLAR durum satırı tablosu).
(String, String) officeStatusText(
  AppLocalizations l,
  OfficeState office,
  TeamProject? focus,
  List<TeamEvent> events,
) {
  final role = office.activeRole;
  final name = focus?.name ?? '';
  String withName(String? second) =>
      second == null || second.isEmpty ? name : l.teamDotPair(name, second);
  switch (office.mood) {
    case OfficeMood.agentWorking:
      final desk = office.desks.where((d) => d.role == role).firstOrNull;
      final bubble = desk?.bubble;
      return (
        l.nowWorking(agentName(l, role ?? '')),
        withName(bubble == null ? _stage(l, focus) : activityClause(l, bubble)),
      );
    case OfficeMood.bridgeWorking:
      final activity = focus == null ? null : _bridgeActivity(focus, events);
      return (
        l.nowWorking(l.teamAgentBridge),
        withName(
          activity == null ? _stage(l, focus) : activityClause(l, activity),
        ),
      );
    case OfficeMood.awaitingDecision:
      // Plan kapısında bekleyen mimardır (ofiste masası yok).
      final waiting = focus != null && _isPlanGate(focus) ? 'mimar' : role;
      return (
        waiting == null
            ? l.teamPhaseAwaitingDecision
            : l.officeAwaiting(agentName(l, waiting)),
        withName(focus == null ? null : _gateLabel(l, focus)),
      );
    case OfficeMood.stuck:
      return (l.officeStuck, withName(focus == null ? null : _error(focus)));
    case OfficeMood.idle:
      return (l.officeIdle, l.officeIdleHint);
  }
}

/// Etkinlik yokken alt yazının ikinci yarısı: koşan işin aşamasının adı
/// (A38 madde 3); alt yazı yalnız addan ibaret kalmaz.
String? _stage(AppLocalizations l, TeamProject? focus) {
  if (focus == null) return null;
  return stageName(l, runningJob(focus)?.stage ?? focus.stage);
}

/// Köprünün koşan işinin (doğrulama, birleştirme) son araç olayı, şimdiki
/// zamanla; köprü işinde etkinlik köprü olaylarından gelir.
ActivityText? _bridgeActivity(TeamProject focus, List<TeamEvent> events) {
  final job = runningJob(focus);
  if (job == null) return null;
  final last = latestToolEvent(job.id, events, includeBridge: true);
  return last == null ? null : activityText(last, tense: ActivityTense.present);
}

TeamStage _gateStage(TeamProject focus) =>
    focus.jobs.isEmpty ? focus.stage : focus.jobs.last.stage;

bool _isPlanGate(TeamProject focus) =>
    isPlanGate(focus.gate, _gateStage(focus));

/// Plan önce denetlenir (`decisionKind` ile aynı sıra).
String _gateLabel(AppLocalizations l, TeamProject focus) {
  if (_isPlanGate(focus)) return l.teamPhaseGatePlan;
  return isMergeGate(focus.gate, _gateStage(focus))
      ? l.teamPhaseGateMerge
      : l.teamPhaseGateScope;
}

/// Son işin hatasının ilk dolu satırı.
String? _error(TeamProject focus) {
  if (focus.jobs.isEmpty) return null;
  final error = focus.jobs.last.error ?? '';
  for (final line in error.split('\n')) {
    if (line.trim().isNotEmpty) return line.trim();
  }
  return null;
}

/// Ofis kartında sahnenin altındaki satır: renkli nokta, başlık, alt yazı.
class OfficeStatusRow extends StatelessWidget {
  const OfficeStatusRow({
    required this.mood,
    required this.title,
    required this.subtitle,
    super.key,
  });

  final OfficeMood mood;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final dot = switch (mood) {
      OfficeMood.agentWorking || OfficeMood.bridgeWorking => c.statusGoFg,
      OfficeMood.awaitingDecision => c.statusHoldFg,
      OfficeMood.stuck => c.statusNoGoFg,
      OfficeMood.idle => c.textMuted,
    };
    final titleStyle = AppTextStyles.cardTitle.copyWith(color: c.textPrimary);
    // Nokta başlığın ilk satırına ortalanır.
    final lineHeight =
        MediaQuery.textScalerOf(context).scale(titleStyle.fontSize!) *
        titleStyle.height!;
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.group,
        horizontal: AppSpacing.m,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: lineHeight,
            child: Center(
              child: SizedBox.square(
                dimension: AppDot.status,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.titleGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: titleStyle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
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
