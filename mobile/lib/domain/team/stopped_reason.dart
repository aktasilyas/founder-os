import 'package:collection/collection.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Durdurulmuş projenin reddedildiği kapı; bulunamazsa [generic].
enum StoppedGate { scope, plan, merge, generic }

/// Durdurulmuş projenin sonuç kartı için seçim: kapı ve kurucunun ret notu.
class StoppedReason {
  const StoppedReason(this.gate, {this.note});

  final StoppedGate gate;

  /// Son reddedilmiş işin `decisionNote`'u, kırpılmış; boşsa null.
  final String? note;

  @override
  bool operator ==(Object other) =>
      other is StoppedReason && other.gate == gate && other.note == note;

  @override
  int get hashCode => Object.hash(gate, note);

  @override
  String toString() => 'StoppedReason($gate, note: $note)';
}

/// Son `rejected` işten kapı ve not (BİTİŞ-1). Kapsam işi kapsam kapısı,
/// plan işi plan kapısı, inceleme ve birleştirme işi birleştirme kapısıdır;
/// öteki aşama ya da reddedilmiş iş yoksa genel.
StoppedReason stoppedReason(TeamProject project) {
  final rejected = project.jobs.lastWhereOrNull(
    (j) => j.status == TeamJobStatus.rejected,
  );
  if (rejected == null) return const StoppedReason(StoppedGate.generic);
  final gate = switch (rejected.stage) {
    TeamStage.scope => StoppedGate.scope,
    TeamStage.plan => StoppedGate.plan,
    TeamStage.review || TeamStage.merge => StoppedGate.merge,
    _ => StoppedGate.generic,
  };
  final note = rejected.decisionNote?.trim();
  return StoppedReason(gate, note: note == null || note.isEmpty ? null : note);
}
