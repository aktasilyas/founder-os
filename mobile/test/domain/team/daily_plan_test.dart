import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/daily_plan.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

final _now = DateTime.utc(2026, 12, 21, 12);
final _created = DateTime.utc(2026, 12, 1);

DateTime _at(int minute) => DateTime.utc(2026, 12, 21, 10, minute);

TeamProjectSummary _summary(
  String id, {
  TeamPhase phase = TeamPhase.working,
  TeamStage stage = TeamStage.develop,
  DateTime? lastEventAt,
  DateTime? archivedAt,
  TeamRoadmap? roadmap,
}) => TeamProjectSummary(
  id: id,
  name: 'Proje $id',
  idea: 'fikir',
  createdAt: _created,
  phase: phase,
  stage: stage,
  lastEventAt: lastEventAt,
  archivedAt: archivedAt,
  roadmap: roadmap,
);

/// [s] özetinin ayrıntısı; [statuses] eski → yeni iş durumlarıdır, son işin
/// `createdAt`'ı [jobAt].
TeamProject _detail(
  TeamProjectSummary s,
  List<TeamJobStatus> statuses, {
  DateTime? jobAt,
  List<TeamFeature> features = const [],
}) => TeamProject(
  id: s.id,
  name: s.name,
  idea: s.idea,
  createdAt: s.createdAt,
  phase: s.phase,
  stage: s.stage,
  lastEventAt: s.lastEventAt,
  archivedAt: s.archivedAt,
  roadmap: s.roadmap,
  features: features,
  jobs: [
    for (final (i, status) in statuses.indexed)
      TeamJob(
        id: '${s.id}-$i',
        projectId: s.id,
        stage: s.stage,
        status: status,
        createdAt: i == statuses.length - 1 ? jobAt ?? _created : _created,
        updatedAt: _now,
      ),
  ],
);

TeamFeature _feature(int seq, String title, TeamFeatureState state) =>
    TeamFeature(
      seq: seq,
      kind: TeamFeatureKind.feature,
      title: title,
      state: state,
    );

DailyPlan _plan(
  List<TeamProjectSummary> projects, [
  List<TeamProject> details = const [],
]) => dailyPlan(projects, {for (final d in details) d.id: d}, _now);

List<String> _ids(DailyPlan plan) => [
  for (final item in plan.items) item.project.id,
];

void main() {
  group('tür son işten çıkar', () {
    final cases = <(TeamJobStatus, DailyPlanKind)>[
      (TeamJobStatus.running, DailyPlanKind.running),
      (TeamJobStatus.queued, DailyPlanKind.queued),
      (TeamJobStatus.done, DailyPlanKind.idle),
      (TeamJobStatus.approved, DailyPlanKind.idle),
      (TeamJobStatus.revised, DailyPlanKind.idle),
      (TeamJobStatus.unknown, DailyPlanKind.idle),
    ];
    for (final (status, kind) in cases) {
      test('${status.name} → ${kind.name}', () {
        final s = _summary('a', stage: TeamStage.review, lastEventAt: _at(30));
        // Önceki işin durumu türü etkilemez.
        final before = status == TeamJobStatus.running
            ? TeamJobStatus.queued
            : TeamJobStatus.running;
        final plan = _plan(
          [s],
          [
            _detail(s, [before, status], jobAt: _at(5)),
          ],
        );

        final item = plan.items.single;
        expect(item.kind, kind);
        expect(item.project, same(s));
        expect(item.stage, TeamStage.review);
        expect(item.sortTime, kind == DailyPlanKind.idle ? _at(30) : _at(5));
        expect(plan.truncated, 0);
      });
    }

    test('ayrıntıda iş yoksa idle', () {
      final s = _summary('a', lastEventAt: _at(30));
      final item = _plan([s], [_detail(s, const [])]).items.single;
      expect(item.kind, DailyPlanKind.idle);
      expect(item.sortTime, _at(30));
    });
  });

  group('ayrıntısız proje', () {
    test('idle; sıralama zamanı lastEventAt', () {
      final item = _plan([_summary('a', lastEventAt: _at(7))]).items.single;
      expect(item.kind, DailyPlanKind.idle);
      expect(item.sortTime, _at(7));
      expect(item.nextTitle, isNull);
    });

    test('lastEventAt yoksa createdAt', () {
      expect(_plan([_summary('a')]).items.single.sortTime, _created);
    });
  });

  group('sıra', () {
    test('önce koşan, sonra sıradaki, sonra ara an', () {
      final idle = _summary('a', lastEventAt: _at(1));
      final queued = _summary('b');
      final running = _summary('c');
      final plan = _plan(
        [idle, queued, running],
        [
          _detail(queued, [TeamJobStatus.queued], jobAt: _at(2)),
          _detail(running, [TeamJobStatus.running], jobAt: _at(50)),
        ],
      );
      expect(_ids(plan), ['c', 'b', 'a']);
    });

    test('iki sıradaki iş createdAt eski olan önce', () {
      final a = _summary('a');
      final b = _summary('b');
      final plan = _plan(
        [a, b],
        [
          _detail(a, [TeamJobStatus.queued], jobAt: _at(20)),
          _detail(b, [TeamJobStatus.queued], jobAt: _at(10)),
        ],
      );
      expect(_ids(plan), ['b', 'a']);
    });

    test('ara anda lastEventAt eski olan önce, yoksa createdAt', () {
      final plan = _plan([
        _summary('a', lastEventAt: _at(20)),
        _summary('b', lastEventAt: _at(10)),
        _summary('c'),
      ]);
      expect(_ids(plan), ['c', 'b', 'a']);
    });

    test('eşit zamanda proje kimliği artan, girdi sırasından bağımsız', () {
      final projects = [
        for (final id in ['c', 'a', 'b']) _summary(id, lastEventAt: _at(10)),
      ];
      expect(_ids(_plan(projects)), ['a', 'b', 'c']);
      expect(_ids(_plan(projects.reversed.toList())), ['a', 'b', 'c']);
    });
  });

  group('yol haritası', () {
    test('yoksa başlıklar ve sayılar null', () {
      final s = _summary('a');
      final item = _plan(
        [s],
        [
          _detail(s, [TeamJobStatus.running]),
        ],
      ).items.single;
      expect(item.currentTitle, isNull);
      expect(item.merged, isNull);
      expect(item.total, isNull);
      expect(item.nextTitle, isNull);
    });

    test('varsa süren madde ve sayılar; bekleyen yoksa sıradaki null', () {
      final s = _summary(
        'a',
        roadmap: const TeamRoadmap(
          total: 2,
          merged: 1,
          current: TeamRoadmapCurrent(
            seq: 2,
            title: 'Giriş',
            kind: TeamFeatureKind.feature,
          ),
        ),
      );
      final item = _plan(
        [s],
        [
          _detail(
            s,
            [TeamJobStatus.running],
            features: [
              _feature(1, 'İskelet', TeamFeatureState.merged),
              _feature(2, 'Giriş', TeamFeatureState.active),
            ],
          ),
        ],
      ).items.single;
      expect(item.currentTitle, 'Giriş');
      expect((item.merged, item.total), (1, 2));
      expect(item.nextTitle, isNull);
    });

    test('ilk bekleyen madde en küçük seq olandır', () {
      final s = _summary('a', roadmap: const TeamRoadmap(total: 3, merged: 0));
      final item = _plan(
        [s],
        [
          _detail(
            s,
            [TeamJobStatus.done],
            features: [
              _feature(4, 'Rapor', TeamFeatureState.pending),
              _feature(1, 'Çıkarılan', TeamFeatureState.dropped),
              _feature(3, 'Arama', TeamFeatureState.pending),
              _feature(2, 'Giriş', TeamFeatureState.active),
            ],
          ),
        ],
      ).items.single;
      expect(item.currentTitle, isNull);
      expect(item.nextTitle, 'Arama');
    });
  });

  group('sınır', () {
    for (final (count, shown, truncated) in [(5, 5, 0), (6, 5, 1), (8, 5, 3)]) {
      test('$count proje: $shown kalem, $truncated kesilen', () {
        final plan = _plan([
          // Girdi yeni → eski; kesilen en yeni olanlardır.
          for (var i = count; i >= 1; i--) _summary('p$i', lastEventAt: _at(i)),
        ]);
        expect(_ids(plan), [for (var i = 1; i <= shown; i++) 'p$i']);
        expect(plan.truncated, truncated);
      });
    }
  });

  group('plana girmeyenler', () {
    for (final phase in TeamPhase.values) {
      if (phase == TeamPhase.working) continue;
      test('${phase.name} evresi', () {
        final s = _summary('a', phase: phase);
        final plan = _plan(
          [s],
          [
            _detail(s, [TeamJobStatus.running]),
          ],
        );
        expect(plan.items, isEmpty);
        expect(plan.truncated, 0);
      });
    }

    test('arşivli working proje', () {
      final s = _summary('a', archivedAt: _at(1));
      final plan = _plan(
        [s],
        [
          _detail(s, [TeamJobStatus.running]),
        ],
      );
      expect(plan.items, isEmpty);
      expect(plan.truncated, 0);
    });

    test('aynı proje iki kez gelirse tek kalem', () {
      final plan = _plan([_summary('a'), _summary('a')]);
      expect(_ids(plan), ['a']);
      expect(plan.truncated, 0);
    });

    test('boş girdi boş plan', () {
      final plan = _plan(const []);
      expect(plan.items, isEmpty);
      expect(plan.truncated, 0);
    });
  });
}
