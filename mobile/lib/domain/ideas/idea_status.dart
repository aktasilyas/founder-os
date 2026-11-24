enum IdeaAction { startResearch, decideGo, decideNoGo, decidePark, reopen }

enum IdeaStatus {
  pool('pool'),
  researching('researching'),
  go('go'),
  noGo('no_go'),
  parked('parked');

  const IdeaStatus(this.dbValue);

  final String dbValue;

  static IdeaStatus fromDb(String value) => values.firstWhere(
    (s) => s.dbValue == value,
    orElse: () => throw ArgumentError.value(value, 'value', 'Bilinmeyen durum'),
  );

  /// Karar verilmiş mi (go, no_go, parked).
  bool get isDecided =>
      this == IdeaStatus.go ||
      this == IdeaStatus.noGo ||
      this == IdeaStatus.parked;
}

enum Verdict {
  go('go', IdeaAction.decideGo),
  noGo('no_go', IdeaAction.decideNoGo),
  parked('parked', IdeaAction.decidePark);

  const Verdict(this.dbValue, this.action);

  final String dbValue;
  final IdeaAction action;
}

enum Importance {
  low(1),
  medium(2),
  high(3);

  const Importance(this.value);

  final int value;

  static Importance fromValue(int value) => values.firstWhere(
    (i) => i.value == value,
    orElse: () => throw ArgumentError.value(value, 'value', 'Bilinmeyen önem'),
  );
}
