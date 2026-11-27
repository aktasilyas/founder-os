import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Takım şeridinin durumları (D3): Bitti, Çalışıyor, Sırada, Takıldı, Seni
/// bekliyor. Reddedilen kapının sahibi de `done` sayılır (D-EKRANLAR poz tablosu).
enum MemberState { done, working, queued, stuck, awaitingYou }

class TeamMember {
  const TeamMember({required this.agent, required this.state});

  final String agent;
  final MemberState state;
}

/// Kartta yer alan roller ve aşamaları, sabit sırayla. Mimar `plan` ve
/// `spec` işlerini yapar. `verify` ve `merge` Köprü işidir; kartta görünmez.
const _roles = <(String, Set<TeamStage>)>[
  ('arastirmaci', {TeamStage.research}),
  ('sef', {TeamStage.scope}),
  ('mimar', {TeamStage.plan, TeamStage.spec}),
  ('gelistirici', {TeamStage.develop}),
  ('inceleyici', {TeamStage.review}),
];

/// Takım kartı (D3, D12): beş rol, sabit sıra. Durum, rolün aşamalarındaki
/// son işten türetilir. Sıradaki iş henüz başlamadığı için `queued` sayılır;
/// işi hiç olmayan rol de (K4 projesinde mimar) `queued`.
List<TeamMember> teamBoard(TeamProject project, List<TeamEvent> events) {
  return [
    for (final (agent, stages) in _roles) _member(agent, stages, project),
  ];
}

TeamMember _member(String agent, Set<TeamStage> stages, TeamProject project) {
  TeamJob? job;
  for (final j in project.jobs.reversed) {
    if (stages.contains(j.stage)) {
      job = j;
      break;
    }
  }
  if (job == null) return TeamMember(agent: agent, state: MemberState.queued);
  return TeamMember(agent: agent, state: _state(job.status));
}

MemberState _state(TeamJobStatus status) => switch (status) {
  TeamJobStatus.running => MemberState.working,
  TeamJobStatus.done ||
  TeamJobStatus.approved ||
  TeamJobStatus.rejected ||
  TeamJobStatus.revised => MemberState.done,
  TeamJobStatus.waitingGate => MemberState.awaitingYou,
  TeamJobStatus.failed || TeamJobStatus.cancelled => MemberState.stuck,
  TeamJobStatus.queued || TeamJobStatus.unknown => MemberState.queued,
};

/// Aşamanın son işi (yeniden denemede en yenisi); yoksa null.
TeamJob? lastJobOfStage(TeamProject project, TeamStage stage) {
  for (final job in project.jobs.reversed) {
    if (job.stage == stage) return job;
  }
  return null;
}

/// Karar bekleyen iş: projenin son işi kapıdaysa ve proje bir kapı bildiriyorsa.
/// (Köprü K1'den göçen `gate: null` kapıdaki işi karar kartına çıkarmaz.)
TeamJob? gateJob(TeamProject project) {
  if (project.gate == null || project.jobs.isEmpty) return null;
  final last = project.jobs.last;
  return last.status == TeamJobStatus.waitingGate ? last : null;
}

/// Son `verify` işi: done → true, failed → false, yok ya da sürüyor → null.
bool? verifyPassed(TeamProject project) {
  final job = lastJobOfStage(project, TeamStage.verify);
  return switch (job?.status) {
    TeamJobStatus.done => true,
    TeamJobStatus.failed => false,
    _ => null,
  };
}
