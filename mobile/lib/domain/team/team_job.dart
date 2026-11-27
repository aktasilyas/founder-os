import 'package:founder_os/domain/team/usage.dart';

/// Köprünün aşama adları. `verify` ve `merge` köprünün kendi işidir.
enum TeamStage {
  research,
  scope,
  plan,
  spec,
  develop,
  verify,
  review,
  merge,
  unknown,
}

/// Karar kapısı (köprüde `kapsam`, `plan`, `birlestirme`).
enum TeamGate { kapsam, plan, birlestirme, unknown }

/// İşin neden açıldığı (köprüde camelCase: `verifyFix`).
enum TeamJobReason { initial, verifyFix, reviewFix, userFix, revise, unknown }

/// İş durumu (köprüde camelCase: `waitingGate`).
enum TeamJobStatus {
  queued,
  running,
  waitingGate,
  approved,
  rejected,
  revised,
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
    this.featureSeq,
    this.reason = TeamJobReason.initial,
    this.note,
    this.branch,
    this.usage,
    this.quality,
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

  /// İşin bağlı olduğu yol haritası maddesi; K4 işlerinde null.
  final int? featureSeq;
  final TeamJobReason reason;
  final String? note;
  final String? branch;

  /// Çalışma kullanımı (model dahil); yoksa null.
  final TeamRunUsage? usage;
  final TeamQuality? quality;

  /// Çalıştıran modelin adı; kullanım yoksa null.
  String? get model => usage?.model;
}
