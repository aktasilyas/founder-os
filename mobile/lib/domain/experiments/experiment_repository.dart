import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';

/// Hipotez ve deney deposu (BETA-B1). Her yazma kaydı ve olayı aynı işlemde
/// yazar; hata durumunda ne kayıt ne olay yazılır.
///
/// Hatalar (`idea_errors.dart`): `NotFoundError` (kayıt yok ya da başka
/// sahibin), `HypothesisStateError` (bağlı fikir `go` değil),
/// `ExperimentStateError` (sonuç ya da karar zaten yazılmış),
/// `DecisionGateError` (karar izinli değil; BETA-B2), `ValidationError`.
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

  /// Deneyin kararı; yoksa null. Yalnız aynı sahibin (BETA-B2).
  Stream<ExperimentDecision?> watchDecision(String experimentId);

  /// Deney için tek, değişmez kararı yazar (BETA-B2). Bağlam (deney,
  /// hipotez, fikir, kanıt) aynı işlemde okunur, `allowedDecisions` ile
  /// denetlenir, sonra yazılır. `go` için [evidenceId] zorunlu, ötekilerde
  /// boş; `pivot` için [pivotKind] ve [pivotStatement] zorunlu, ötekilerde
  /// boş (uyuşmazlık `ArgumentError`). `pivot` yeni hipotezi aynı işlemde
  /// açar (olay `hypothesis.added`). Olay `experiment.decided`
  /// {experimentId, decision}. Fikrin durumu değişmez.
  Future<ExperimentDecision> decide({
    required String experimentId,
    required Decision decision,
    required String rationale,
    String? evidenceId,
    HypothesisKind? pivotKind,
    String? pivotStatement,
  });
}
