import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/stopped_reason.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_details.dart';

void main() {
  TeamProject stopped(List<TeamJob> jobs) =>
      project(phase: TeamPhase.stopped, jobs: jobs);

  test('kapsamda reddedilmiş, notlu', () {
    final p = stopped([
      job('r', TeamStage.research, TeamJobStatus.done),
      job(
        's',
        TeamStage.scope,
        TeamJobStatus.rejected,
        decisionNote: '  Pazar çok küçük.  ',
      ),
    ]);
    expect(
      stoppedReason(p),
      const StoppedReason(StoppedGate.scope, note: 'Pazar çok küçük.'),
    );
  });

  test('planda reddedilmiş, notsuz', () {
    final p = stopped([
      job('s', TeamStage.scope, TeamJobStatus.approved),
      job('p', TeamStage.plan, TeamJobStatus.rejected),
    ]);
    expect(stoppedReason(p), const StoppedReason(StoppedGate.plan));
  });

  test('birleştirmede (inceleme işi) reddedilmiş', () {
    final p = stopped([
      job('d', TeamStage.develop, TeamJobStatus.done),
      job(
        'rv',
        TeamStage.review,
        TeamJobStatus.rejected,
        decisionNote: 'Testler yetersiz',
      ),
    ]);
    expect(
      stoppedReason(p),
      const StoppedReason(StoppedGate.merge, note: 'Testler yetersiz'),
    );
  });

  test('birleştirme işi de birleştirme kapısıdır', () {
    final p = stopped([job('m', TeamStage.merge, TeamJobStatus.rejected)]);
    expect(stoppedReason(p).gate, StoppedGate.merge);
  });

  test('yalnız boşluk olan not gösterilmez', () {
    final p = stopped([
      job('s', TeamStage.scope, TeamJobStatus.rejected, decisionNote: '   '),
    ]);
    expect(stoppedReason(p), const StoppedReason(StoppedGate.scope));
  });

  test('birden çok ret varsa sonuncusu', () {
    final p = stopped([
      job('s', TeamStage.scope, TeamJobStatus.rejected, decisionNote: 'eski'),
      job('p', TeamStage.plan, TeamJobStatus.rejected, decisionNote: 'yeni'),
      job('x', TeamStage.develop, TeamJobStatus.cancelled),
    ]);
    expect(
      stoppedReason(p),
      const StoppedReason(StoppedGate.plan, note: 'yeni'),
    );
  });

  test('reddedilmiş iş yoksa ya da öteki aşamadaysa genel', () {
    expect(
      stoppedReason(
        stopped([job('d', TeamStage.develop, TeamJobStatus.cancelled)]),
      ),
      const StoppedReason(StoppedGate.generic),
    );
    expect(stoppedReason(stopped(const [])).gate, StoppedGate.generic);
    expect(
      stoppedReason(
        stopped([job('d', TeamStage.develop, TeamJobStatus.rejected)]),
      ).gate,
      StoppedGate.generic,
    );
  });
}
