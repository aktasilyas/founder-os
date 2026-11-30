import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/usage.dart';

/// Proje evresi (köprüde son işten türetilir).
enum TeamPhase { working, awaitingDecision, stopped, failed, merged, unknown }

/// Projenin son `message` dışı olayı (köprü `lastActivity`; eski köprülerde yok).
class TeamLastActivity {
  const TeamLastActivity({
    required this.agent,
    required this.type,
    required this.text,
    required this.ts,
    required this.stage,
  });

  final String agent;
  final TeamEventType type;
  final String text;
  final DateTime ts;
  final TeamStage stage;
}

class TeamProjectSummary {
  const TeamProjectSummary({
    required this.id,
    required this.name,
    required this.idea,
    required this.createdAt,
    required this.phase,
    required this.stage,
    this.gate,
    this.branch,
    this.lastEventAt,
    this.archivedAt,
    this.lastActivity,
    this.roadmap,
    this.sourceIdeaId,
  });

  final String id;
  final String name;
  final String idea;
  final DateTime createdAt;
  final TeamPhase phase;
  final TeamStage stage;

  /// Karar bekleniyorsa kapının adı (`kapsam`, `plan`, `birlestirme`).
  final String? gate;
  final String? branch;

  /// Hiç olay yoksa null.
  final DateTime? lastEventAt;
  final DateTime? archivedAt;

  /// Köprü göndermediyse ya da hiç etkinlik yoksa null.
  final TeamLastActivity? lastActivity;

  /// Yol haritası sayıları; K4 köprüsü göndermezse null.
  final TeamRoadmap? roadmap;

  /// Projenin açıldığı fikrin kimliği (RADAR-2). Opak bir bağdır; yetki ya da
  /// karar kanıtı değildir. Eski köprü göndermez: null.
  final String? sourceIdeaId;

  /// Kapı metninin türü; kapı yoksa null, tanınmayan metin `unknown`.
  TeamGate? get gateKind {
    final g = gate;
    if (g == null) return null;
    for (final v in TeamGate.values) {
      if (v != TeamGate.unknown && v.name == g) return v;
    }
    return TeamGate.unknown;
  }
}

class TeamProject extends TeamProjectSummary {
  const TeamProject({
    required super.id,
    required super.name,
    required super.idea,
    required super.createdAt,
    required super.phase,
    required super.stage,
    super.gate,
    super.branch,
    super.lastEventAt,
    super.archivedAt,
    super.lastActivity,
    super.roadmap,
    super.sourceIdeaId,
    this.jobs = const [],
    this.features = const [],
    this.usage,
  });

  /// Eski → yeni.
  final List<TeamJob> jobs;

  /// Yol haritası maddeleri, `seq` artan; K4 köprüsünde boş.
  final List<TeamFeature> features;

  /// Kullanım raporu; K4 köprüsünde null.
  final TeamUsageReport? usage;
}

/// Köprü sınırı bildirmezse (eski köprü) varsayılan aktif proje sınırı.
const defaultActiveProjectLimit = 2;

/// Aktif sayılan proje sayısı: çalışan, karar bekleyen ve takılan.
int activeProjectCount(Iterable<TeamProjectSummary> projects) => projects
    .where(
      (p) =>
          p.phase == TeamPhase.working ||
          p.phase == TeamPhase.awaitingDecision ||
          p.phase == TeamPhase.failed,
    )
    .length;

/// [ideaId] fikrinden açılmış arşivlenmemiş proje; birden çoksa en yenisi,
/// yoksa null (RADAR-2b). Teklik otoritesi köprüdür; bu yalnız görünümdür.
TeamProjectSummary? projectForIdea(
  Iterable<TeamProjectSummary> projects,
  String ideaId,
) {
  TeamProjectSummary? found;
  for (final p in projects) {
    if (p.sourceIdeaId != ideaId || p.archivedAt != null) continue;
    if (found == null || p.createdAt.isAfter(found.createdAt)) found = p;
  }
  return found;
}

/// P1 sırası: karar bekleyen, takılan, süren, en sonda durdurulan ve
/// birleştirilen, ondan sonra bilinmeyen; grup içinde yeni → eski.
List<TeamProjectSummary> sortForList(List<TeamProjectSummary> projects) {
  int group(TeamPhase phase) => switch (phase) {
    TeamPhase.awaitingDecision => 0,
    TeamPhase.failed => 1,
    TeamPhase.working => 2,
    TeamPhase.stopped || TeamPhase.merged => 3,
    TeamPhase.unknown => 4,
  };
  final sorted = [...projects];
  sorted.sort((a, b) {
    final byGroup = group(a.phase).compareTo(group(b.phase));
    if (byGroup != 0) return byGroup;
    final byDate = b.createdAt.compareTo(a.createdAt);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  });
  return sorted;
}
