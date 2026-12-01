import 'package:founder_os/domain/experiments/experiment.dart';

/// Hipotez ve deney deposu (BETA-B1). Her yazma kaydı ve olayı aynı işlemde
/// yazar; hata durumunda ne kayıt ne olay yazılır.
///
/// Hatalar (`idea_errors.dart`): `NotFoundError` (kayıt yok ya da başka
/// sahibin), `HypothesisStateError` (bağlı fikir `go` değil),
/// `ExperimentStateError` (sonuç zaten yazılmış), `ValidationError`.
abstract interface class ExperimentRepository {
  /// Fikrin hipotezleri, kayıt sırasıyla; yalnız aynı sahibin.
  Stream<List<Hypothesis>> watchHypotheses(String ideaId);

  /// Hipotezin deneyleri, kayıt sırasıyla; yalnız aynı sahibin.
  Stream<List<Experiment>> watchExperiments(String hypothesisId);

  /// `go` durumundaki fikre hipotez ekler. Olay `hypothesis.added`.
  Future<Hypothesis> addHypothesis({
    required String ideaId,
    required HypothesisKind kind,
    required String statement,
  });

  /// Hipoteze deney ekler; ölçüt, birim, yön ve eşikler sonradan
  /// değişmez. Olay `experiment.added`.
  Future<Experiment> addExperiment({
    required String hypothesisId,
    required String method,
    required String metric,
    required String unit,
    required Direction direction,
    required double successValue,
    required double stopValue,
    required DateTime deadline,
  });

  /// Deneyin sonucunu bir kez yazar. Olay `experiment.result_recorded`.
  Future<Experiment> recordResult({
    required String experimentId,
    required double value,
    required ResultSource source,
    String? ref,
  });
}
