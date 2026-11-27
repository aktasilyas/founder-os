/// Bir işin çalıştırma kullanımı (`job.usage`).
class TeamRunUsage {
  const TeamRunUsage({
    this.model,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.cacheReadTokens = 0,
    this.cacheWriteTokens = 0,
    this.costUsd = 0,
    this.durationMs = 0,
    this.turns = 0,
  });

  final String? model;
  final int inputTokens;
  final int outputTokens;
  final int cacheReadTokens;
  final int cacheWriteTokens;
  final double costUsd;
  final int durationMs;
  final int turns;
}

/// Köprünün `UsageTotals` alanları (model yok).
class TeamUsageTotals {
  const TeamUsageTotals({
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.cacheReadTokens = 0,
    this.cacheWriteTokens = 0,
    this.costUsd = 0,
    this.durationMs = 0,
    this.turns = 0,
  });

  final int inputTokens;
  final int outputTokens;
  final int cacheReadTokens;
  final int cacheWriteTokens;
  final double costUsd;
  final int durationMs;
  final int turns;
}

/// Ayrıntıdaki kullanım raporu: toplam ve ajan başına.
class TeamUsageReport {
  const TeamUsageReport({
    this.total = const TeamUsageTotals(),
    this.byAgent = const {},
  });

  final TeamUsageTotals total;
  final Map<String, TeamUsageTotals> byAgent;
}

/// Kalite eşiği sonucu; `issues` köprünün metni olduğu gibidir.
class TeamQuality {
  const TeamQuality({
    required this.passed,
    this.issues = const [],
    this.fixable = false,
  });

  final bool passed;
  final List<String> issues;
  final bool fixable;
}
