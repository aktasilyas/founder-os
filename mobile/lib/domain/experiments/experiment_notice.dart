import 'package:meta/meta.dart';

import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';

// "Projeye dönüştür"den önceki uyarının seçim kuralı (V1-DENEY-3a;
// docs/teknik/v1-deney-ekrani.md §3). Her deney ve deneyi olmayan her hipotez
// bir kayıttır; yalnız en kötü haber öne çıkar, böylece başarılı bir deney
// başarısızı gizleyemez. Cümle ve ton burada değildir.

/// Öne çıkan kaydın türü. Bildirim sırası öncelik sırasıdır: küçük olan
/// öndedir.
enum NoticeKind {
  /// Karar "Bırak".
  stopped,

  /// Karar yok, sonuç bırakma eşiğinde.
  failed,

  /// Karar yok, sonuç iki eşiğin arasında.
  inconclusive,

  /// Karar ve sonuç yok, süre geçti.
  overdue,

  /// Karar yok, başarı eşiği karşılandı ama kaynak `real` değil.
  unverifiedSuccess,

  /// Karar "Riskle ilerle".
  riskAccepted,

  /// Hipotezin deneyi yok.
  untested,

  /// Karar ve sonuç yok, süre var.
  running,

  /// Karar yok, başarı eşiği karşılandı, kaynak `real`.
  succeeded,

  /// Karar "Pivot".
  pivoted,

  /// Karar "Devam".
  continued,
}

/// Uyarının içeriği.
@immutable
sealed class ExperimentNotice {
  const ExperimentNotice();
}

/// Fikrin hiç hipotezi yok: deney yapılmadı.
final class NoHypothesisNotice extends ExperimentNotice {
  const NoHypothesisNotice();
}

/// Öndeki kayıt.
final class RecordNotice extends ExperimentNotice {
  const RecordNotice({
    required this.kind,
    required this.hypothesis,
    required this.experiment,
    required this.remaining,
  });

  final NoticeKind kind;
  final Hypothesis hypothesis;

  /// Yalnız [NoticeKind.untested] için null.
  final Experiment? experiment;

  /// Bu kayıt dışında kalan kayıt sayısı.
  final int remaining;

  /// Sonuç bırakma eşiğinde mi; "Riskle ilerle" kararında da okunur.
  bool get resultFailed {
    final e = experiment;
    return e != null && resultOutcome(e) == ResultOutcome.stopHit;
  }
}

/// [hypotheses] için öne çıkacak kaydı seçer; girdi sırası sonucu
/// değiştirmez. [experimentsByHypothesis] hipotez kimliğiyle,
/// [decisionByExperiment] deney kimliğiyle okunur. Eksik anahtar "deneyi yok"
/// ya da "kararı yok" demektir; henüz yüklenmemiş veriyle çağrılmaz.
ExperimentNotice experimentNotice({
  required Iterable<Hypothesis> hypotheses,
  required Map<String, List<Experiment>> experimentsByHypothesis,
  required Map<String, ExperimentDecision> decisionByExperiment,
  required DateTime now,
}) {
  _Record? first;
  var count = 0;
  void add(_Record r) {
    count++;
    final f = first;
    if (f == null || _compare(r, f) < 0) first = r;
  }

  for (final h in hypotheses) {
    final experiments = experimentsByHypothesis[h.id] ?? const [];
    if (experiments.isEmpty) {
      add((kind: NoticeKind.untested, hypothesis: h, experiment: null));
    }
    for (final e in experiments) {
      final kind = _kindOf(e, decisionByExperiment[e.id]?.decision, now);
      add((kind: kind, hypothesis: h, experiment: e));
    }
  }

  final f = first;
  if (f == null) return const NoHypothesisNotice();
  return RecordNotice(
    kind: f.kind,
    hypothesis: f.hypothesis,
    experiment: f.experiment,
    remaining: count - 1,
  );
}

typedef _Record = ({
  NoticeKind kind,
  Hypothesis hypothesis,
  Experiment? experiment,
});

/// Önce tür; eşitse yeni olan, o da eşitse büyük kimlik öndedir.
int _compare(_Record a, _Record b) {
  final byKind = a.kind.index.compareTo(b.kind.index);
  if (byKind != 0) return byKind;
  final byTime = _createdAt(b).compareTo(_createdAt(a));
  return byTime != 0 ? byTime : _id(b).compareTo(_id(a));
}

DateTime _createdAt(_Record r) =>
    r.experiment?.createdAt ?? r.hypothesis.createdAt;

String _id(_Record r) => r.experiment?.id ?? r.hypothesis.id;

NoticeKind _kindOf(Experiment e, Decision? decision, DateTime now) =>
    switch (decision) {
      Decision.stop => NoticeKind.stopped,
      Decision.riskProceed => NoticeKind.riskAccepted,
      Decision.pivot => NoticeKind.pivoted,
      Decision.go => NoticeKind.continued,
      null => switch (experimentState(e, now)) {
        ExperimentState.overdue => NoticeKind.overdue,
        ExperimentState.running => NoticeKind.running,
        ExperimentState.resulted => _resultKind(e),
      },
    };

NoticeKind _resultKind(Experiment e) => switch (resultOutcome(e)) {
  ResultOutcome.stopHit => NoticeKind.failed,
  ResultOutcome.success =>
    e.resultSource == ResultSource.real
        ? NoticeKind.succeeded
        : NoticeKind.unverifiedSuccess,
  // `pending` burada değeri boş sonuçtur (şema yasaklar, tür izin verir):
  // kayıt atlanmaz, belirsiz sayılır.
  ResultOutcome.inconclusive ||
  ResultOutcome.pending => NoticeKind.inconclusive,
};
