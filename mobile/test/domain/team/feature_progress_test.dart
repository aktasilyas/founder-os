import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

TeamFeature feature(
  int seq,
  TeamFeatureState state, {
  TeamFeatureKind kind = TeamFeatureKind.feature,
}) => TeamFeature(seq: seq, kind: kind, title: 'F$seq', state: state);

TeamJob job(
  String id,
  TeamStage stage,
  TeamJobStatus status, {
  int? seq,
  DateTime? at,
}) => TeamJob(
  id: id,
  projectId: 'p',
  stage: stage,
  status: status,
  createdAt: DateTime.utc(2026, 11, 27, 9),
  updatedAt: at ?? DateTime.utc(2026, 11, 27, 9),
  featureSeq: seq,
);

TeamProject project(List<TeamFeature> features, List<TeamJob> jobs) =>
    TeamProject(
      id: 'p',
      name: 'P',
      idea: 'i',
      createdAt: DateTime.utc(2026, 11, 27),
      phase: TeamPhase.working,
      stage: TeamStage.develop,
      features: features,
      jobs: jobs,
    );

void main() {
  test('birleşen madde: birleştirme işinin saati', () {
    final at = DateTime.utc(2026, 11, 27, 12, 30);
    final p = project(
      [feature(1, TeamFeatureState.merged)],
      [
        job('a', TeamStage.develop, TeamJobStatus.done, seq: 1),
        job('b', TeamStage.merge, TeamJobStatus.done, seq: 1, at: at),
      ],
    );
    final r = featureProgress(p).single;
    expect(r.status, FeatureStatus.merged);
    expect(r.mergedAt, at);
  });

  test('birleşen madde: birleştirme işi yoksa saat null', () {
    final r = featureProgress(
      project([feature(1, TeamFeatureState.merged)], const []),
    ).single;
    expect(r.status, FeatureStatus.merged);
    expect(r.mergedAt, isNull);
  });

  test('süren madde son işin aşamasını taşır', () {
    final p = project(
      [feature(2, TeamFeatureState.active)],
      [
        job('a', TeamStage.spec, TeamJobStatus.approved, seq: 2),
        job('b', TeamStage.develop, TeamJobStatus.running, seq: 2),
        job('c', TeamStage.develop, TeamJobStatus.done, seq: 3),
      ],
    );
    final r = featureProgress(p).single;
    expect(r.status, FeatureStatus.working);
    expect(r.stage, TeamStage.develop);
  });

  test('süren madde kapıda: karar bekliyor', () {
    final p = project(
      [feature(2, TeamFeatureState.active)],
      [job('a', TeamStage.review, TeamJobStatus.waitingGate, seq: 2)],
    );
    expect(featureProgress(p).single.status, FeatureStatus.waitingDecision);
  });

  test('süren madde düşen ya da iptal edilen işte: takıldı', () {
    for (final s in [
      TeamJobStatus.failed,
      TeamJobStatus.cancelled,
      TeamJobStatus.rejected,
    ]) {
      final p = project(
        [feature(2, TeamFeatureState.active)],
        [job('a', TeamStage.verify, s, seq: 2)],
      );
      expect(featureProgress(p).single.status, FeatureStatus.stuck);
    }
  });

  test('süren madde işsiz: çalışıyor, aşama yok', () {
    final r = featureProgress(
      project([feature(2, TeamFeatureState.active)], const []),
    ).single;
    expect(r.status, FeatureStatus.working);
    expect(r.stage, isNull);
  });

  test('bekleyen ve bilinmeyen durum', () {
    final rows = featureProgress(
      project([
        feature(1, TeamFeatureState.pending),
        feature(2, TeamFeatureState.unknown),
      ], const []),
    );
    expect(rows[0].status, FeatureStatus.pending);
    expect(rows[1].status, FeatureStatus.unknown);
  });

  test('çıkarılan maddeler listede yok; sıra korunur', () {
    final rows = featureProgress(
      project([
        feature(1, TeamFeatureState.merged),
        feature(2, TeamFeatureState.dropped),
        feature(3, TeamFeatureState.pending),
      ], const []),
    );
    expect(rows.map((r) => r.feature.seq), [1, 3]);
  });

  test('sayılar: birleşti, sürüyor (kapı ve takılma dahil), sırada', () {
    final p = project(
      [
        feature(1, TeamFeatureState.merged),
        feature(2, TeamFeatureState.active),
        feature(3, TeamFeatureState.pending),
        feature(4, TeamFeatureState.pending),
        feature(5, TeamFeatureState.unknown),
        feature(6, TeamFeatureState.dropped),
      ],
      [job('a', TeamStage.review, TeamJobStatus.waitingGate, seq: 2)],
    );
    final c = featureCounts(featureProgress(p));
    expect((c.total, c.merged, c.active, c.pending), (5, 1, 1, 2));
  });

  group('roadmapWindow (D12 kartı, en çok 3 satır)', () {
    List<int> window(List<TeamFeatureState> states, [List<TeamJob>? jobs]) {
      final p = project([
        for (var i = 0; i < states.length; i++) feature(i + 1, states[i]),
      ], jobs ?? const []);
      return [for (final r in roadmapWindow(featureProgress(p))) r.feature.seq];
    }

    const m = TeamFeatureState.merged;
    const a = TeamFeatureState.active;
    const w = TeamFeatureState.pending;

    test('süren iş ortada', () {
      expect(window([m, a, w, w, w]), [1, 2, 3]);
      expect(window([m, m, a, w, w]), [2, 3, 4]);
    });

    test('ilk iş sürüyorsa ilk üç', () {
      expect(window([a, w, w, w, w]), [1, 2, 3]);
    });

    test('son iş sürüyorsa son üç', () {
      expect(window([m, m, m, m, a]), [3, 4, 5]);
    });

    test('süren iş yoksa son birleşen ortada', () {
      expect(window([m, m, w, w, w]), [1, 2, 3]);
      expect(window([m, m, m, w, w]), [2, 3, 4]);
      expect(window([m, m, m, m, m]), [3, 4, 5]);
    });

    test('ne süren ne birleşen varsa baştan', () {
      expect(window([w, w, w, w]), [1, 2, 3]);
    });

    test('üçten az madde: hepsi', () {
      expect(window([m, a]), [1, 2]);
      expect(window([a]), [1]);
      expect(window(const []), isEmpty);
    });

    test('kapıda bekleyen süren iş de çapadır', () {
      expect(
        window(
          [m, m, m, a, w],
          [job('x', TeamStage.review, TeamJobStatus.waitingGate, seq: 4)],
        ),
        [3, 4, 5],
      );
    });

    test('çıkarılan madde pencereye girmez', () {
      final p = project([
        feature(1, TeamFeatureState.merged),
        feature(2, TeamFeatureState.dropped),
        feature(3, TeamFeatureState.active),
        feature(4, TeamFeatureState.pending),
        feature(5, TeamFeatureState.pending),
      ], const []);
      expect(
        [for (final r in roadmapWindow(featureProgress(p))) r.feature.seq],
        [1, 3, 4],
      );
    });
  });

  test('featureTitles: sıra → ad (çıkarılanlar dahil)', () {
    final p = project(const [
      TeamFeature(
        seq: 1,
        kind: TeamFeatureKind.feature,
        title: 'Fatura ekleme',
        state: TeamFeatureState.merged,
      ),
      TeamFeature(
        seq: 2,
        kind: TeamFeatureKind.feature,
        title: 'Ödendi işaretleme',
        state: TeamFeatureState.dropped,
      ),
    ], const []);
    expect(featureTitles(p), {1: 'Fatura ekleme', 2: 'Ödendi işaretleme'});
    expect(featureTitles(project(const [], const [])), isEmpty);
  });
}
