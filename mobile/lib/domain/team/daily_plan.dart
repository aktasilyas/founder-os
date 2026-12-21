import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Günlük plan kaleminin türü (F1, `docs/teknik/f1-gunluk-plan.md` 1. bölüm):
/// P1 `running`, P2 `queued`, P3 `idle` (ara an, işsiz ya da ayrıntısız
/// proje). Bildirim sırası planın grup sırasıdır.
enum DailyPlanKind { running, queued, idle }

/// Planın bir kalemi. Kalem yalnız gösterir; hiçbir işi başlatmaz,
/// durdurmaz, sırasını değiştirmez.
class DailyPlanItem {
  const DailyPlanItem({
    required this.project,
    required this.kind,
    required this.stage,
    required this.sortTime,
    this.currentTitle,
    this.merged,
    this.total,
    this.nextTitle,
  });

  final TeamProjectSummary project;
  final DailyPlanKind kind;
  final TeamStage stage;

  /// Grup içindeki sıra zamanı: `running` ve `queued` için son işin
  /// `createdAt`'ı; `idle` için projenin `lastEventAt`'ı, o yoksa `createdAt`.
  final DateTime sortTime;

  /// Süren yol haritası maddesinin başlığı; yoksa null.
  final String? currentTitle;

  /// Birleşen ve toplam madde sayısı; yol haritası yoksa null.
  final int? merged;
  final int? total;

  /// `seq` sırasıyla ilk bekleyen maddenin başlığı; ayrıntı ya da bekleyen
  /// madde yoksa null.
  final String? nextTitle;
}

class DailyPlan {
  const DailyPlan({required this.items, required this.truncated});

  /// En çok [dailyPlanLimit] kalem, sıralı.
  final List<DailyPlanItem> items;

  /// Sınır yüzünden [items]'a girmeyen kalem sayısı.
  final int truncated;
}

/// Plandaki en çok kalem sayısı.
const dailyPlanLimit = 5;

/// Günlük plan (F1 Dilim 1): arşivlenmemiş ve evresi `working` olan
/// projelerden proje başına en çok bir kalem. Diğer evreler karar kuyruğunun
/// ya da özetin konusudur, plana girmez.
///
/// [details] proje kimliğine göre ayrıntıdır; okunamayan proje için yoktur ve
/// kalem `idle` olur. Sıra: koşan, sıradaki, ara an; grup içinde sıra zamanı
/// eski olan önce; eşitlikte proje kimliği artan.
///
/// [now] bugün kullanılmaz; ekranın göreli zamanı için imzada durur.
DailyPlan dailyPlan(
  List<TeamProjectSummary> projects,
  Map<String, TeamProject> details,
  DateTime now,
) {
  final seen = <String>{};
  final items = [
    for (final p in projects)
      if (p.archivedAt == null &&
          p.phase == TeamPhase.working &&
          seen.add(p.id))
        _item(p, details[p.id]),
  ];
  items.sort((a, b) {
    final byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    final byTime = a.sortTime.compareTo(b.sortTime);
    return byTime != 0 ? byTime : a.project.id.compareTo(b.project.id);
  });
  final shown = items.take(dailyPlanLimit).toList();
  return DailyPlan(items: shown, truncated: items.length - shown.length);
}

DailyPlanItem _item(TeamProjectSummary p, TeamProject? detail) {
  final last = detail?.jobs.lastOrNull;
  final idleTime = p.lastEventAt ?? p.createdAt;
  final (kind, sortTime) = switch (last?.status) {
    TeamJobStatus.running => (DailyPlanKind.running, last!.createdAt),
    TeamJobStatus.queued => (DailyPlanKind.queued, last!.createdAt),
    _ => (DailyPlanKind.idle, idleTime),
  };
  return DailyPlanItem(
    project: p,
    kind: kind,
    stage: p.stage,
    sortTime: sortTime,
    currentTitle: p.roadmap?.current?.title,
    merged: p.roadmap?.merged,
    total: p.roadmap?.total,
    nextTitle: _firstPending(detail?.features ?? const [])?.title,
  );
}

/// Köprü maddeleri `seq` artan gönderir; sıra yine de varsayılmaz.
TeamFeature? _firstPending(List<TeamFeature> features) {
  TeamFeature? first;
  for (final f in features) {
    if (f.state != TeamFeatureState.pending) continue;
    if (first == null || f.seq < first.seq) first = f;
  }
  return first;
}
