import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_fixture.dart';
import '../../support/team_k5_fixture.dart';

TeamProject project(List<Map<String, Object?>> jobs, {Object? gate}) =>
    decodeProject(
      projectDetailJson(
        summary: projectSummaryJson(gate: gate),
        jobs: jobs,
      ),
    );

/// Yol haritalı K5 projesi: [stage] aşamasında, [features] maddeleriyle.
TeamProject k5(
  List<Map<String, Object?>> jobs, {
  required List<Map<String, Object?>> features,
  String stage = 'develop',
  String phase = 'working',
}) => decodeProject({
  ...projectDetailJson(
    summary: projectSummaryJson(phase: phase, stage: stage, gate: null),
    jobs: jobs,
  ),
  'features': features,
});

/// Maddenin bir işi (kimlik aşama ve sıradan).
Map<String, Object?> fj(String stage, String status, int seq) =>
    k5JobJson(id: '$stage-$seq', stage: stage, status: status, featureSeq: seq);

/// Plan onaylı; 1. madde tam zinciriyle birleşmiş.
final _planned = [
  jobJson(id: 'j-research', stage: 'research', status: 'done'),
  jobJson(id: 'j-scope', stage: 'scope', status: 'approved'),
  k5JobJson(id: 'j-plan', stage: 'plan', status: 'approved', featureSeq: null),
  fj('spec', 'done', 1),
  fj('develop', 'done', 1),
  fj('verify', 'done', 1),
  fj('review', 'done', 1),
  fj('merge', 'done', 1),
];

Map<String, MemberState> states(TeamProject p) => {
  for (final m in teamBoard(p)) m.agent: m.state,
};

void main() {
  group('teamBoard', () {
    test('hiç iş yoksa beş rol sabit sırayla sırada (queued) olur', () {
      final board = teamBoard(project([]));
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
      MemberState mimar(List<Map<String, Object?>> jobs) =>
          states(project(jobs))['mimar']!;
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
      );
      expect(board[1].state, MemberState.queued);
    });

    test('onaylanan işin sahibi done, kapıda bekleyen seni bekliyor', () {
      final board = teamBoard(
        project([
          jobJson(id: 'j-scope', stage: 'scope', status: 'approved'),
          jobJson(id: 'j-review', stage: 'review', status: 'waitingGate'),
        ]),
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
      );
      expect(board[3].state, MemberState.working);
    });

    test('bilinmeyen aşamadaki iş kartı etkilemez', () {
      final board = teamBoard(
        project([jobJson(stage: 'deploy', status: 'running')]),
      );
      expect(board.every((m) => m.state == MemberState.queued), isTrue);
    });
  });

  group('teamBoard: süren madde (D12)', () {
    final features = [
      featureJson(seq: 1, state: 'merged'),
      featureJson(seq: 2, state: 'active'),
      featureJson(seq: 3, state: 'pending'),
    ];

    // Projenin aşaması, 2. maddenin işleri ve beklenen mimar, geliştirici,
    // inceleyici durumu. 1. madde her satırda tam zinciriyle birleşmiş.
    final table =
        <
          (
            String,
            List<Map<String, Object?>>,
            MemberState,
            MemberState,
            MemberState,
          )
        >[
          (
            'spec',
            [fj('spec', 'running', 2)],
            MemberState.working,
            MemberState.queued,
            MemberState.queued,
          ),
          (
            'develop',
            [fj('spec', 'done', 2), fj('develop', 'running', 2)],
            MemberState.done,
            MemberState.working,
            MemberState.queued,
          ),
          (
            'verify',
            [
              fj('spec', 'done', 2),
              fj('develop', 'done', 2),
              fj('verify', 'failed', 2),
            ],
            MemberState.done,
            MemberState.done,
            MemberState.queued,
          ),
          (
            'review',
            [
              fj('spec', 'done', 2),
              fj('develop', 'done', 2),
              fj('verify', 'done', 2),
              fj('review', 'waitingGate', 2),
            ],
            MemberState.done,
            MemberState.done,
            MemberState.awaitingYou,
          ),
          (
            'develop',
            [
              fj('spec', 'done', 2),
              fj('develop', 'done', 2),
              fj('verify', 'done', 2),
              fj('review', 'done', 2),
              fj('develop', 'running', 2),
            ],
            MemberState.done,
            MemberState.working,
            MemberState.done,
          ),
        ];
    for (final (stage, jobs, mimar, dev, review) in table) {
      test('2. madde $stage aşamasında, ${jobs.length} işle', () {
        final s = states(
          k5([..._planned, ...jobs], features: features, stage: stage),
        );
        expect(s['arastirmaci'], MemberState.done);
        expect(s['sef'], MemberState.done);
        expect(s['mimar'], mimar, reason: 'mimar');
        expect(s['gelistirici'], dev, reason: 'gelistirici');
        expect(s['inceleyici'], review, reason: 'inceleyici');
      });
    }

    test('1. madde birleşti, 2. madde gelişiyor: inceleyici sırada', () {
      final s = states(
        k5([
          ..._planned,
          fj('spec', 'done', 2),
          fj('develop', 'running', 2),
        ], features: features),
      );
      expect(s['mimar'], MemberState.done);
      expect(s['gelistirici'], MemberState.working);
      expect(s['inceleyici'], MemberState.queued);
    });

    test('süren madde yoksa (iki madde arası) son iş kuralı', () {
      final s = states(
        k5(
          _planned,
          features: [
            featureJson(seq: 1, state: 'merged'),
            featureJson(seq: 2, state: 'pending'),
          ],
          stage: 'merge',
        ),
      );
      expect(s['mimar'], MemberState.done);
      expect(s['gelistirici'], MemberState.done);
      expect(s['inceleyici'], MemberState.done);
    });

    test('plan aşamasında madde kuralı uygulanmaz', () {
      final s = states(
        k5(
          [
            jobJson(id: 'j-research', stage: 'research', status: 'done'),
            jobJson(id: 'j-scope', stage: 'scope', status: 'approved'),
            k5JobJson(
              id: 'j-plan',
              stage: 'plan',
              status: 'waitingGate',
              featureSeq: null,
            ),
          ],
          features: [featureJson(seq: 1, state: 'active')],
          stage: 'plan',
          phase: 'awaitingDecision',
        ),
      );
      expect(s['mimar'], MemberState.awaitingYou);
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

    // Köprünün raporu (bridge Verifier.cs, VerifyReport.ToMarkdown).
    const notRun =
        '# Doğrulama\n\n'
        'Doğrulama komutu tanımlı değil; testler koşulmadı.\n';
    const passed = '# Doğrulama\n\nSonuç: geçti.\n';

    for (final (name, status, result, expected) in [
      ('komut koşmadan biten done → null', 'done', notRun, null),
      ('sonucu geçti olan done → true', 'done', passed, true),
      ('sonucu boş done → true', 'done', '', true),
      (
        'failed → false (sonuç yazılıyken)',
        'failed',
        '# Doğrulama\n\nSonuç: başarısız.\n',
        false,
      ),
    ]) {
      test(name, () {
        final p = project([
          jobJson(stage: 'verify', status: status, result: result),
        ]);
        expect(verifyPassed(p), expected);
      });
    }

    for (final (name, first, last, expected) in [
      ('önceki koşmadı, sonuncusu geçti → true', notRun, passed, true),
      ('önceki geçti, sonuncusu koşmadı → null', passed, notRun, null),
    ]) {
      test(name, () {
        final p = project([
          jobJson(id: 'j1', stage: 'verify', status: 'done', result: first),
          jobJson(id: 'j2', stage: 'verify', status: 'done', result: last),
        ]);
        expect(verifyPassed(p), expected);
      });
    }
  });

  group('mergedWithoutTests', () {
    const notRun =
        '# Doğrulama\n\n'
        'Doğrulama komutu tanımlı değil; testler koşulmadı.\n';
    const passed = '# Doğrulama\n\nSonuç: geçti.\n';

    /// [seq] maddesinin doğrulama işi.
    Map<String, Object?> verify(
      int seq,
      String? result, {
      String status = 'done',
      String id = 'v',
    }) => {
      ...k5JobJson(
        id: '$id-$seq',
        stage: 'verify',
        status: status,
        featureSeq: seq,
      ),
      'result': result,
    };

    int count(
      List<Map<String, Object?>> jobs, {
      List<String> states = const ['merged', 'merged'],
    }) => mergedWithoutTests(
      k5(
        jobs,
        features: [
          for (final (i, state) in states.indexed)
            featureJson(seq: i + 1, state: state),
        ],
        stage: 'merge',
        phase: 'merged',
      ),
    );

    test('iki birleşmiş maddeden biri koşmamış → 1', () {
      expect(count([verify(1, notRun), verify(2, passed)]), 1);
      expect(count([verify(1, passed), verify(2, notRun)]), 1);
    });

    test('iki maddenin ikisi de koşmamış → 2', () {
      expect(count([verify(1, notRun), verify(2, notRun)]), 2);
    });

    test('bütün doğrulamalar geçmiş → 0', () {
      expect(count([verify(1, passed), verify(2, passed)]), 0);
    });

    test('sonucu boş done iş sayılmaz', () {
      expect(count([verify(1, null), verify(2, '')]), 0);
    });

    test('done olmayan iş cümleyi taşısa da sayılmaz', () {
      expect(count([verify(1, notRun, status: 'failed')]), 0);
    });

    test('doğrulama işi olmayan birleşmiş madde sayılmaz', () {
      expect(count([fj('merge', 'done', 1)]), 0);
    });

    test('maddenin son doğrulaması geçerlidir', () {
      expect(count([verify(1, notRun, id: 'a'), verify(1, passed)]), 0);
      expect(count([verify(1, passed, id: 'a'), verify(1, notRun)]), 1);
    });

    test('çıkarılmış ve bekleyen madde sayılmaz', () {
      expect(
        count(
          [verify(1, notRun), verify(2, notRun), verify(3, notRun)],
          states: ['merged', 'dropped', 'pending'],
        ),
        1,
      );
    });

    for (final (name, results, expected) in [
      ('koşmamış → 1', [notRun], 1),
      ('geçmiş → 0', [passed], 0),
      ('önceki koşmadı, sonuncusu geçti → 0', [notRun, passed], 0),
      ('önceki geçti, sonuncusu koşmadı → 1', [passed, notRun], 1),
      ('doğrulama işi yok → 0', <String>[], 0),
    ]) {
      test('maddesiz proje: $name', () {
        final p = project([
          for (final (i, result) in results.indexed)
            jobJson(id: 'v$i', stage: 'verify', status: 'done', result: result),
        ]);
        expect(mergedWithoutTests(p), expected);
      });
    }
  });
}
