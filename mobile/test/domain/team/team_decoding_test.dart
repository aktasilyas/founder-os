import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_fixture.dart';

void main() {
  group('decodeProject', () {
    test('tam örnek çözülür', () {
      final p = decodeProject(projectDetailJson());
      expect(p.id, 'not-defteri');
      expect(p.name, 'Not Defteri');
      expect(p.phase, TeamPhase.awaitingDecision);
      expect(p.stage, TeamStage.scope);
      expect(p.gate, 'kapsam');
      expect(p.branch, isNull);
      expect(p.createdAt, DateTime.utc(2026, 11, 25, 14, 57));
      expect(p.lastEventAt, DateTime.utc(2026, 11, 25, 15, 3));
      expect(p.archivedAt, isNull);
      expect(p.jobs, hasLength(2));
      expect(p.jobs.last.status, TeamJobStatus.waitingGate);
      expect(p.jobs.last.stage, TeamStage.scope);
      expect(p.jobs.last.result, contains('Öneri: go'));
    });

    test('bilinmeyen phase ve stage unknown olur', () {
      final p = decodeProject(
        projectDetailJson(
          summary: projectSummaryJson(phase: 'paused', stage: 'deploy'),
        ),
      );
      expect(p.phase, TeamPhase.unknown);
      expect(p.stage, TeamStage.unknown);
    });

    test('phase ve stage null ise unknown olur', () {
      final p = decodeProject(
        projectDetailJson(
          summary: projectSummaryJson(phase: null, stage: null),
          jobs: [],
        ),
      );
      expect(p.phase, TeamPhase.unknown);
      expect(p.stage, TeamStage.unknown);
      expect(p.jobs, isEmpty);
    });

    test('gate null ve lastEventAt ile archivedAt yoksa sorun olmaz', () {
      final json = projectDetailJson(
        summary: projectSummaryJson(gate: null, phase: 'working'),
      )..remove('lastEventAt');
      json.remove('archivedAt');
      final p = decodeProject(json);
      expect(p.gate, isNull);
      expect(p.lastEventAt, isNull);
      expect(p.archivedAt, isNull);
    });

    group('lastActivity', () {
      Map<String, Object?> withActivity(Object? value) => {
        ...projectSummaryJson(),
        'lastActivity': value,
      };

      test('dolu gelirse çözülür', () {
        final p = decodeProject(
          withActivity({
            'agent': 'gelistirici',
            'type': 'tool',
            'text': 'Write: lib/a.dart',
            'ts': '2026-11-25T15:03:00+00:00',
            'stage': 'develop',
          }),
        );
        final a = p.lastActivity!;
        expect(a.agent, 'gelistirici');
        expect(a.type, TeamEventType.tool);
        expect(a.text, 'Write: lib/a.dart');
        expect(a.ts, DateTime.utc(2026, 11, 25, 15, 3));
        expect(a.stage, TeamStage.develop);
      });

      test('null, yok ve bozuk değer null olur (eski köprüler)', () {
        expect(decodeProject(withActivity(null)).lastActivity, isNull);
        expect(decodeProject(projectSummaryJson()).lastActivity, isNull);
        expect(decodeProject(withActivity('x')).lastActivity, isNull);
        expect(
          decodeProject(withActivity({'agent': 'sef'})).lastActivity,
          isNull,
        );
      });

      test('bilinmeyen tür ve aşama unknown olur', () {
        final p = decodeProject(
          withActivity({
            'agent': 'sef',
            'type': 'x',
            'text': '',
            'ts': '2026-11-25T15:03:00+00:00',
            'stage': 'y',
          }),
        );
        expect(p.lastActivity!.type, TeamEventType.unknown);
        expect(p.lastActivity!.stage, TeamStage.unknown);
        expect(p.lastActivity!.text, '');
      });

      test('liste öğesinde de çözülür', () {
        final list = decodeProjectList([
          withActivity({
            'agent': 'sef',
            'type': 'tool',
            'text': 'Read: a',
            'ts': '2026-11-25T15:03:00+00:00',
            'stage': 'scope',
          }),
        ]);
        expect(list.single.lastActivity?.text, 'Read: a');
      });
    });

    test('archivedAt dolu gelirse çözülür', () {
      final p = decodeProject(
        projectDetailJson(
          summary: projectSummaryJson(archivedAt: '2026-11-26T10:00:00+00:00'),
        ),
      );
      expect(p.archivedAt, DateTime.utc(2026, 11, 26, 10));
    });

    test('bilinmeyen iş durumu unknown olur', () {
      final p = decodeProject(
        projectDetailJson(jobs: [jobJson(status: 'sleeping')]),
      );
      expect(p.jobs.single.status, TeamJobStatus.unknown);
    });

    test('jobs yoksa boş liste olur', () {
      final json = projectSummaryJson();
      expect(decodeProject(json).jobs, isEmpty);
    });

    for (final key in ['id', 'name', 'idea', 'createdAt']) {
      test('$key eksikse FormatException', () {
        final json = projectDetailJson()..remove(key);
        expect(() => decodeProject(json), throwsFormatException);
      });
    }

    test('id yanlış türdeyse FormatException', () {
      final json = projectDetailJson()..['id'] = 5;
      expect(() => decodeProject(json), throwsFormatException);
    });

    test('tarih bozuksa FormatException', () {
      final json = projectDetailJson()..['createdAt'] = 'dün';
      expect(() => decodeProject(json), throwsFormatException);
    });

    test('işte id eksikse FormatException', () {
      final job = jobJson()..remove('id');
      expect(
        () => decodeProject(projectDetailJson(jobs: [job])),
        throwsFormatException,
      );
    });
  });

  group('decodeProjectList', () {
    test('özet listesi çözülür', () {
      final list = decodeProjectList([
        projectSummaryJson(id: 'a'),
        projectSummaryJson(id: 'b', phase: 'merged'),
      ]);
      expect(list.map((p) => p.id), ['a', 'b']);
      expect(list.last.phase, TeamPhase.merged);
    });

    test('liste değilse FormatException', () {
      expect(() => decodeProjectList({'a': 1}), throwsFormatException);
      expect(() => decodeProjectList(null), throwsFormatException);
    });

    test('öğe nesne değilse FormatException', () {
      expect(() => decodeProjectList(['x']), throwsFormatException);
    });
  });

  group('decodeEvent', () {
    test('tam örnek çözülür', () {
      final e = decodeEvent(eventJson());
      expect(e.jobId, 'a1b2c3d4-0000-0000-0000-000000000001');
      expect(e.globalId, 47);
      expect(e.seq, 1);
      expect(e.ts, DateTime.utc(2026, 11, 25, 14, 58, 10));
      expect(e.agent, 'arastirmaci');
      expect(e.type, TeamEventType.tool);
      expect(e.text, contains('WebSearch'));
      expect(e.stage, TeamStage.research);
    });

    test('bilinmeyen tür ve aşama unknown olur', () {
      final e = decodeEvent(eventJson(type: 'thought', stage: 'deploy'));
      expect(e.type, TeamEventType.unknown);
      expect(e.stage, TeamStage.unknown);
    });

    test('stage yoksa unknown olur', () {
      final json = eventJson()..remove('stage');
      expect(decodeEvent(json).stage, TeamStage.unknown);
    });

    test('bilinmeyen ajan adı olduğu gibi kalır', () {
      expect(decodeEvent(eventJson(agent: 'yeni-ajan')).agent, 'yeni-ajan');
    });

    for (final key in ['jobId', 'globalId', 'seq', 'ts', 'agent', 'type']) {
      test('$key eksikse FormatException', () {
        final json = eventJson()..remove(key);
        expect(() => decodeEvent(json), throwsFormatException);
      });
    }

    test('text boş dize olabilir', () {
      expect(decodeEvent(eventJson(text: '')).text, '');
    });
  });
}
