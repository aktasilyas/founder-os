import 'package:meta/meta.dart';

import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/common/text_rules.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

// Deney kararı (BETA-B2). Sonucu yazılmış ya da süresi geçmiş deney için tek,
// değişmez karar. `go` yalnız gerçek, ref'li, başarı eşiğini karşılayan sonuç
// ve aynı fikrin elle girilmiş, destekleyen, en az orta güçteki kanıtıyla;
// gerekçe bunu aşmaz. `riskProceed` ayrı kayıttır, GO sayılmaz. Aynı kural
// veritabanında `experiment_decisions` tetikleyicilerindedir; bu dosya onlarla
// aynı girdiye aynı kararı verir (süre geçmişliği yalnız burada: veritabanı
// saat bilmez).

/// Karar gerekçesinin en çok uzunluğu (kırpılmış, karakter).
const int decisionRationaleMaxLength = 500;

/// Deney kararı.
enum Decision {
  go('go'),
  pivot('pivot'),
  stop('stop'),
  riskProceed('risk_proceed');

  const Decision(this.json);
  final String json;

  static Decision fromJson(String value) => values.firstWhere(
    (d) => d.json == value,
    orElse: () => throw ArgumentError.value(value, 'value', 'Bilinmeyen karar'),
  );
}

/// Sonucun eşiklere göre yeri.
enum ResultOutcome { pending, success, stopHit, inconclusive }

/// Sonuç yoksa `pending`; başarı eşiğini karşılıyorsa `success`; durdurma
/// eşiğini karşılıyorsa `stopHit`; arada `inconclusive`. Eşitlik eşiği
/// karşılar.
ResultOutcome resultOutcome(Experiment e) {
  final v = e.resultValue;
  if (!e.hasResult || v == null) return ResultOutcome.pending;
  return switch (e.direction) {
    Direction.higherIsBetter =>
      v >= e.successValue
          ? ResultOutcome.success
          : v <= e.stopValue
          ? ResultOutcome.stopHit
          : ResultOutcome.inconclusive,
    Direction.lowerIsBetter =>
      v <= e.successValue
          ? ResultOutcome.success
          : v >= e.stopValue
          ? ResultOutcome.stopHit
          : ResultOutcome.inconclusive,
  };
}

/// Kırpılmış gerekçe (1..[decisionRationaleMaxLength], denetim karakteri
/// yok); geçmezse `ValidationError(IdeaField.rationale)`.
String validDecisionRationale(String rationale) =>
    trimmedWithin(rationale, decisionRationaleMaxLength) ??
    (throw const ValidationError(IdeaField.rationale));

/// Karara bağlanan kanıtın kural için gereken alanları.
@immutable
final class DecisionEvidence {
  const DecisionEvidence({
    required this.ownerId,
    required this.ideaId,
    required this.kind,
    required this.polarity,
    required this.strength,
    required this.observedAt,
  });

  final String ownerId;
  final String ideaId;
  final EvidenceKind kind;
  final Polarity polarity;
  final Strength strength;
  final DateTime observedAt;
}

/// Kararın girdisi. Kural fikir bağlamını kendisi çözmez: depo sahibin
/// deney → hipotez → fikir zincirini ve kanıtı karar işleminin içinde okuyup
/// verir (tetikleyicinin okuduğu girdinin aynısı).
@immutable
final class DecisionContext {
  const DecisionContext({
    required this.ownerId,
    required this.experiment,
    required this.ideaId,
    required this.ideaStatus,
    this.evidence,
  });

  /// Karar verenin ve deneyin sahibi.
  final String ownerId;
  final Experiment experiment;

  /// Deneyin hipotezinin fikri.
  final String ideaId;

  /// O fikrin karar anındaki güncel durumu.
  final IdeaStatus ideaStatus;

  /// `go` için bağlanan kanıt; yoksa null.
  final DecisionEvidence? evidence;
}

/// Saklanmış karar (`experiment_decisions` satırı).
@immutable
final class ExperimentDecision {
  const ExperimentDecision({
    required this.id,
    required this.experimentId,
    required this.decision,
    required this.rationale,
    required this.decidedAt,
    this.evidenceId,
    this.pivotHypothesisId,
  });

  final String id;
  final String experimentId;
  final Decision decision;
  final String rationale;
  final DateTime decidedAt;

  /// Yalnız `go` için dolu.
  final String? evidenceId;

  /// Yalnız `pivot` için dolu: aynı işlemde açılan yeni hipotez.
  final String? pivotHypothesisId;

  @override
  String toString() => 'ExperimentDecision($id, ${decision.json})';
}

bool _notBefore(DateTime a, DateTime b) =>
    a.millisecondsSinceEpoch >= b.millisecondsSinceEpoch;

bool _goEvidence(DecisionContext ctx, DateTime now) {
  final ev = ctx.evidence;
  return ev != null &&
      ev.ownerId == ctx.ownerId &&
      ev.ideaId == ctx.ideaId &&
      ev.kind == EvidenceKind.manual &&
      ev.polarity == Polarity.supports &&
      (ev.strength == Strength.medium || ev.strength == Strength.strong) &&
      _notBefore(now, ev.observedAt);
}

/// [now] anında verilebilecek kararlar. Tetikleyicilerle aynı kural:
///
/// - Karar anı deneyin oluşturulmasından önce olamaz (hiçbiri).
/// - `go` ve `pivot` sonuç ister ve karar anı sonuç kaydından önce olamaz.
/// - `go` ayrıca: kaynak `real` ve ref'li, sonuç `success`, fikir güncel
///   olarak `go`, kanıt aynı sahibin ve aynı fikrin, `manual`, `supports`,
///   en az `medium`, karar anında ya da önce gözlenmiş.
/// - `stop` sonuç varsa ya da deneyin süresi geçmişse.
/// - `riskProceed` her zaman (gerekçeyle).
Set<Decision> allowedDecisions(DecisionContext ctx, {required DateTime now}) {
  final e = ctx.experiment;
  if (!_notBefore(now, e.createdAt)) return const {};
  final out = <Decision>{};
  final recorded = e.resultRecordedAt;
  final resulted = e.hasResult && recorded != null && _notBefore(now, recorded);
  if (resulted &&
      e.resultSource == ResultSource.real &&
      e.resultRef != null &&
      resultOutcome(e) == ResultOutcome.success &&
      ctx.ideaStatus == IdeaStatus.go &&
      _goEvidence(ctx, now)) {
    out.add(Decision.go);
  }
  if (resulted) out.add(Decision.pivot);
  if (e.hasResult || experimentState(e, now) == ExperimentState.overdue) {
    out.add(Decision.stop);
  }
  out.add(Decision.riskProceed);
  return out;
}
