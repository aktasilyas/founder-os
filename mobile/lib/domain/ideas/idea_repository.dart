import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/violation.dart';

const _eq = ListEquality<Violation>();

/// Kapılı bir işlemin sonucu: uygulandı (aşılan ihlallerle) ya da engellendi.
@immutable
sealed class GateOutcome {
  const GateOutcome();
}

final class Applied extends GateOutcome {
  const Applied(this.idea, this.overridden);

  final Idea idea;
  final List<Violation> overridden;

  @override
  String toString() => 'Applied($idea, $overridden)';
}

/// Engellendi; hiçbir şey yazılmadı.
final class Blocked extends GateOutcome {
  const Blocked(this.violations);

  final List<Violation> violations;

  @override
  bool operator ==(Object other) =>
      other is Blocked && _eq.equals(other.violations, violations);

  @override
  int get hashCode => _eq.hash(violations);

  @override
  String toString() => 'Blocked($violations)';
}

/// Fikir deposu (web: `src/services/ideas.ts`). Durum değiştiren her metot
/// durumu ve olayları tek transaction'da yazar.
///
/// Hatalar: `NotFoundError`, `InvalidTransitionError`, `StaleStateError`,
/// `ValidationError` (`idea_errors.dart`).
abstract interface class IdeaRepository {
  Future<Idea> capture({
    required String title,
    String pitch = '',
    required Importance importance,
  });

  Future<IdeaLists> lists();

  Stream<IdeaLists> watchLists();

  Stream<Idea?> watchIdea(String id);

  /// Olay kimliğine göre artan.
  Stream<List<IdeaEvent>> watchHistory(String ideaId);

  /// Kabul edilmiş (yerini başkasına bırakmamış) karar.
  Stream<IdeaDecision?> watchDecision(String ideaId);

  Future<Idea> setImportance(String ideaId, Importance importance);

  /// `expectedStatus`: arayüzün gördüğü durum; farklıysa geçiş geçerli olsa da reddedilir.
  Future<GateOutcome> startResearch(
    String ideaId, {
    String? overrideReason,
    IdeaStatus? expectedStatus,
  });

  Future<GateOutcome> decide(
    String ideaId, {
    required Verdict verdict,
    required String rationale,
    String? rejectedAlternative,
    DateTime? revisitAt,
    String? overrideReason,
    IdeaStatus? expectedStatus,
  });

  Future<Idea> reopen(
    String ideaId, {
    required String reason,
    IdeaStatus? expectedStatus,
  });
}
