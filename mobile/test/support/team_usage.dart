import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';

import 'team_details.dart';

const _sonnet = 'claude-sonnet-5-5';
const _opus = 'claude-opus-5-5';

TeamJob _run(
  String id,
  TeamStage stage, {
  required int tokens,
  int minutes = 0,
  String model = _sonnet,
  int? seq,
  TeamJobReason reason = TeamJobReason.initial,
  TeamJobStatus status = TeamJobStatus.done,
}) => TeamJob(
  id: id,
  projectId: 'fatura-takibi',
  stage: stage,
  status: status,
  createdAt: detailBase,
  updatedAt: detailBase,
  featureSeq: seq,
  reason: reason,
  usage: TeamRunUsage(
    model: model,
    inputTokens: tokens,
    durationMs: minutes * 60000,
  ),
);

/// D17 örneği: Fatura Takibi, 1. iş birleşti (1 düzeltme turu), 2. iş
/// sürüyor; toplam 1,8 Mn token, 38 dk, yaklaşık 4,10 $.
TeamProject faturaUsageProject({
  double cost = 4.1,
  TeamPhase phase = TeamPhase.working,
}) => TeamProject(
  id: 'fatura-takibi',
  name: 'Fatura Takibi',
  idea: 'Serbest çalışanlar için fatura ve tahsilat takibi.',
  createdAt: detailBase,
  phase: phase,
  stage: TeamStage.develop,
  roadmap: const TeamRoadmap(total: 5, merged: 1),
  features: [
    for (final (i, title) in buildingTitles.indexed)
      TeamFeature(
        seq: i + 1,
        kind: TeamFeatureKind.feature,
        title: title,
        state: switch (i) {
          0 => TeamFeatureState.merged,
          1 => TeamFeatureState.active,
          _ => TeamFeatureState.pending,
        },
      ),
  ],
  jobs: [
    _run('r', TeamStage.research, tokens: 185000, minutes: 4),
    _run('s', TeamStage.scope, tokens: 80000, minutes: 2),
    _run('p', TeamStage.plan, tokens: 5000, minutes: 2, model: _opus),
    _run('sp1', TeamStage.spec, tokens: 150000, model: _opus, seq: 1),
    _run('d1', TeamStage.develop, tokens: 600000, minutes: 15, seq: 1),
    _run('v1', TeamStage.verify, tokens: 0, minutes: 1, seq: 1),
    _run(
      'rv1',
      TeamStage.review,
      tokens: 240000,
      minutes: 3,
      model: _opus,
      seq: 1,
    ),
    _run(
      'f1',
      TeamStage.develop,
      tokens: 100000,
      minutes: 2,
      seq: 1,
      reason: TeamJobReason.verifyFix,
    ),
    _run('sp2', TeamStage.spec, tokens: 150000, model: _opus, seq: 2),
    _run(
      'd2',
      TeamStage.develop,
      tokens: 280000,
      minutes: 9,
      seq: 2,
      // Takılı projede süren maddenin işi düşmüştür.
      status: phase == TeamPhase.failed
          ? TeamJobStatus.failed
          : TeamJobStatus.running,
    ),
  ],
  usage: TeamUsageReport(
    total: TeamUsageTotals(
      inputTokens: 1700000,
      outputTokens: 100000,
      costUsd: cost,
      durationMs: 38 * 60000,
    ),
    byAgent: const {
      'sef': TeamUsageTotals(inputTokens: 80000),
      'gelistirici': TeamUsageTotals(inputTokens: 980000),
      'arastirmaci': TeamUsageTotals(inputTokens: 190000),
      'mimar': TeamUsageTotals(inputTokens: 310000),
      'inceleyici': TeamUsageTotals(inputTokens: 240000),
    },
  ),
);
