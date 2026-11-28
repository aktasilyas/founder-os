import 'package:collection/collection.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Yol haritası maddesinin görünen durumu (D12 kartı ve D13 satırı).
enum FeatureStatus {
  merged,

  /// Süren madde, son işi kapıda.
  waitingDecision,

  /// Süren madde, son işi düşmüş ya da iptal edilmiş.
  stuck,

  /// Süren madde; [FeatureProgress.stage] son işin aşaması.
  working,
  pending,
  unknown,
}

/// Bir maddenin işlerinden türetilen durumu.
class FeatureProgress {
  const FeatureProgress({
    required this.feature,
    required this.status,
    this.stage,
    this.mergedAt,
  });

  final TeamFeature feature;
  final FeatureStatus status;

  /// Süren maddenin son işinin aşaması; işi yoksa null.
  final TeamStage? stage;

  /// Birleşen maddenin birleştirme işinin saati; yoksa null.
  final DateTime? mergedAt;
}

/// Görünen madde sayıları. Bilinmeyen durumlu madde yalnız [total]'e girer.
class FeatureCounts {
  const FeatureCounts({
    required this.total,
    required this.merged,
    required this.active,
    required this.pending,
    this.stuck = 0,
  });

  final int total;
  final int merged;

  /// Sürenler; kapıda bekleyenler dahil, takılanlar hariç ([stuck]).
  final int active;
  final int pending;

  /// Takılan maddeler (M7: "sürüyor"a sayılmaz).
  final int stuck;
}

/// Çıkarılmamış maddeler (`seq` artan) ve her birinin durumu. Maddenin işleri
/// `featureSeq` ile eşleşir; sonuncusu durumu belirler.
List<FeatureProgress> featureProgress(TeamProject project) => [
  for (final f in project.features)
    if (f.state != TeamFeatureState.dropped) _progress(project, f),
];

FeatureProgress _progress(TeamProject project, TeamFeature f) {
  final jobs = project.jobs.where((j) => j.featureSeq == f.seq);
  final last = jobs.lastOrNull;
  switch (f.state) {
    case TeamFeatureState.merged:
      final merge = jobs.lastWhereOrNull(
        (j) => j.stage == TeamStage.merge && j.status == TeamJobStatus.done,
      );
      return FeatureProgress(
        feature: f,
        status: FeatureStatus.merged,
        mergedAt: merge?.updatedAt,
      );
    case TeamFeatureState.active:
      final status = switch (last?.status) {
        TeamJobStatus.waitingGate => FeatureStatus.waitingDecision,
        TeamJobStatus.failed ||
        TeamJobStatus.cancelled ||
        TeamJobStatus.rejected => FeatureStatus.stuck,
        _ => FeatureStatus.working,
      };
      return FeatureProgress(feature: f, status: status, stage: last?.stage);
    case TeamFeatureState.pending:
      return FeatureProgress(feature: f, status: FeatureStatus.pending);
    case TeamFeatureState.dropped || TeamFeatureState.unknown:
      return FeatureProgress(feature: f, status: FeatureStatus.unknown);
  }
}

/// Gösterim sırası: köprünün yürütme sırası (`Features.NextPending`). Önce
/// bekleyen olmayanlar `seq` artan; sonra bekleyenler, onlarda önce
/// düzeltmeler, sonra ötekiler (ikisi de `seq` artan). `seq` ve rozet
/// numarası değişmez; numaralar sırasız görünebilir. D13 ve D12 kartı bunu
/// kullanır.
List<FeatureProgress> roadmapOrder(List<FeatureProgress> rows) {
  int group(FeatureProgress r) => r.status != FeatureStatus.pending
      ? 0
      : r.feature.kind == TeamFeatureKind.fix
      ? 1
      : 2;
  return [...rows]..sort((a, b) {
    final g = group(a).compareTo(group(b));
    return g != 0 ? g : a.feature.seq.compareTo(b.feature.seq);
  });
}

FeatureCounts featureCounts(List<FeatureProgress> rows) {
  bool isActive(FeatureStatus s) =>
      s == FeatureStatus.working || s == FeatureStatus.waitingDecision;
  return FeatureCounts(
    total: rows.length,
    merged: rows.where((r) => r.status == FeatureStatus.merged).length,
    active: rows.where((r) => isActive(r.status)).length,
    pending: rows.where((r) => r.status == FeatureStatus.pending).length,
    stuck: rows.where((r) => r.status == FeatureStatus.stuck).length,
  );
}

/// D12 kartının penceresi: en çok [size] satır, süren madde ortada. Çapa
/// süren madde; yoksa son birleşen; o da yoksa ilk madde. Pencere listenin
/// başına ve sonuna dayanınca kayar.
List<FeatureProgress> roadmapWindow(
  List<FeatureProgress> rows, {
  int size = 3,
}) {
  if (rows.isEmpty || size < 1) return const [];
  var anchor = rows.indexWhere(
    (r) => r.feature.state == TeamFeatureState.active,
  );
  if (anchor < 0) {
    anchor = rows.lastIndexWhere((r) => r.status == FeatureStatus.merged);
  }
  if (anchor < 0) anchor = 0;
  final last = rows.length > size ? rows.length - size : 0;
  final start = (anchor - 1).clamp(0, last);
  final end = start + size > rows.length ? rows.length : start + size;
  return rows.sublist(start, end);
}

/// Maddenin sırası → adı (çıkarılanlar dahil); etkinlik cümleleri için.
Map<int, String> featureTitles(TeamProject project) => {
  for (final f in project.features) f.seq: f.title,
};

/// D12 kartı çizilecek mi: görünen madde var ve proje plan sonrasında.
bool showsRoadmapCard(TeamProject project) =>
    !isPrePlanStage(project.stage) && featureProgress(project).isNotEmpty;
