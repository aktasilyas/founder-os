import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Çubuğun üç hâli (D-EKRANLAR "İlerleme çubuğu").
enum StageProgressKind {
  /// Plan onayından önce: Araştırma, Kapsam, Plan (3 parça).
  prePlan,

  /// Plan onaylı: yol haritasındaki iş sayısı kadar parça.
  roadmap,

  /// Yol haritası olmayan eski K4 projesi: altı parça.
  legacy,
}

/// İlerleme çubuğunun verisi: `total` parça, `done` dolu parça sayısı,
/// `current` geçerli parçanın sırası (iş arasında -1; geçerli parça yok).
class StageProgress {
  const StageProgress({
    required this.done,
    required this.current,
    required this.phase,
    required this.captionKey,
    this.total = 6,
    this.kind = StageProgressKind.legacy,
    this.item = 0,
    this.itemTitle,
    this.step,
    this.allMerged = false,
  });

  /// Dolu parça sayısı. Birleştirilmişte `total`.
  final int done;

  /// Geçerli parçanın sırası (0 tabanlı); yok ise -1. Eski ve plan öncesi
  /// çubukta yazı `current + 1` / `total` olarak kurulur.
  final int current;
  final TeamPhase phase;

  /// Aşama adının anahtarı (`research`, `scope`, `plan`, `spec`, `develop`,
  /// `verify`, `review`, `merge`; bilinmeyende `unknown`). Türkçe metin sunumda
  /// üretilir.
  final String captionKey;

  /// Parça sayısı.
  final int total;
  final StageProgressKind kind;

  /// Yol haritası çubuğunda alt yazıdaki iş sırası (1 tabanlı). Süren iş
  /// varsa `merged + 1`, yoksa son birleşenin sırası; hiç iş başlamadıysa 0.
  final int item;

  /// Alt yazıdaki işin adı; bilinmiyorsa null.
  final String? itemTitle;

  /// Yol haritası çubuğunda işin içindeki adım (0-4: Görev tanımı, Geliştirme,
  /// Doğrulama, İnceleme, Birleştirme); bütün işler birleşince null.
  final int? step;

  /// Bütün işler birleşti (yol haritası çubuğu).
  final bool allMerged;
}

/// Plan onayından önceki aşamalar.
const _prePlan = <TeamStage>[
  TeamStage.research,
  TeamStage.scope,
  TeamStage.plan,
];

/// Plan onayından önceki aşama mı (araştırma, kapsam, plan).
bool isPrePlanStage(TeamStage stage) => _prePlan.contains(stage);

/// İşin içindeki adımlar (nokta sırası); yol haritası maddesinin aşamaları.
const featureStages = <TeamStage>[
  TeamStage.spec,
  TeamStage.develop,
  TeamStage.verify,
  TeamStage.review,
  TeamStage.merge,
];

/// Çubuğu belirler. Sıra: (1) `research`/`scope`/`plan` aşamasında üç parçalı
/// plan öncesi çubuk (yol haritası varsa bile; plan henüz onaylı değil);
/// (2) yol haritası olan ve `total > 0` proje `roadmap.total` parçalı çubuk;
/// (3) geri kalanı eski altı parçalı çubuk (bilinmeyen aşama, yol haritasız
/// `spec`, yol haritasız birleştirilmiş proje dahil).
/// [p] bir [TeamProject] ise iş arasında alt yazının adı `features`'tan gelir.
StageProgress stageProgress(TeamProjectSummary p) {
  final prePlanIndex = _prePlan.indexOf(p.stage);
  if (prePlanIndex >= 0 && p.phase != TeamPhase.merged) {
    return StageProgress(
      done: prePlanIndex,
      current: prePlanIndex,
      phase: p.phase,
      captionKey: p.stage.name,
      total: _prePlan.length,
      kind: StageProgressKind.prePlan,
    );
  }
  final roadmap = p.roadmap;
  final step = featureStages.indexOf(p.stage);
  if (roadmap != null &&
      roadmap.total > 0 &&
      (step >= 0 || p.phase == TeamPhase.merged)) {
    return _roadmapProgress(p, roadmap, step);
  }
  return _legacy(p);
}

StageProgress _roadmapProgress(
  TeamProjectSummary p,
  TeamRoadmap roadmap,
  int step,
) {
  final total = roadmap.total;
  final merged = roadmap.merged.clamp(0, total);
  if (p.phase == TeamPhase.merged) {
    return StageProgress(
      done: total,
      current: -1,
      phase: p.phase,
      captionKey: TeamStage.merge.name,
      total: total,
      kind: StageProgressKind.roadmap,
      item: total,
      allMerged: true,
    );
  }
  final cur = roadmap.current;
  String? title;
  if (cur != null) {
    title = cur.title;
  } else if (p is TeamProject) {
    for (final f in p.features.reversed) {
      if (f.state == TeamFeatureState.merged) {
        title = f.title;
        break;
      }
    }
  }
  return StageProgress(
    done: merged,
    current: cur != null && merged < total ? merged : -1,
    phase: p.phase,
    captionKey: p.stage.name,
    total: total,
    kind: StageProgressKind.roadmap,
    item: cur != null ? merged + 1 : merged,
    itemTitle: title,
    step: step,
  );
}

/// Eski K4 çubuğu: son işin aşama sırası; birleştirilmiş proje altı parçayı
/// da doldurur.
StageProgress _legacy(TeamProjectSummary p) {
  if (p.phase == TeamPhase.merged) {
    return StageProgress(
      done: _order.length,
      current: _order.length - 1,
      phase: p.phase,
      captionKey: TeamStage.merge.name,
    );
  }
  final index = _order.indexOf(p.stage);
  final current = index < 0 ? 0 : index;
  return StageProgress(
    done: current,
    current: current,
    phase: p.phase,
    captionKey: index < 0 ? TeamStage.unknown.name : p.stage.name,
  );
}

const _order = <TeamStage>[
  TeamStage.research,
  TeamStage.scope,
  TeamStage.develop,
  TeamStage.verify,
  TeamStage.review,
  TeamStage.merge,
];
