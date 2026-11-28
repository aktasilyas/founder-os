import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/merge_gate.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';

/// Aşamanın görünen adı; bilinmeyen "Bilinmiyor".
String stageName(AppLocalizations l, TeamStage stage) => switch (stage) {
  TeamStage.research => l.teamStageResearch,
  TeamStage.scope => l.teamStageScope,
  TeamStage.plan => l.teamStagePlan,
  TeamStage.spec => l.teamStageSpec,
  TeamStage.develop => l.teamStageDevelop,
  TeamStage.verify => l.teamStageVerify,
  TeamStage.review => l.teamStageReview,
  TeamStage.merge => l.teamStageMerge,
  TeamStage.unknown => l.teamUnknown,
};

/// `StageProgress.captionKey` -> aşama; tanınmayan `unknown`.
TeamStage stageFromKey(String key) {
  for (final s in TeamStage.values) {
    if (s.name == key) return s;
  }
  return TeamStage.unknown;
}

/// Ajan adının görünen karşılığı; bilinmeyen ad olduğu gibi döner.
String agentName(AppLocalizations l, String agent) => switch (agent) {
  'arastirmaci' => l.teamAgentResearcher,
  'sef' => l.teamAgentChief,
  'mimar' => l.teamAgentArchitect,
  'gelistirici' => l.teamAgentDeveloper,
  'inceleyici' => l.teamAgentReviewer,
  'kopru' => l.teamAgentBridge,
  'kullanici' => l.teamAgentUser,
  _ => agent,
};

/// Evre etiketi: metin ve ton (K3-EKRANLAR başlık bölümü).
(String, StatusTone) phaseTag(
  AppLocalizations l,
  TeamPhase phase,
  TeamStage stage,
) => switch (phase) {
  TeamPhase.working => (
    l.teamPhaseWorking(stageName(l, stage)),
    StatusTone.research,
  ),
  TeamPhase.awaitingDecision => (l.teamPhaseAwaitingDecision, StatusTone.hold),
  TeamPhase.failed => (l.teamPhaseFailed, StatusTone.noGo),
  TeamPhase.stopped => (l.teamPhaseStopped, StatusTone.neutral),
  TeamPhase.merged => (l.teamPhaseMerged, StatusTone.go),
  TeamPhase.unknown => (l.teamUnknown, StatusTone.neutral),
};

/// D ekranlarının evre etiketi. Listede (D1, D2) aşamanın adı ya da kapının
/// adı, detayda (D3-D6) "Aşama sürüyor" ve "Kararını bekliyor".
(String, StatusTone) phaseTagFor(
  AppLocalizations l,
  TeamProjectSummary project, {
  required bool detailed,
}) {
  if (detailed) return phaseTag(l, project.phase, project.stage);
  return switch (project.phase) {
    TeamPhase.working => (stageName(l, project.stage), StatusTone.research),
    TeamPhase.awaitingDecision => (
      switch (project.gate) {
        'kapsam' => l.teamPhaseGateScope,
        'plan' => l.teamPhaseGatePlan,
        'birlestirme' => l.teamPhaseGateMerge,
        _ => l.teamPhaseAwaitingDecision,
      },
      StatusTone.hold,
    ),
    _ => phaseTag(l, project.phase, project.stage),
  };
}

/// "az önce", "3 dk önce", "2 sa önce", "4 gün önce". Gelecek zaman "az önce".
String agoText(AppLocalizations l, DateTime then, DateTime now) {
  final diff = now.difference(then);
  if (diff.inMinutes < 1) return l.teamAgoNow;
  if (diff.inHours < 1) return l.teamAgoMinutes(diff.inMinutes);
  if (diff.inDays < 1) return l.teamAgoHours(diff.inHours);
  return l.teamAgoDays(diff.inDays);
}

/// Projenin son etkinliğinin rolün adıyla insan dili cümlesi ("Geliştirici
/// testleri çalıştırıyor"); etkinlik yoksa null. `muted` reddedilen komuttur. Süren projede araç olayları
/// şimdiki zamanla yazılır.
({String text, bool muted})? lastActivitySentence(
  AppLocalizations l,
  TeamProjectSummary project,
) {
  final a = project.lastActivity;
  if (a == null) return null;
  final text = activityText(
    TeamEvent(
      jobId: '',
      globalId: 0,
      seq: 0,
      ts: a.ts,
      agent: a.agent,
      type: a.type,
      text: a.text,
      stage: a.stage,
    ),
    tense: project.phase == TeamPhase.working
        ? ActivityTense.present
        : ActivityTense.past,
  );
  return (
    text: activitySentence(l, text, role: agentName(l, a.agent)),
    muted: text.muted,
  );
}

/// Aşamanın işini yapan rol; köprünün işleri (`verify`, `merge`) ve
/// bilinmeyen aşama köprüdür.
String stageAgent(TeamStage stage) => switch (stage) {
  TeamStage.research => 'arastirmaci',
  TeamStage.scope => 'sef',
  TeamStage.plan || TeamStage.spec => 'mimar',
  TeamStage.develop => 'gelistirici',
  TeamStage.review => 'inceleyici',
  TeamStage.verify || TeamStage.merge || TeamStage.unknown => bridgeAgent,
};

/// D7 başlığı: mimarın planı "Mimari", diğerleri aşamanın adı ("Görev
/// tanımı", "Kapsam" …).
String documentTitle(AppLocalizations l, TeamStage stage) =>
    stage == TeamStage.plan ? l.documentTitlePlan : stageName(l, stage);

/// Belgeler kartındaki adı ("Kapsam belgesi"); belgesi listelenmeyen aşamada
/// null.
String? documentName(AppLocalizations l, TeamStage stage) => switch (stage) {
  TeamStage.research => l.documentResearch,
  TeamStage.scope => l.documentScope,
  TeamStage.plan => l.documentPlan,
  TeamStage.develop => l.documentDevelop,
  TeamStage.verify => l.documentVerify,
  TeamStage.review => l.documentReview,
  TeamStage.spec || TeamStage.merge || TeamStage.unknown => null,
};

/// Koşan iş (yeniden denemede en yenisi); yoksa null.
TeamJob? runningJob(TeamProject project) {
  for (final job in project.jobs.reversed) {
    if (job.status == TeamJobStatus.running) return job;
  }
  return null;
}

/// Koşan işin şimdiki zamanla yazılan son etkinliği: o işin köprü dışındaki
/// son `tool` olayı (`feedHighlights` ile aynı kural); yoksa null.
TeamEvent? currentActivity(TeamProject project, List<TeamEvent> events) {
  final job = runningJob(project);
  return job == null ? null : latestToolEvent(job.id, events);
}

/// "Şu an" kartındaki süre: "4 dk", "2 sa"; bir dakikadan azı "1 dk'dan az".
String durationText(AppLocalizations l, Duration d) {
  if (d.inHours >= 1) return l.teamDurationHours(d.inHours);
  if (d.inMinutes < 1) return l.teamDurationUnderMinute;
  return l.teamDurationMinutes(d.inMinutes);
}
