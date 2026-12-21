import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/decision_queue.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';

final _now = DateTime.utc(2026, 12, 21, 12);
final _created = DateTime.utc(2026, 12, 1);

DateTime _at(int minute) => DateTime.utc(2026, 12, 21, 10, minute);

TeamProjectSummary _summary(
  String id, {
  TeamPhase phase = TeamPhase.awaitingDecision,
  TeamStage stage = TeamStage.scope,
  String? gate,
  DateTime? lastEventAt,
  DateTime? archivedAt,
}) => TeamProjectSummary(
  id: id,
  name: 'Proje $id',
  idea: 'fikir',
  createdAt: _created,
  phase: phase,
  stage: stage,
  gate: gate,
  lastEventAt: lastEventAt,
  archivedAt: archivedAt,
);

TeamProject _detail(TeamProjectSummary s, List<TeamJob> jobs, {String? gate}) =>
    TeamProject(
      id: s.id,
      name: s.name,
      idea: s.idea,
      createdAt: s.createdAt,
      phase: s.phase,
      stage: s.stage,
      gate: gate ?? s.gate,
      lastEventAt: s.lastEventAt,
      archivedAt: s.archivedAt,
      jobs: jobs,
    );

TeamJob _job(
  String projectId,
  TeamStage stage,
  TeamJobStatus status, {
  required DateTime updatedAt,
  int? featureSeq,
  TeamQuality? quality,
  String? error,
}) => TeamJob(
  id: '$projectId-${stage.name}',
  projectId: projectId,
  stage: stage,
  status: status,
  createdAt: _created,
  updatedAt: updatedAt,
  featureSeq: featureSeq,
  quality: quality,
  error: error,
);

/// Ayrıntılı bir kapı projesi: son işi [stage] aşamasında kapıda.
(TeamProjectSummary, TeamProject) _gate(
  String id,
  String gate,
  TeamStage stage, {
  required DateTime updatedAt,
  int? featureSeq,
  TeamQuality? quality,
}) {
  final s = _summary(id, stage: stage, gate: gate);
  return (
    s,
    _detail(s, [
      _job(
        id,
        stage,
        TeamJobStatus.waitingGate,
        updatedAt: updatedAt,
        featureSeq: featureSeq,
        quality: quality,
      ),
    ]),
  );
}

/// Ayrıntılı bir düşen proje: son işi [status] durumunda.
(TeamProjectSummary, TeamProject) _fallen(
  String id,
  TeamJobStatus status, {
  required DateTime updatedAt,
  String? error,
}) {
  final s = _summary(id, phase: TeamPhase.failed, stage: TeamStage.develop);
  return (
    s,
    _detail(s, [
      _job(id, TeamStage.develop, status, updatedAt: updatedAt, error: error),
    ]),
  );
}

List<DecisionQueueItem> _queue(
  List<(TeamProjectSummary, TeamProject?)> entries,
) => decisionQueue(
  [for (final (s, _) in entries) s],
  {for (final (s, d) in entries) s.id: ?d},
  _now,
);

void main() {
  group('decisionQueue türler (K1–K6)', () {
    final cases = <(String, (TeamProjectSummary, TeamProject), DecisionKind)>[
      (
        'K1 kapsam kapısı scope olur',
        _gate('a', 'kapsam', TeamStage.scope, updatedAt: _at(1)),
        DecisionKind.scope,
      ),
      (
        'K2 plan kapısı plan olur',
        _gate('a', 'plan', TeamStage.plan, updatedAt: _at(1)),
        DecisionKind.plan,
      ),
      (
        'K3 maddesiz birleştirme kapısı (quality null) merge olur',
        _gate('a', 'birlestirme', TeamStage.review, updatedAt: _at(1)),
        DecisionKind.merge,
      ),
      (
        'K4 maddeli incelemede eşik geçmedi: quality olur',
        _gate(
          'a',
          'birlestirme',
          TeamStage.review,
          updatedAt: _at(1),
          featureSeq: 1,
          quality: const TeamQuality(passed: false, issues: ['test eksik']),
        ),
        DecisionKind.quality,
      ),
      (
        'K5 düşen iş failed olur',
        _fallen('a', TeamJobStatus.failed, updatedAt: _at(1)),
        DecisionKind.failed,
      ),
      (
        'K6 durdurulan iş cancelled olur',
        _fallen('a', TeamJobStatus.cancelled, updatedAt: _at(1)),
        DecisionKind.cancelled,
      ),
    ];
    for (final (name, entry, kind) in cases) {
      test(name, () {
        final q = _queue([entry]);
        expect(q, hasLength(1));
        expect(q.single.kind, kind);
        expect(q.single.project.id, 'a');
        expect(q.single.waitingSince, _at(1));
      });
    }

    test('K4: ilk kalite nedeni taşınır', () {
      final q = _queue([
        _gate(
          'a',
          'birlestirme',
          TeamStage.review,
          updatedAt: _at(1),
          featureSeq: 2,
          quality: const TeamQuality(
            passed: false,
            issues: ['kapsam dışı dosya', 'test eksik'],
          ),
        ),
      ]);
      expect(q.single.qualityReason, 'kapsam dışı dosya');
      expect(q.single.errorLine, isNull);
    });

    test('K4: neden listesi boşsa neden null', () {
      final q = _queue([
        _gate(
          'a',
          'birlestirme',
          TeamStage.review,
          updatedAt: _at(1),
          featureSeq: 2,
          quality: const TeamQuality(passed: false),
        ),
      ]);
      expect(q.single.kind, DecisionKind.quality);
      expect(q.single.qualityReason, isNull);
    });

    test('K3: quality null ise merge, neden null', () {
      final q = _queue([
        _gate(
          'a',
          'birlestirme',
          TeamStage.review,
          updatedAt: _at(1),
          featureSeq: 1,
        ),
      ]);
      expect(q.single.kind, DecisionKind.merge);
      expect(q.single.qualityReason, isNull);
    });

    test('K5: çok satırlı hatadan yalnız ilk satır', () {
      final q = _queue([
        _fallen(
          'a',
          TeamJobStatus.failed,
          updatedAt: _at(1),
          error: 'Süre aşıldı\r\nayrıntı satırı\nüçüncü satır',
        ),
      ]);
      expect(q.single.errorLine, 'Süre aşıldı');
      expect(q.single.qualityReason, isNull);
    });

    test('K5: hata yoksa satır null', () {
      final q = _queue([_fallen('a', TeamJobStatus.failed, updatedAt: _at(1))]);
      expect(q.single.errorLine, isNull);
    });
  });

  group('decisionQueue sıra', () {
    test('iki kapı kalemi bekleme süresine göre: eski önce', () {
      final q = _queue([
        _gate('yeni', 'plan', TeamStage.plan, updatedAt: _at(30)),
        _gate('eski', 'kapsam', TeamStage.scope, updatedAt: _at(5)),
      ]);
      expect(q.map((i) => i.project.id), ['eski', 'yeni']);
    });

    test('kapı kalemi düşen kalemin önünde (düşen daha eski olsa da)', () {
      final q = _queue([
        _fallen('dusen', TeamJobStatus.failed, updatedAt: _at(1)),
        _fallen('durdu', TeamJobStatus.cancelled, updatedAt: _at(2)),
        _gate('kapi', 'kapsam', TeamStage.scope, updatedAt: _at(50)),
      ]);
      expect(q.map((i) => i.project.id), ['kapi', 'dusen', 'durdu']);
    });

    test('eşit zamanda proje kimliği artan', () {
      final q = _queue([
        _gate('c', 'plan', TeamStage.plan, updatedAt: _at(1)),
        _gate('a', 'kapsam', TeamStage.scope, updatedAt: _at(1)),
        _gate('b', 'birlestirme', TeamStage.review, updatedAt: _at(1)),
      ]);
      expect(q.map((i) => i.project.id), ['a', 'b', 'c']);
    });

    test('aynı girdi aynı sırayı verir (girdi sırasından bağımsız)', () {
      final entries = [
        _fallen('f', TeamJobStatus.failed, updatedAt: _at(3)),
        _gate('g1', 'plan', TeamStage.plan, updatedAt: _at(9)),
        _gate('g2', 'kapsam', TeamStage.scope, updatedAt: _at(4)),
      ];
      final ids = _queue(entries).map((i) => i.project.id).toList();
      final reversed = _queue(entries.reversed.toList())
          .map((i) => i.project.id)
          .toList();
      expect(ids, ['g2', 'g1', 'f']);
      expect(reversed, ids);
    });
  });

  group('decisionQueue ayrıntısız kalem', () {
    final cases = <(String, TeamProjectSummary, DecisionKind)>[
      (
        'kapsam kapısı',
        _summary('a', gate: 'kapsam', lastEventAt: _at(7)),
        DecisionKind.scope,
      ),
      (
        'plan kapısı',
        _summary('a', stage: TeamStage.plan, gate: 'plan', lastEventAt: _at(7)),
        DecisionKind.plan,
      ),
      (
        'birleştirme kapısı merge olur (quality ayrımı yapılamaz)',
        _summary(
          'a',
          stage: TeamStage.review,
          gate: 'birlestirme',
          lastEventAt: _at(7),
        ),
        DecisionKind.merge,
      ),
      (
        'düşen proje failed olur',
        _summary(
          'a',
          phase: TeamPhase.failed,
          stage: TeamStage.develop,
          lastEventAt: _at(7),
        ),
        DecisionKind.failed,
      ),
    ];
    for (final (name, summary, kind) in cases) {
      test(name, () {
        final q = decisionQueue([summary], const {}, _now);
        expect(q, hasLength(1));
        expect(q.single.kind, kind);
        expect(q.single.waitingSince, _at(7));
        expect(q.single.qualityReason, isNull);
        expect(q.single.errorLine, isNull);
      });
    }

    test('lastEventAt yoksa bekleme başlangıcı createdAt', () {
      final q = decisionQueue(
        [
          _summary('a', gate: 'kapsam'),
          _summary('b', phase: TeamPhase.failed, stage: TeamStage.develop),
        ],
        const {},
        _now,
      );
      expect(q.map((i) => i.waitingSince), [_created, _created]);
    });
  });

  group('decisionQueue negatif', () {
    test('quality.passed == true olan inceleme işi quality üretmez', () {
      final q = _queue([
        _gate(
          'a',
          'birlestirme',
          TeamStage.review,
          updatedAt: _at(1),
          featureSeq: 1,
          quality: const TeamQuality(passed: true, issues: ['not']),
        ),
      ]);
      expect(q.single.kind, DecisionKind.merge);
      expect(q.single.qualityReason, isNull);
    });

    test('arşivli awaitingDecision proje kuyrukta yok', () {
      final s = _summary('a', gate: 'kapsam', archivedAt: _at(2));
      final d = _detail(s, [
        _job(
          'a',
          TeamStage.scope,
          TeamJobStatus.waitingGate,
          updatedAt: _at(1),
        ),
      ]);
      expect(decisionQueue([s], {'a': d}, _now), isEmpty);
      expect(decisionQueue([s], const {}, _now), isEmpty);
    });

    test('arşivli failed proje kuyrukta yok', () {
      final s = _summary(
        'a',
        phase: TeamPhase.failed,
        stage: TeamStage.develop,
        archivedAt: _at(2),
      );
      expect(decisionQueue([s], const {}, _now), isEmpty);
    });

    for (final phase in [
      TeamPhase.working,
      TeamPhase.merged,
      TeamPhase.stopped,
      TeamPhase.unknown,
    ]) {
      test('${phase.name} evresi kuyruğa girmez', () {
        final s = _summary('a', phase: phase, gate: 'kapsam');
        final d = _detail(s, [
          _job(
            'a',
            TeamStage.scope,
            TeamJobStatus.waitingGate,
            updatedAt: _at(1),
          ),
        ]);
        expect(decisionQueue([s], {'a': d}, _now), isEmpty);
      });
    }

    test('boş girdi boş liste döner', () {
      expect(decisionQueue(const [], const {}, _now), isEmpty);
    });

    test('proje başına en çok bir kalem', () {
      final s = _summary('a', stage: TeamStage.review, gate: 'birlestirme');
      final d = _detail(s, [
        _job('a', TeamStage.develop, TeamJobStatus.failed, updatedAt: _at(1)),
        _job(
          'a',
          TeamStage.review,
          TeamJobStatus.waitingGate,
          updatedAt: _at(2),
        ),
      ]);
      final q = decisionQueue([s, s], {'a': d}, _now);
      expect(q, hasLength(1));
      expect(q.single.kind, DecisionKind.merge);
    });
  });
}
