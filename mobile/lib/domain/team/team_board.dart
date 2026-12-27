import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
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

/// Kartta yer alan roller, proje düzeyindeki aşamaları ve süren maddenin
/// içindeki aşaması (yalnız maddeye bağlı roller), sabit sırayla. Mimar
/// `plan` ve `spec` işlerini yapar. `verify` ve `merge` Köprü işidir; kartta
/// görünmez.
const _roles = <(String, Set<TeamStage>, TeamStage?)>[
  ('arastirmaci', {TeamStage.research}, null),
  ('sef', {TeamStage.scope}, null),
  ('mimar', {TeamStage.plan, TeamStage.spec}, TeamStage.spec),
  ('gelistirici', {TeamStage.develop}, TeamStage.develop),
  ('inceleyici', {TeamStage.review}, TeamStage.review),
];

/// Takım kartı (D3, D12): beş rol, sabit sıra. Durum, rolün aşamalarındaki
/// son işten türetilir. Süren bir madde varken (proje maddenin bir adımında)
/// mimar, geliştirici ve inceleyici yalnız o maddenin işlerine bakar; o
/// maddede işi olmayan rol `queued`. Araştırmacı ve şef proje düzeyindedir.
/// Sıradaki iş henüz başlamadığı için `queued` sayılır; işi hiç olmayan rol
/// de (K4 projesinde mimar) `queued`.
List<TeamMember> teamBoard(TeamProject project) {
  final seq = _runningFeatureSeq(project);
  return [
    for (final (agent, stages, featureStage) in _roles)
      _member(
        agent,
        project,
        seq != null && featureStage != null
            ? (j) => j.featureSeq == seq && j.stage == featureStage
            : (j) => stages.contains(j.stage),
      ),
  ];
}

/// Süren maddenin sırası: proje maddenin bir adımındaysa ve `active` bir
/// madde varsa; yoksa null (K4 projesi, iki madde arası, birleşmiş proje).
int? _runningFeatureSeq(TeamProject project) {
  if (!featureStages.contains(project.stage)) return null;
  for (final f in project.features) {
    if (f.state == TeamFeatureState.active) return f.seq;
  }
  return null;
}

TeamMember _member(
  String agent,
  TeamProject project,
  bool Function(TeamJob job) belongs,
) {
  TeamJob? job;
  for (final j in project.jobs.reversed) {
    if (belongs(j)) {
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

/// Köprünün hiçbir komut koşmadan bitirdiği doğrulamanın raporundaki sabit
/// cümle. Kaynağı köprüdeki `Verifier.NotDefinedMessage`; köprünün kendi
/// denetimi de (`JobWorker.cs`, `VerifyRan`) aynı cümleyi arar.
const _verifyNotDefinedMessage =
    'Doğrulama komutu tanımlı değil; testler koşulmadı.';

/// Son `verify` işi: done → true, failed → false; yok, sürüyor ya da komut
/// koşmadan bitmiş → null.
bool? verifyPassed(TeamProject project) {
  final job = lastJobOfStage(project, TeamStage.verify);
  return switch (job?.status) {
    TeamJobStatus.done when _verifyNotRun(job) => null,
    TeamJobStatus.done => true,
    TeamJobStatus.failed => false,
    _ => null,
  };
}

/// Testleri koşulmadan birleşen maddelerin sayısı: birleşmiş her maddenin
/// son `verify` işine bakılır. Maddesi olmayan eski projede projenin son
/// `verify` işi tek madde sayılır. Projenin evresine bakmaz.
int mergedWithoutTests(TeamProject project) {
  if (project.features.isEmpty) {
    return _verifyNotRun(lastJobOfStage(project, TeamStage.verify)) ? 1 : 0;
  }
  // Eski → yeni: maddenin sonraki işi öncekinin yerine geçer.
  final lastVerify = {
    for (final job in project.jobs)
      if (job.stage == TeamStage.verify) job.featureSeq: job,
  };
  return project.features
      .where(
        (f) =>
            f.state == TeamFeatureState.merged &&
            _verifyNotRun(lastVerify[f.seq]),
      )
      .length;
}

/// Doğrulama hiçbir komut koşmadan bitmiş mi: iş `done` ve sonucu sabit
/// cümleyi taşıyor.
bool _verifyNotRun(TeamJob? job) =>
    job?.status == TeamJobStatus.done &&
    (job?.result?.contains(_verifyNotDefinedMessage) ?? false);
