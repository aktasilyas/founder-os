import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_fixture.dart';

TeamProject project(List<Map<String, Object?>> jobs, {Object? gate}) =>
    decodeProject(
      projectDetailJson(
        summary: projectSummaryJson(gate: gate),
        jobs: jobs,
      ),
    );

TeamEvent ev(
  int id,
  String agent,
  String type,
  String text, {
  String jobId = 'j-research',
}) => decodeEvent(
  eventJson(globalId: id, agent: agent, type: type, text: text, jobId: jobId),
);

void main() {
  group('teamBoard', () {
    test('hiç iş yoksa beş rol sabit sırayla sırada (queued) olur', () {
      final board = teamBoard(project([]), []);
      expect(board.map((m) => m.agent), [
        'arastirmaci',
        'sef',
        'mimar',
        'gelistirici',
        'inceleyici',
      ]);
      expect(board.every((m) => m.state == MemberState.queued), isTrue);
    });

    test('mimar plan ve spec işlerinin sonuncusundan', () {
      MemberState mimar(List<Map<String, Object?>> jobs) => teamBoard(
        project(jobs),
        [],
      ).firstWhere((m) => m.agent == 'mimar').state;
      expect(
        mimar([jobJson(id: 'p', stage: 'plan', status: 'running')]),
        MemberState.working,
      );
      expect(
        mimar([jobJson(id: 'p', stage: 'plan', status: 'waitingGate')]),
        MemberState.awaitingYou,
      );
      expect(
        mimar([
          jobJson(id: 'p', stage: 'plan', status: 'approved'),
          jobJson(id: 's', stage: 'spec', status: 'running'),
        ]),
        MemberState.working,
      );
      expect(
        mimar([
          jobJson(id: 'p', stage: 'plan', status: 'approved'),
          jobJson(id: 's', stage: 'spec', status: 'done'),
          jobJson(id: 'd', stage: 'develop', status: 'running'),
        ]),
        MemberState.done,
      );
      expect(
        mimar([jobJson(id: 's', stage: 'spec', status: 'failed')]),
        MemberState.stuck,
      );
    });

    test('K4 projesi (plan ve spec yok): mimar sırada', () {
      final board = teamBoard(
        project([
          jobJson(id: 'j-research', stage: 'research', status: 'done'),
          jobJson(id: 'j-scope', stage: 'scope', status: 'approved'),
          jobJson(id: 'j-dev', stage: 'develop', status: 'running'),
        ]),
        [],
      );
      expect(board[2].agent, 'mimar');
      expect(board[2].state, MemberState.queued);
      expect(board[3].state, MemberState.working);
    });

    test('araştırma bitti, kapsam koşuyor', () {
      final board = teamBoard(
        project([
          jobJson(id: 'j-research', stage: 'research', status: 'done'),
          jobJson(id: 'j-scope', stage: 'scope', status: 'running'),
        ]),
        [
          ev(1, 'arastirmaci', 'tool', 'WebSearch: x'),
          ev(2, 'sef', 'tool', 'Read: cikti/arastirma.md', jobId: 'j-scope'),
          ev(3, 'sef', 'message', 'düşünüyorum', jobId: 'j-scope'),
          ev(4, 'sef', 'tool', 'Grep: lib', jobId: 'j-scope'),
        ],
      );
      expect(board[0].agent, 'arastirmaci');
      expect(board[0].state, MemberState.done);
      expect(board[1].agent, 'sef');
      expect(board[1].state, MemberState.working);
      expect(board[2].state, MemberState.queued);
      expect(board[3].state, MemberState.queued);
      expect(board[4].state, MemberState.queued);
    });

    test('sıradaki (queued) iş sırada sayılır', () {
      final board = teamBoard(
        project([
          jobJson(id: 'j-research', stage: 'research', status: 'done'),
          jobJson(id: 'j-scope', stage: 'scope', status: 'queued'),
        ]),
        [],
      );
      expect(board[1].state, MemberState.queued);
    });

    test('onaylanan işin sahibi done, kapıda bekleyen seni bekliyor', () {
      final board = teamBoard(
        project([
          jobJson(id: 'j-scope', stage: 'scope', status: 'approved'),
          jobJson(id: 'j-review', stage: 'review', status: 'waitingGate'),
        ]),
        [],
      );
      expect(board[1].state, MemberState.done);
      expect(board[4].state, MemberState.awaitingYou);
    });

    test(
      'reddedilen kapının sahibi done olur (D-EKRANLAR: rejected → bitti)',
      () {
        final board = teamBoard(
          project([
            jobJson(id: 'j-research', stage: 'research', status: 'done'),
            jobJson(id: 'j-scope', stage: 'scope', status: 'rejected'),
          ]),
          [],
        );
        expect(board[1].state, MemberState.done);
        expect(board[0].state, MemberState.done);
      },
    );

    test('geliştirme düştüyse gelistirici stuck olur', () {
      final board = teamBoard(
        project([
          jobJson(id: 'j-research', stage: 'research', status: 'done'),
          jobJson(id: 'j-scope', stage: 'scope', status: 'approved'),
          jobJson(
            id: 'j-dev',
            stage: 'develop',
            status: 'failed',
            error: 'Zaman aşımı',
          ),
        ]),
        [],
      );
      expect(board[3].agent, 'gelistirici');
      expect(board[3].state, MemberState.stuck);
      expect(board[0].state, MemberState.done);
    });

    test('yeniden denemede aşamanın son işi geçerlidir', () {
      final board = teamBoard(
        project([
          jobJson(id: 'j1', stage: 'develop', status: 'failed'),
          jobJson(id: 'j2', stage: 'develop', status: 'running'),
        ]),
        [
          ev(1, 'gelistirici', 'tool', 'eski iş', jobId: 'j1'),
          ev(2, 'gelistirici', 'tool', 'yeni iş', jobId: 'j2'),
        ],
      );
      expect(board[3].state, MemberState.working);
    });

    test('bilinmeyen aşamadaki iş kartı etkilemez', () {
      final board = teamBoard(
        project([jobJson(stage: 'deploy', status: 'running')]),
        [],
      );
      expect(board.every((m) => m.state == MemberState.queued), isTrue);
    });
  });

  group('gateJob', () {
    test('kapıda bekleyen son işi döner', () {
      final p = project([
        jobJson(id: 'j1', stage: 'research', status: 'done'),
        jobJson(id: 'j2', stage: 'scope', status: 'waitingGate'),
      ], gate: 'kapsam');
      expect(gateJob(p)?.id, 'j2');
    });

    test('karar beklenmiyorsa null', () {
      final p = project([
        jobJson(id: 'j1', stage: 'develop', status: 'running'),
      ], gate: null);
      expect(gateJob(p), isNull);
    });

    test('gate null iken (eski göç) null', () {
      final p = project([
        jobJson(id: 'j1', stage: 'research', status: 'waitingGate'),
      ], gate: null);
      expect(gateJob(p), isNull);
    });

    test('son iş kapıda değilse null', () {
      final p = project([
        jobJson(id: 'j1', stage: 'scope', status: 'waitingGate'),
        jobJson(id: 'j2', stage: 'develop', status: 'running'),
      ], gate: null);
      expect(gateJob(p), isNull);
    });

    test('iş yoksa null', () {
      expect(gateJob(project([], gate: null)), isNull);
    });
  });

  group('verifyPassed', () {
    test('done → true', () {
      final p = project([jobJson(stage: 'verify', status: 'done')]);
      expect(verifyPassed(p), isTrue);
    });

    test('failed → false', () {
      final p = project([jobJson(stage: 'verify', status: 'failed')]);
      expect(verifyPassed(p), isFalse);
    });

    test('verify işi yoksa null', () {
      final p = project([jobJson(stage: 'develop', status: 'done')]);
      expect(verifyPassed(p), isNull);
    });

    test('son verify işi geçerlidir', () {
      final p = project([
        jobJson(id: 'j1', stage: 'verify', status: 'failed'),
        jobJson(id: 'j2', stage: 'verify', status: 'done'),
      ]);
      expect(verifyPassed(p), isTrue);
    });

    test('koşan verify işi null', () {
      final p = project([jobJson(stage: 'verify', status: 'running')]);
      expect(verifyPassed(p), isNull);
    });
  });
}
