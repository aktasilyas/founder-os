import 'package:meta/meta.dart';

/// Kapı kural ihlali (K1..K5, KANIT).
@immutable
sealed class Violation {
  const Violation();

  String get rule;
}

final class K1Violation extends Violation {
  const K1Violation(this.researchingIdeaId);

  final String researchingIdeaId;

  @override
  String get rule => 'K1';

  @override
  bool operator ==(Object other) =>
      other is K1Violation && other.researchingIdeaId == researchingIdeaId;

  @override
  int get hashCode => Object.hash(rule, researchingIdeaId);

  @override
  String toString() => 'K1Violation($researchingIdeaId)';
}

final class K2Violation extends Violation {
  const K2Violation(this.activeCount);

  final int activeCount;

  @override
  String get rule => 'K2';

  @override
  bool operator ==(Object other) =>
      other is K2Violation && other.activeCount == activeCount;

  @override
  int get hashCode => Object.hash(rule, activeCount);

  @override
  String toString() => 'K2Violation($activeCount)';
}

final class K3Violation extends Violation {
  const K3Violation();

  @override
  String get rule => 'K3';

  @override
  bool operator ==(Object other) => other is K3Violation;

  @override
  int get hashCode => rule.hashCode;

  @override
  String toString() => 'K3Violation()';
}

final class K4Violation extends Violation {
  const K4Violation(this.hoursLeft);

  final int hoursLeft;

  @override
  String get rule => 'K4';

  @override
  bool operator ==(Object other) =>
      other is K4Violation && other.hoursLeft == hoursLeft;

  @override
  int get hashCode => Object.hash(rule, hoursLeft);

  @override
  String toString() => 'K4Violation($hoursLeft)';
}

final class K5Violation extends Violation {
  const K5Violation(this.projectId, this.daysSinceEvidence);

  final String projectId;
  final int? daysSinceEvidence;

  @override
  String get rule => 'K5';

  @override
  bool operator ==(Object other) =>
      other is K5Violation &&
      other.projectId == projectId &&
      other.daysSinceEvidence == daysSinceEvidence;

  @override
  int get hashCode => Object.hash(rule, projectId, daysSinceEvidence);

  @override
  String toString() => 'K5Violation($projectId, $daysSinceEvidence)';
}

/// KANIT (ALPHA-A4): go için en az bir destekleyen kanıt gerekir.
final class EvidenceViolation extends Violation {
  const EvidenceViolation();

  @override
  String get rule => 'KANIT';

  @override
  bool operator ==(Object other) => other is EvidenceViolation;

  @override
  int get hashCode => rule.hashCode;

  @override
  String toString() => 'EvidenceViolation()';
}
