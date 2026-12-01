import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

/// Fikir yok ya da başka kullanıcıya ait.
final class NotFoundError implements Exception {
  const NotFoundError(this.ideaId);

  final String ideaId;

  @override
  String toString() => 'NotFoundError: idea not found: $ideaId';
}

/// Geçiş geçersiz ya da arayüzün gördüğü durum (`expectedStatus`) artık geçerli değil.
final class InvalidTransitionError implements Exception {
  const InvalidTransitionError(this.ideaId, this.status, this.action);

  final String ideaId;
  final IdeaStatus status;
  final IdeaAction action;

  @override
  String toString() =>
      'InvalidTransitionError: invalid transition: '
      '${status.dbValue} + ${action.name} ($ideaId)';
}

/// Okunan durum yazma anında değişmiş (UPDATE 0 satır etkiledi).
final class StaleStateError implements Exception {
  const StaleStateError(this.ideaId);

  final String ideaId;

  @override
  String toString() => 'StaleStateError: idea changed elsewhere: $ideaId';
}

enum IdeaField {
  title,
  rationale,
  rejectedAlternative,
  reason,
  claim,
  sourceRef,
  // BETA-B1: hipotez ve deney alanları.
  statement,
  method,
  metric,
  unit,
  successValue,
  stopValue,
  deadline,
  resultValue,
  resultRef,
  resultRecordedAt,
}

/// Alan doğrulama hatası.
final class ValidationError implements Exception {
  const ValidationError(this.field);

  final IdeaField field;

  @override
  String toString() => 'ValidationError: invalid field: ${field.name}';
}

/// Dosya artık `pending` değil (süresi dolmuş, kabul ya da reddedilmiş).
final class BriefStateError implements Exception {
  const BriefStateError(this.suggestionId, this.status);

  final String suggestionId;
  final BriefStatus status;

  @override
  String toString() =>
      'BriefStateError: brief $suggestionId is ${status.dbValue}, not pending';
}

/// Aynı kanıt (aynı tekrar anahtarı) bu fikirde zaten var; ilk kayıt kalır.
final class DuplicateEvidenceError implements Exception {
  const DuplicateEvidenceError(this.existingId, this.kind, this.strength);

  /// Var olan kaydın kimliği.
  final String existingId;

  /// Var olan kaydın türü.
  final EvidenceKind kind;

  /// Var olan kaydın gücü.
  final Strength strength;

  @override
  String toString() =>
      'DuplicateEvidenceError: evidence exists: $existingId '
      '(${kind.json}, ${strength.json})';
}

/// Hipotez, deney ya da sonuç yalnız `go` durumundaki (doğrulama adayı)
/// fikre yazılır; fikir `go` değil (BETA-B1).
final class HypothesisStateError implements Exception {
  const HypothesisStateError(this.ideaId, this.status);

  final String ideaId;
  final IdeaStatus status;

  @override
  String toString() =>
      'HypothesisStateError: idea $ideaId is ${status.dbValue}, not go';
}

/// Deneyin durumu istenen yazıma izin vermiyor (BETA-B1, BETA-B2).
enum ExperimentConflict {
  /// Sonuç zaten yazılmış; sonuç bir kez yazılır.
  resultRecorded,

  /// Karar zaten verilmiş; deney başına tek karar.
  decided,
}

/// Deneyin sonucu zaten yazılmış (BETA-B1) ya da kararı zaten verilmiş
/// (BETA-B2).
final class ExperimentStateError implements Exception {
  const ExperimentStateError(
    this.experimentId, [
    this.conflict = ExperimentConflict.resultRecorded,
  ]);

  final String experimentId;
  final ExperimentConflict conflict;

  @override
  String toString() => switch (conflict) {
    ExperimentConflict.resultRecorded =>
      'ExperimentStateError: experiment $experimentId already has a result',
    ExperimentConflict.decided =>
      'ExperimentStateError: experiment $experimentId already has a decision',
  };
}

/// Karar bu deney için izinli değil (BETA-B2): örneğin `go` için gerçek,
/// eşiği karşılayan sonuç ya da uygun kanıt yok; `stop` için sonuç yok ve
/// süre geçmemiş.
final class DecisionGateError implements Exception {
  const DecisionGateError(this.experimentId, this.decision);

  final String experimentId;
  final Decision decision;

  @override
  String toString() =>
      'DecisionGateError: ${decision.json} not allowed for experiment '
      '$experimentId';
}
