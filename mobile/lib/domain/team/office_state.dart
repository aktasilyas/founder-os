import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Ofis sahnesindeki karakter pozu (D-EKRANLAR "D1 Bugün"). `calisiyor`,
/// `bitti`, `takildi` ve `bekliyor` görsellerine karşılık gelir.
enum Pose { working, done, stuck, waiting }

/// Durum satırının hâli.
enum OfficeMood { agentWorking, bridgeWorking, awaitingDecision, stuck, idle }

class DeskState {
  const DeskState({
    required this.role,
    required this.pose,
    this.bubble,
    this.waitingBubble = false,
  });

  final String role;
  final Pose pose;

  /// Çalışan masada şimdiki zamanlı son etkinlik; yoksa null.
  final ActivityText? bubble;

  /// Bekleyen masada "Kararını bekliyorum" balonu (metni sunum üretir).
  final bool waitingBubble;
}

class OfficeState {
  const OfficeState({
    required this.focusProjectId,
    required this.mood,
    required this.activeRole,
    required this.desks,
  });

  final String? focusProjectId;
  final OfficeMood mood;

  /// Durum satırındaki rol: çalışan, kararını bekleyen ya da takılan rol.
  /// Köprü çalışıyorsa, takılan iş köprününse ya da boştaysa null.
  final String? activeRole;

  /// `OfficeLayout.slots` sırasıyla: araştırmacı, şef, geliştirici, inceleyici.
  final List<DeskState> desks;
}

const _roles = <(String, TeamStage)>[
  ('arastirmaci', TeamStage.research),
  ('sef', TeamStage.scope),
  ('gelistirici', TeamStage.develop),
  ('inceleyici', TeamStage.review),
];

String? _roleOf(TeamStage stage) {
  for (final (role, s) in _roles) {
    if (s == stage) return role;
  }
  return null;
}

/// Odak proje: evresi `working` olan; yoksa en son olayı olan
/// `awaitingDecision`; yoksa `failed`; yoksa null. Aynı evrede en yeni
/// etkinlik (`lastEventAt`, yoksa `createdAt`) kazanır; eşitlikte kimlik.
/// Arşivlenmiş projeler sayılmaz.
String? focusProjectId(List<TeamProjectSummary> projects) {
  for (final phase in [
    TeamPhase.working,
    TeamPhase.awaitingDecision,
    TeamPhase.failed,
  ]) {
    TeamProjectSummary? best;
    for (final p in projects) {
      if (p.phase != phase || p.archivedAt != null) continue;
      if (best == null || _newer(p, best)) best = p;
    }
    if (best != null) return best.id;
  }
  return null;
}

DateTime _activityAt(TeamProjectSummary p) => p.lastEventAt ?? p.createdAt;

bool _newer(TeamProjectSummary a, TeamProjectSummary b) {
  final byTime = _activityAt(a).compareTo(_activityAt(b));
  return byTime != 0 ? byTime > 0 : a.id.compareTo(b.id) < 0;
}

/// Sahnenin durumu: dört masanın pozu ve durum satırının hâli. [focus] null
/// ise dört masa `done`, ruh hali `idle`. [events] odak projenin olaylarıdır.
OfficeState officeState(TeamProject? focus, List<TeamEvent> events) {
  if (focus == null) {
    return OfficeState(
      focusProjectId: null,
      mood: OfficeMood.idle,
      activeRole: null,
      desks: [
        for (final (role, _) in _roles) DeskState(role: role, pose: Pose.done),
      ],
    );
  }
  final desks = [
    for (final (role, stage) in _roles)
      _desk(role, lastJobOfStage(focus, stage), events),
  ];
  final (mood, activeRole) = _mood(focus);
  return OfficeState(
    focusProjectId: focus.id,
    mood: mood,
    activeRole: activeRole,
    desks: desks,
  );
}

DeskState _desk(String role, TeamJob? job, List<TeamEvent> events) {
  if (job == null) return DeskState(role: role, pose: Pose.done);
  switch (job.status) {
    case TeamJobStatus.running:
      return DeskState(
        role: role,
        pose: Pose.working,
        bubble: _bubble(job, events),
      );
    case TeamJobStatus.waitingGate:
      return DeskState(role: role, pose: Pose.waiting, waitingBubble: true);
    case TeamJobStatus.failed || TeamJobStatus.cancelled:
      return DeskState(role: role, pose: Pose.stuck);
    default:
      return DeskState(role: role, pose: Pose.done);
  }
}

ActivityText? _bubble(TeamJob job, List<TeamEvent> events) {
  TeamEvent? last;
  for (final e in events) {
    if (e.type != TeamEventType.tool || e.jobId != job.id) continue;
    if (e.agent == bridgeAgent) continue;
    if (last == null || e.globalId > last.globalId) last = e;
  }
  return last == null ? null : activityText(last, tense: ActivityTense.present);
}

(OfficeMood, String?) _mood(TeamProject focus) {
  final last = focus.jobs.isEmpty ? null : focus.jobs.last;
  if (last == null) return (OfficeMood.idle, null);
  return switch (focus.phase) {
    TeamPhase.working => switch (_roleOf(last.stage)) {
      final String role => (OfficeMood.agentWorking, role),
      null =>
        last.stage == TeamStage.verify || last.stage == TeamStage.merge
            ? (OfficeMood.bridgeWorking, null)
            : (OfficeMood.idle, null),
    },
    TeamPhase.awaitingDecision => (
      OfficeMood.awaitingDecision,
      _roleOf(last.stage),
    ),
    TeamPhase.failed => (OfficeMood.stuck, _roleOf(last.stage)),
    TeamPhase.stopped ||
    TeamPhase.merged ||
    TeamPhase.unknown => (OfficeMood.idle, null),
  };
}
