import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'package:founder_os/domain/ideas/violation.dart';

const _eq = ListEquality<Violation>();

/// Kapı sonucu: geçti (istisnayla aşılan ihlallerle) ya da engellendi.
@immutable
sealed class Gate {
  const Gate();
}

final class GatePassed extends Gate {
  const GatePassed(this.overridden);

  final List<Violation> overridden;

  @override
  bool operator ==(Object other) =>
      other is GatePassed && _eq.equals(other.overridden, overridden);

  @override
  int get hashCode => Object.hash('passed', _eq.hash(overridden));

  @override
  String toString() => 'GatePassed($overridden)';
}

final class GateBlocked extends Gate {
  const GateBlocked(this.violations);

  final List<Violation> violations;

  @override
  bool operator ==(Object other) =>
      other is GateBlocked && _eq.equals(other.violations, violations);

  @override
  int get hashCode => Object.hash('blocked', _eq.hash(violations));

  @override
  String toString() => 'GateBlocked($violations)';
}
