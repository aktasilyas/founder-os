import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';
import 'package:founder_os/domain/team/usage_summary.dart';

final _t = DateTime.utc(2026, 11, 28, 10);

TeamJob _job(
  String id,
  TeamStage stage, {
  int tokens = 0,
  int ms = 0,
  int? seq,
  String? model,
  TeamJobReason reason = TeamJobReason.initial,
  TeamJobStatus status = TeamJobStatus.done,
  bool usage = true,
}) => TeamJob(
  id: id,
  projectId: 'p',
  stage: stage,
  status: status,
  createdAt: _t,
  updatedAt: _t,
  featureSeq: seq,
  reason: reason,
  usage: usage
      ? TeamRunUsage(model: model, inputTokens: tokens, durationMs: ms)
      : null,
);

TeamFeature _f(int seq, String title, TeamFeatureState state) => TeamFeature(
  seq: seq,
  kind: TeamFeatureKind.feature,
  title: title,
  state: state,
);

TeamProject _p({
  List<TeamJob> jobs = const [],
  List<TeamFeature> features = const [],
  TeamRoadmap? roadmap,
  TeamUsageReport? usage = const TeamUsageReport(),
}) => TeamProject(
  id: 'p',
  name: 'P',
  idea: '',
  createdAt: _t,
  phase: TeamPhase.working,
  stage: TeamStage.develop,
  jobs: jobs,
  features: features,
  roadmap: roadmap,
  usage: usage,
);

void main() {
  group('compactTokens', () {
    for (final (n, text, unit) in [
      (0, '0', TokenUnit.none),
      (999, '999', TokenUnit.none),
      (1000, '1', TokenUnit.thousand),
      (80400, '80', TokenUnit.thousand),
      (980000, '980', TokenUnit.thousand),
      (999499, '999', TokenUnit.thousand),
      (999500, '1', TokenUnit.million),
      (1049999, '1', TokenUnit.million),
      (1050000, '1,1', TokenUnit.million),
      (1800000, '1,8', TokenUnit.million),
      (12345678, '12,3', TokenUnit.million),
    ]) {
      test('$n -> $text $unit', () {
        final c = compactTokens(n);
        expect(c.text, text);
        expect(c.unit, unit);
      });
    }
  });

  test('usage yoksa özet null', () {
    expect(usageSummary(_p(usage: null)), isNull);
  });

  test('toplamlar raporun toplamından; koşu usage taşıyan iş sayısı', () {
    final s = usageSummary(
      _p(
        jobs: [
          _job('a', TeamStage.research, tokens: 10),
          _job('b', TeamStage.scope, usage: false),
          _job('c', TeamStage.plan, tokens: 5),
        ],
        roadmap: const TeamRoadmap(total: 5, merged: 2),
        usage: const TeamUsageReport(
          total: TeamUsageTotals(
            inputTokens: 1000,
            outputTokens: 200,
            cacheReadTokens: 30,
            cacheWriteTokens: 4,
            costUsd: 4.1,
            durationMs: 120000,
          ),
        ),
      ),
    )!;
    expect(s.runs, 2);
    expect(s.totalTokens, 1234);
    expect(s.duration, const Duration(minutes: 2));
    expect(s.costUsd, 4.1);
    expect(s.merged, 2);
    expect(s.featureTotal, 5);
  });

  test('yol haritası yoksa iş kutusu yok', () {
    final s = usageSummary(_p())!;
    expect(s.featureTotal, isNull);
    expect(s.runs, 0);
  });

  test('ajanlar tokene göre büyükten küçüğe; oran en büyüğe göre; model '
      'son işten', () {
    final s = usageSummary(
      _p(
        jobs: [
          _job('a', TeamStage.develop, model: 'claude-opus-5-5'),
          _job('b', TeamStage.develop, model: 'claude-sonnet-5-5'),
          _job('c', TeamStage.plan, model: 'claude-opus-5-5'),
        ],
        usage: const TeamUsageReport(
          byAgent: {
            'mimar': TeamUsageTotals(inputTokens: 300),
            'gelistirici': TeamUsageTotals(inputTokens: 900, outputTokens: 100),
            'yabanci': TeamUsageTotals(inputTokens: 50),
            'sef': TeamUsageTotals(),
          },
        ),
      ),
    )!;
    expect(s.agents.map((a) => a.agent), [
      'gelistirici',
      'mimar',
      'yabanci',
      'sef',
    ]);
    expect(s.agents.first.tokens, 1000);
    expect(s.agents.first.share, 1);
    expect(s.agents[1].share, closeTo(0.3, 1e-9));
    expect(s.agents.first.model, 'Sonnet');
    expect(s.agents[1].model, 'Opus');
    expect(s.agents[2].model, isNull);
  });

  test('modelFamily', () {
    expect(modelFamily('claude-sonnet-5-5'), 'Sonnet');
    expect(modelFamily('claude-opus-5-5'), 'Opus');
    expect(modelFamily('claude-haiku-5-5'), 'Haiku');
    expect(modelFamily('claude-fable-5-2'), 'Fable');
    expect(modelFamily('gpt-x'), 'gpt-x');
    expect(modelFamily('  '), isNull);
    expect(modelFamily(null), isNull);
  });

  test('işe göre: yol haritası sırası, düzeltme turu, sürüyor, Kuruluş', () {
    final s = usageSummary(
      _p(
        features: [
          _f(1, 'Fatura ekleme', TeamFeatureState.merged),
          _f(2, 'Ödendi', TeamFeatureState.active),
          _f(3, 'Vade', TeamFeatureState.pending),
        ],
        jobs: [
          _job('r', TeamStage.research, tokens: 100, ms: 60000),
          _job('s', TeamStage.scope, tokens: 50),
          _job('p', TeamStage.plan, tokens: 20),
          _job('p2', TeamStage.plan, tokens: 5),
          _job('d2', TeamStage.develop, tokens: 7, seq: 2),
          _job('d1', TeamStage.develop, tokens: 40, ms: 600000, seq: 1),
          _job(
            'f1',
            TeamStage.develop,
            tokens: 10,
            ms: 60000,
            seq: 1,
            reason: TeamJobReason.verifyFix,
          ),
          _job(
            'f2',
            TeamStage.develop,
            tokens: 1,
            seq: 1,
            reason: TeamJobReason.userFix,
          ),
          _job(
            'x',
            TeamStage.develop,
            seq: 1,
            reason: TeamJobReason.reviewFix,
            usage: false,
          ),
        ],
      ),
    )!;
    expect(s.features.map((f) => f.seq), [1, 2, null]);
    final one = s.features[0];
    expect(one.title, 'Fatura ekleme');
    expect(one.tokens, 51);
    expect(one.duration, const Duration(minutes: 11));
    expect(one.fixRounds, 2);
    expect(one.running, isFalse);
    final two = s.features[1];
    expect(two.tokens, 7);
    expect(two.running, isTrue);
    final setup = s.features[2];
    expect(setup.seq, isNull);
    expect(setup.tokens, 175);
    expect(setup.stages, [TeamStage.research, TeamStage.scope, TeamStage.plan]);
  });

  test('işe göre: süren maddenin son işi düştüyse takıldı', () {
    UsageSummary of(TeamJobStatus last) => usageSummary(
      _p(
        features: [_f(1, 'Fatura ekleme', TeamFeatureState.active)],
        jobs: [
          _job('d1', TeamStage.develop, tokens: 10, seq: 1),
          _job('v1', TeamStage.verify, seq: 1, status: last, usage: false),
        ],
      ),
    )!;
    for (final status in [
      TeamJobStatus.failed,
      TeamJobStatus.cancelled,
      TeamJobStatus.rejected,
    ]) {
      final row = of(status).features.single;
      expect(row.running, isTrue, reason: status.name);
      expect(row.stuck, isTrue, reason: status.name);
    }
    for (final status in [TeamJobStatus.running, TeamJobStatus.waitingGate]) {
      expect(of(status).features.single.stuck, isFalse, reason: status.name);
    }
  });
}
