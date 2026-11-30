import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Test projeleri; `lastEventAt` verilmezse null kalır.
TeamProjectSummary summary(
  String id, {
  String? name,
  TeamPhase phase = TeamPhase.working,
  TeamStage stage = TeamStage.develop,
  DateTime? createdAt,
  DateTime? lastEventAt,
  String? idea,
  String? gate,
  TeamLastActivity? lastActivity,
  String? sourceIdeaId,
  DateTime? archivedAt,
}) => TeamProjectSummary(
  id: id,
  name: name ?? id,
  idea: idea ?? 'Fikir: $id',
  createdAt: createdAt ?? DateTime.utc(2026, 11, 25, 14),
  phase: phase,
  stage: stage,
  lastEventAt: lastEventAt,
  gate: gate,
  lastActivity: lastActivity,
  sourceIdeaId: sourceIdeaId,
  archivedAt: archivedAt,
);
