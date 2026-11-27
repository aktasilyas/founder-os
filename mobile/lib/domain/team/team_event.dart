import 'package:founder_os/domain/team/team_job.dart';

enum TeamEventType { status, message, tool, gate, result, error, unknown }

/// Akıştaki bir olay. `agent` serbest metindir: bilinmeyen ad olduğu gibi kalır.
class TeamEvent {
  const TeamEvent({
    required this.jobId,
    required this.globalId,
    required this.seq,
    required this.ts,
    required this.agent,
    required this.type,
    required this.text,
    required this.stage,
    this.featureSeq,
  });

  final String jobId;
  final int globalId;
  final int seq;
  final DateTime ts;
  final String agent;
  final TeamEventType type;
  final String text;
  final TeamStage stage;

  /// Olayın bağlı olduğu yol haritası maddesi; yoksa null.
  final int? featureSeq;
}
