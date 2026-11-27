import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/office_state.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_fixture.dart';

TeamProject project(
  List<Map<String, Object?>> jobs, {
  String phase = 'working',
  String stage = 'develop',
  Object? gate,
}) => decodeProject(
  projectDetailJson(
    summary: projectSummaryJson(phase: phase, stage: stage, gate: gate),
    jobs: jobs,
  ),
);

TeamProjectSummary summary(
  String id,
  String phase, {
  String? lastEventAt,
  String createdAt = '2026-11-25T10:00:00+00:00',
  String? archivedAt,
}) => decodeProject(
  projectSummaryJson(
    id: id,
    phase: phase,
    createdAt: createdAt,
    lastEventAt: lastEventAt,
    archivedAt: archivedAt,
  ),
);

TeamEvent ev(
  int id,
  String text, {
  String agent = 'gelistirici',
  String jobId = 'j',
}) => decodeEvent(
  eventJson(globalId: id, agent: agent, text: text, jobId: jobId),
);

DeskState desk(OfficeState s, String role) =>
    s.desks.firstWhere((d) => d.role == role);

void main() {
  group('focusProjectId', () {
    test('proje yok', () {
      expect(focusProjectId(const []), isNull);
    });

    test('working önce gelir; aralarında en yeni etkinlik', () {
      final id = focusProjectId([
        summary('a', 'awaitingDecision', lastEventAt: '2026-11-25T12:00:00Z'),
        summary('b', 'working', lastEventAt: '2026-11-25T11:00:00Z'),
        summary('c', 'working', lastEventAt: '2026-11-25T11:30:00Z'),
        summary('d', 'failed', lastEventAt: '2026-11-25T13:00:00Z'),
      ]);
      expect(id, 'c');
    });

    test('working yoksa en son olayı olan awaitingDecision', () {
      final id = focusProjectId([
        summary('a', 'awaitingDecision', lastEventAt: '2026-11-25T11:00:00Z'),
        summary('b', 'awaitingDecision', lastEventAt: '2026-11-25T12:00:00Z'),
        summary('c', 'failed', lastEventAt: '2026-11-25T13:00:00Z'),
      ]);
      expect(id, 'b');
    });

    test('olayı olmayanın etkinliği oluşturulma tarihidir', () {
      final id = focusProjectId([
        summary('a', 'working', createdAt: '2026-11-25T09:00:00Z'),
        summary('b', 'working', createdAt: '2026-11-25T10:00:00Z'),
      ]);
      expect(id, 'b');
    });

    test('yoksa failed', () {
      final id = focusProjectId([
        summary('a', 'stopped'),
        summary('b', 'failed', lastEventAt: '2026-11-25T11:00:00Z'),
        summary('c', 'merged'),
      ]);
      expect(id, 'b');
    });

    test('yalnız stopped, merged, unknown ve arşivli: odak yok', () {
      expect(
        focusProjectId([
          summary('a', 'stopped'),
          summary('b', 'merged'),
          summary('c', 'unknown'),
          summary('d', 'working', archivedAt: '2026-11-25T11:00:00Z'),
        ]),
        isNull,
      );
    });

    test('eşitlikte kimlik sırası belirler (kararlı)', () {
      final id = focusProjectId([
        summary('b', 'working', lastEventAt: '2026-11-25T11:00:00Z'),
        summary('a', 'working', lastEventAt: '2026-11-25T11:00:00Z'),
      ]);
      expect(id, 'a');
    });
  });

  group('officeState: poz tablosu', () {
    // Rolün son işi → poz.
    final table = <String, Pose>{
      'running': Pose.working,
      'waitingGate': Pose.waiting,
      'failed': Pose.stuck,
      'cancelled': Pose.stuck,
      'done': Pose.done,
      'approved': Pose.done,
      'rejected': Pose.done,
      'queued': Pose.done,
    };
    table.forEach((status, pose) {
      test('geliştirici işi $status → ${pose.name}', () {
        final s = officeState(
          project([jobJson(id: 'j', stage: 'develop', status: status)]),
          const [],
        );
        expect(desk(s, 'gelistirici').pose, pose);
        // İşi olmayan diğer roller bitti.
        expect(desk(s, 'sef').pose, Pose.done);
      });
    });

    test('dört masa sabit sırada', () {
      final s = officeState(project(const []), const []);
      expect(s.desks.map((d) => d.role), [
        'arastirmaci',
        'sef',
        'gelistirici',
        'inceleyici',
      ]);
    });

    test('her rol kendi aşamasının işine bakar', () {
      final s = officeState(
        project([
          jobJson(id: 'j1', stage: 'research', status: 'failed'),
          jobJson(id: 'j2', stage: 'scope', status: 'waitingGate'),
          jobJson(id: 'j3', stage: 'develop', status: 'running'),
          jobJson(id: 'j4', stage: 'review', status: 'cancelled'),
        ]),
        const [],
      );
      expect(desk(s, 'arastirmaci').pose, Pose.stuck);
      expect(desk(s, 'sef').pose, Pose.waiting);
      expect(desk(s, 'gelistirici').pose, Pose.working);
      expect(desk(s, 'inceleyici').pose, Pose.stuck);
    });

    test('yeniden denemede aşamanın son işi geçerlidir', () {
      final s = officeState(
        project([
          jobJson(id: 'j1', stage: 'develop', status: 'failed'),
          jobJson(id: 'j2', stage: 'develop', status: 'running'),
        ]),
        const [],
      );
      expect(desk(s, 'gelistirici').pose, Pose.working);
    });
  });

  group('officeState: balon', () {
    test('çalışanın balonu şimdiki zamanlı son tool olayı', () {
      final s = officeState(
        project([jobJson(id: 'j', stage: 'develop', status: 'running')]),
        [
          ev(1, 'Bash: flutter analyze'),
          ev(2, 'Write: test/note_list_test.dart'),
        ],
      );
      final d = desk(s, 'gelistirici');
      expect(d.bubble?.kind, ActivityKind.fileWrite);
      expect(d.bubble?.arg, 'note_list_test.dart');
      expect(d.bubble?.tense, ActivityTense.present);
      expect(d.waitingBubble, isFalse);
    });

    test('çalışan ama olayı yok: balon yok', () {
      final s = officeState(
        project([jobJson(id: 'j', stage: 'develop', status: 'running')]),
        const [],
      );
      expect(desk(s, 'gelistirici').bubble, isNull);
    });

    test('bekleyen "Kararını bekliyorum" balonu taşır', () {
      final s = officeState(
        project(
          [jobJson(id: 'j', stage: 'scope', status: 'waitingGate')],
          phase: 'awaitingDecision',
          stage: 'scope',
          gate: 'kapsam',
        ),
        const [],
      );
      final d = desk(s, 'sef');
      expect(d.pose, Pose.waiting);
      expect(d.waitingBubble, isTrue);
      expect(d.bubble, isNull);
    });

    test('takılan ve biten masada balon yok', () {
      final s = officeState(
        project([
          jobJson(id: 'j1', stage: 'research', status: 'done'),
          jobJson(id: 'j2', stage: 'scope', status: 'failed'),
        ]),
        [ev(1, 'Read: a', agent: 'sef', jobId: 'j2')],
      );
      for (final d in s.desks) {
        expect(d.bubble, isNull, reason: d.role);
        expect(d.waitingBubble, isFalse, reason: d.role);
      }
    });

    test('başka işin olayı balona girmez; kopru olayı da girmez', () {
      final s = officeState(
        project([
          jobJson(id: 'j1', stage: 'develop', status: 'failed'),
          jobJson(id: 'j2', stage: 'develop', status: 'running'),
        ]),
        [
          ev(1, 'Read: eski', jobId: 'j1'),
          ev(2, 'flutter test: geçti', agent: 'kopru', jobId: 'j2'),
        ],
      );
      expect(desk(s, 'gelistirici').bubble, isNull);
    });
  });

  group('officeState: ruh hali', () {
    test('ajan çalışıyor', () {
      final s = officeState(
        project([
          jobJson(id: 'j1', stage: 'research', status: 'done'),
          jobJson(id: 'j2', stage: 'scope', status: 'running'),
        ], stage: 'scope'),
        const [],
      );
      expect(s.mood, OfficeMood.agentWorking);
      expect(s.activeRole, 'sef');
      expect(s.focusProjectId, 'not-defteri');
    });

    test('plan ya da spec koşarken mimar çalışıyor; masalar dört kalır', () {
      for (final stage in ['plan', 'spec']) {
        final s = officeState(
          project([
            jobJson(id: 'j1', stage: 'scope', status: 'approved'),
            jobJson(id: 'j2', stage: stage, status: 'running'),
          ], stage: stage),
          const [],
        );
        expect(s.mood, OfficeMood.agentWorking, reason: stage);
        expect(s.activeRole, 'mimar', reason: stage);
        expect(s.desks, hasLength(4), reason: stage);
        expect(s.desks.where((d) => d.pose == Pose.working), isEmpty);
      }
    });

    test('verify koşarken köprü çalışıyor, hiçbir masa working değil', () {
      final s = officeState(
        project([
          jobJson(id: 'j1', stage: 'develop', status: 'done'),
          jobJson(id: 'j2', stage: 'verify', status: 'running'),
        ], stage: 'verify'),
        [ev(1, 'flutter test: geçti', agent: 'kopru', jobId: 'j2')],
      );
      expect(s.mood, OfficeMood.bridgeWorking);
      expect(s.activeRole, isNull);
      expect(s.desks.where((d) => d.pose == Pose.working), isEmpty);
    });

    test('merge koşarken de köprü çalışıyor', () {
      final s = officeState(
        project([
          jobJson(id: 'j1', stage: 'review', status: 'approved'),
          jobJson(id: 'j2', stage: 'merge', status: 'running'),
        ], stage: 'merge'),
        const [],
      );
      expect(s.mood, OfficeMood.bridgeWorking);
      expect(s.desks.where((d) => d.pose == Pose.working), isEmpty);
    });

    test('karar bekleniyor: şef (kapsam) ve inceleyici (birleştirme)', () {
      final scope = officeState(
        project(
          [jobJson(id: 'j', stage: 'scope', status: 'waitingGate')],
          phase: 'awaitingDecision',
          stage: 'scope',
          gate: 'kapsam',
        ),
        const [],
      );
      expect(scope.mood, OfficeMood.awaitingDecision);
      expect(scope.activeRole, 'sef');
      final review = officeState(
        project(
          [jobJson(id: 'j', stage: 'review', status: 'waitingGate')],
          phase: 'awaitingDecision',
          stage: 'review',
          gate: 'birlestirme',
        ),
        const [],
      );
      expect(review.mood, OfficeMood.awaitingDecision);
      expect(review.activeRole, 'inceleyici');
    });

    test('takıldı: rol işi düştüyse o rol', () {
      final s = officeState(
        project([
          jobJson(id: 'j', stage: 'develop', status: 'failed'),
        ], phase: 'failed'),
        const [],
      );
      expect(s.mood, OfficeMood.stuck);
      expect(s.activeRole, 'gelistirici');
      expect(desk(s, 'gelistirici').pose, Pose.stuck);
    });

    test('takıldı: doğrulama düştüyse masa takılmaz, ruh hali takıldı', () {
      final s = officeState(
        project(
          [jobJson(id: 'j', stage: 'verify', status: 'failed')],
          phase: 'failed',
          stage: 'verify',
        ),
        const [],
      );
      expect(s.mood, OfficeMood.stuck);
      expect(s.activeRole, isNull);
      expect(s.desks.where((d) => d.pose == Pose.stuck), isEmpty);
    });

    test('durdurulmuş ve birleştirilmiş proje boşta', () {
      for (final phase in ['stopped', 'merged']) {
        final s = officeState(
          project([
            jobJson(id: 'j', stage: 'scope', status: 'rejected'),
          ], phase: phase),
          const [],
        );
        expect(s.mood, OfficeMood.idle, reason: phase);
        expect(s.activeRole, isNull);
      }
    });

    test('işi olmayan çalışan proje boşta sayılır', () {
      final s = officeState(project(const []), const []);
      expect(s.mood, OfficeMood.idle);
    });
  });

  test('odak yokken dört masa done, mood idle', () {
    final s = officeState(null, const []);
    expect(s.focusProjectId, isNull);
    expect(s.mood, OfficeMood.idle);
    expect(s.activeRole, isNull);
    expect(s.desks, hasLength(4));
    expect(s.desks.every((d) => d.pose == Pose.done), isTrue);
    expect(s.desks.every((d) => d.bubble == null && !d.waitingBubble), isTrue);
  });
}
