import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_fixture.dart';

TeamProjectSummary summary(TeamPhase phase, TeamStage stage) => decodeProject(
  projectSummaryJson(phase: phase.name, stage: stage.name, gate: null),
);

void main() {
  roadmapTests();
  const order = [
    (TeamStage.research, 0, 'research'),
    (TeamStage.scope, 1, 'scope'),
    (TeamStage.develop, 2, 'develop'),
    (TeamStage.verify, 3, 'verify'),
    (TeamStage.review, 4, 'review'),
    (TeamStage.merge, 5, 'merge'),
  ];

  group('stageProgress: evre × aşama', () {
    for (final phase in [
      TeamPhase.working,
      TeamPhase.awaitingDecision,
      TeamPhase.failed,
      TeamPhase.stopped,
    ]) {
      for (final (stage, index, key) in order) {
        test('${phase.name} / ${stage.name}', () {
          final p = stageProgress(summary(phase, stage));
          expect(p.done, index);
          expect(p.current, index);
          expect(p.phase, phase);
          expect(p.captionKey, key);
        });
      }
    }

    for (final (stage, _, _) in order) {
      test('merged / ${stage.name}: altısı da dolu, 6/6 Birleştirme', () {
        final p = stageProgress(summary(TeamPhase.merged, stage));
        expect(p.done, 6);
        expect(p.current, 5);
        expect(p.phase, TeamPhase.merged);
        expect(p.captionKey, 'merge');
      });
    }
  });

  test('bilinmeyen aşama ilk parçaya düşer, anahtarı unknown', () {
    final p = stageProgress(summary(TeamPhase.working, TeamStage.unknown));
    expect(p.done, 0);
    expect(p.current, 0);
    expect(p.captionKey, 'unknown');
  });

  test('bilinmeyen evre çalışıyor gibi çizilir', () {
    final p = stageProgress(summary(TeamPhase.unknown, TeamStage.review));
    expect(p.current, 4);
    expect(p.phase, TeamPhase.unknown);
  });
}

TeamProjectSummary _s(
  TeamPhase phase,
  TeamStage stage, {
  TeamRoadmap? roadmap,
}) => TeamProjectSummary(
  id: 'p',
  name: 'P',
  idea: 'i',
  createdAt: DateTime.utc(2026, 11, 27),
  phase: phase,
  stage: stage,
  roadmap: roadmap,
);

const _cur = TeamRoadmapCurrent(
  seq: 2,
  title: 'Not listeleme',
  kind: TeamFeatureKind.feature,
);

void roadmapTests() {
  group('stageProgress: K5 çubuğu', () {
    test('plan onayından önce üç parça, yol haritası olsa da', () {
      const roadmap = TeamRoadmap(total: 5, merged: 0);
      for (final (stage, i) in [
        (TeamStage.research, 0),
        (TeamStage.scope, 1),
        (TeamStage.plan, 2),
      ]) {
        final p = stageProgress(
          _s(TeamPhase.awaitingDecision, stage, roadmap: roadmap),
        );
        expect(p.kind, StageProgressKind.prePlan);
        expect(p.total, 3);
        expect(p.done, i);
        expect(p.current, i);
        expect(p.captionKey, stage.name);
      }
    });

    test('plan onaylı: roadmap.total parça, birleşen dolu, süren iş', () {
      final p = stageProgress(
        _s(
          TeamPhase.working,
          TeamStage.develop,
          roadmap: const TeamRoadmap(total: 5, merged: 1, current: _cur),
        ),
      );
      expect(p.kind, StageProgressKind.roadmap);
      expect(p.total, 5);
      expect(p.done, 1);
      expect(p.current, 1);
      expect(p.item, 2);
      expect(p.itemTitle, 'Not listeleme');
      expect(p.step, 1);
      expect(p.captionKey, 'develop');
    });

    test('adım sırası: spec, develop, verify, review, merge', () {
      const stages = [
        TeamStage.spec,
        TeamStage.develop,
        TeamStage.verify,
        TeamStage.review,
        TeamStage.merge,
      ];
      for (var i = 0; i < stages.length; i++) {
        final p = stageProgress(
          _s(
            TeamPhase.working,
            stages[i],
            roadmap: const TeamRoadmap(total: 3, merged: 0, current: _cur),
          ),
        );
        expect(p.kind, StageProgressKind.roadmap);
        expect(p.step, i);
      }
    });

    test('çıkarılan madde parça sayısına girmez', () {
      final project = TeamProject(
        id: 'p',
        name: 'P',
        idea: 'i',
        createdAt: DateTime.utc(2026, 11, 27),
        phase: TeamPhase.working,
        stage: TeamStage.develop,
        roadmap: const TeamRoadmap(total: 3, merged: 1, current: _cur),
        features: const [
          TeamFeature(
            seq: 1,
            kind: TeamFeatureKind.feature,
            title: 'A',
            state: TeamFeatureState.merged,
          ),
          TeamFeature(
            seq: 2,
            kind: TeamFeatureKind.feature,
            title: 'B',
            state: TeamFeatureState.active,
          ),
          TeamFeature(
            seq: 3,
            kind: TeamFeatureKind.feature,
            title: 'C',
            state: TeamFeatureState.pending,
          ),
          TeamFeature(
            seq: 4,
            kind: TeamFeatureKind.fix,
            title: 'D',
            state: TeamFeatureState.dropped,
          ),
        ],
      );
      expect(stageProgress(project).total, 3);
    });

    test('iş arası: sıradaki bekleyen gösterilmez, son birleşen sayılır', () {
      final project = TeamProject(
        id: 'p',
        name: 'P',
        idea: 'i',
        createdAt: DateTime.utc(2026, 11, 27),
        phase: TeamPhase.working,
        stage: TeamStage.merge,
        roadmap: const TeamRoadmap(total: 3, merged: 2),
        features: const [
          TeamFeature(
            seq: 1,
            kind: TeamFeatureKind.feature,
            title: 'A',
            state: TeamFeatureState.merged,
          ),
          TeamFeature(
            seq: 2,
            kind: TeamFeatureKind.feature,
            title: 'B',
            state: TeamFeatureState.merged,
          ),
          TeamFeature(
            seq: 3,
            kind: TeamFeatureKind.feature,
            title: 'C',
            state: TeamFeatureState.pending,
          ),
        ],
      );
      final p = stageProgress(project);
      expect(p.done, 2);
      expect(p.current, -1);
      expect(p.item, 2);
      expect(p.itemTitle, 'B');
      // Özet verilirse başlık bilinmez.
      final s = stageProgress(
        _s(
          TeamPhase.working,
          TeamStage.merge,
          roadmap: const TeamRoadmap(total: 3, merged: 2),
        ),
      );
      expect(s.item, 2);
      expect(s.itemTitle, isNull);
    });

    test('hiç iş başlamadıysa İş 0', () {
      final p = stageProgress(
        _s(
          TeamPhase.working,
          TeamStage.spec,
          roadmap: const TeamRoadmap(total: 4, merged: 0),
        ),
      );
      expect(p.item, 0);
      expect(p.done, 0);
      expect(p.current, -1);
    });

    test('birleşti: hepsi dolu, adım yok', () {
      final p = stageProgress(
        _s(
          TeamPhase.merged,
          TeamStage.merge,
          roadmap: const TeamRoadmap(total: 4, merged: 4),
        ),
      );
      expect(p.kind, StageProgressKind.roadmap);
      expect(p.total, 4);
      expect(p.done, 4);
      expect(p.allMerged, isTrue);
      expect(p.item, 4);
      expect(p.step, isNull);
    });

    test('eski K4 projesi altı parça kalır', () {
      for (final roadmap in [null, const TeamRoadmap(total: 0, merged: 0)]) {
        final p = stageProgress(
          _s(TeamPhase.working, TeamStage.review, roadmap: roadmap),
        );
        expect(p.kind, StageProgressKind.legacy);
        expect(p.total, 6);
        expect(p.current, 4);
      }
    });
  });
}
