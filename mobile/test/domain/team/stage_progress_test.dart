import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_fixture.dart';

TeamProjectSummary summary(TeamPhase phase, TeamStage stage) => decodeProject(
  projectSummaryJson(phase: phase.name, stage: stage.name, gate: null),
);

void main() {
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
