import 'package:collection/collection.dart';
import 'package:founder_os/domain/team/roadmap.dart';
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
  });

  final int total;
  final int merged;

  /// Sürenler; kapıda bekleyen ve takılanlar dahil.
  final int active;
  final int pending;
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
        TeamJobStatus.failed || TeamJobStatus.cancelled => FeatureStatus.stuck,
        _ => FeatureStatus.working,
      };
      return FeatureProgress(feature: f, status: status, stage: last?.stage);
    case TeamFeatureState.pending:
      return FeatureProgress(feature: f, status: FeatureStatus.pending);
    case TeamFeatureState.dropped || TeamFeatureState.unknown:
      return FeatureProgress(feature: f, status: FeatureStatus.unknown);
  }
}

FeatureCounts featureCounts(List<FeatureProgress> rows) {
  bool isActive(FeatureStatus s) =>
      s == FeatureStatus.working ||
      s == FeatureStatus.waitingDecision ||
      s == FeatureStatus.stuck;
  return FeatureCounts(
    total: rows.length,
    merged: rows.where((r) => r.status == FeatureStatus.merged).length,
    active: rows.where((r) => isActive(r.status)).length,
    pending: rows.where((r) => r.status == FeatureStatus.pending).length,
  );
}
