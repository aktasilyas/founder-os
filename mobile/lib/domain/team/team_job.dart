/// Köprünün aşama adları. `verify` ve `merge` köprünün kendi işidir.
enum TeamStage { research, scope, develop, verify, review, merge, unknown }

/// İş durumu (köprüde camelCase: `waitingGate`).
enum TeamJobStatus {
  queued,
  running,
  waitingGate,
  approved,
  rejected,
  failed,
  cancelled,
  done,
  unknown,
}

class TeamJob {
  const TeamJob({
    required this.id,
    required this.projectId,
    required this.stage,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.result,
    this.error,
    this.decisionNote,
  });

  final String id;
  final String projectId;
  final TeamStage stage;
  final TeamJobStatus status;
  final String? result;
  final String? error;
  final String? decisionNote;
  final DateTime createdAt;
  final DateTime updatedAt;
}
