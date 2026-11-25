import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Aşama çubuğunun verisi (D-EKRANLAR "Aşama çubuğu"): altı parça, `done`
/// tamamlanan sayısı, `current` geçerli parçanın sırası (0-5).
class StageProgress {
  const StageProgress({
    required this.done,
    required this.current,
    required this.phase,
    required this.captionKey,
  });

  /// Dolu parça sayısı (0-6). Birleştirilmişte 6.
  final int done;

  /// Geçerli parçanın sırası (0-5); yazı `current + 1` / 6 olarak kurulur.
  final int current;
  final TeamPhase phase;

  /// Aşama adının anahtarı (`research`, `scope`, `develop`, `verify`,
  /// `review`, `merge`; bilinmeyende `unknown`). Türkçe metin sunumda üretilir.
  final String captionKey;
}

/// Projenin son işinin aşama sırası çubuğu belirler; birleştirilmiş proje
/// altı parçayı da doldurur.
StageProgress stageProgress(TeamProjectSummary p) {
  if (p.phase == TeamPhase.merged) {
    return StageProgress(
      done: _stageCount,
      current: _stageCount - 1,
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

final _stageCount = _order.length;
