import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/experiments/drift_experiment_repository.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../../support/fixed_clock.dart';
import '../../support/test_database.dart';

const local = AppDatabase.localUserId;
const other = 'other';

// BETA-B2: ExperimentRepository.decide ve watchDecision.
void main() {
  final t0 = DateTime.utc(2026, 12, 1, 12);
  final ms0 = t0.millisecondsSinceEpoch;
  final nextWeek = DateTime.utc(2026, 12, 8);
  late FixedClock clock;
  late AppDatabase db;
  late DriftExperimentRepository repo;
  late DriftExperimentRepository otherRepo;
  late Hypothesis h;
  late Experiment x;

  DriftExperimentRepository repoFor(String userId, String prefix) {
    var n = 0;
    return DriftExperimentRepository(
      db,
      userId: userId,
      clock: clock,
      newId: () => '$prefix${++n}',
    );
  }

  Future<void> insertGoIdea(String id, {String owner = local}) =>
      db.customStatement(
        'INSERT INTO ideas (id, owner_id, title, importance, status, '
        'created_at, pooled_at, research_started_at, decided_at) '
        "VALUES (?, ?, 'Fikir', 2, 'go', ?, ?, ?, ?)",
        [id, owner, ms0, ms0, ms0, ms0],
      );

  Future<void> insertEvidence(
    String id, {
    String owner = local,
    String ideaId = 'i1',
    String polarity = 'supports',
    String strength = 'medium',
  }) => db.customStatement(
    'INSERT INTO idea_evidence (id, owner_id, idea_id, kind, polarity, '
    'strength, claim, source_ref, observed_at, dedupe_key, created_at) '
    "VALUES (?, ?, ?, 'manual', ?, ?, 'iddia', 'görüşme 1', ?, ?, ?)",
    [id, owner, ideaId, polarity, strength, ms0, id, ms0],
  );

  Future<List<EventRow>> events() => db.select(db.events).get();

  Future<Map<String, List<Map<String, Object?>>>> snapshot() async => {
    for (final (t, order) in [
      ('ideas', 'rowid'),
      ('hypotheses', 'id'),
      ('experiments', 'id'),
      ('experiment_decisions', 'id'),
      ('events', 'rowid'),
    ])
      t: [
        for (final r
            in await db.customSelect('SELECT * FROM $t ORDER BY $order').get())
          r.data,
      ],
  };

  /// Çağrı [matcher] ile düşer; sıfır yazım ve sıfır olay.
  Future<void> rejects(Future<Object?> Function() run, Matcher matcher) async {
    final before = await snapshot();
    await expectLater(run(), throwsA(matcher));
    expect(await snapshot(), before);
  }

  Future<Experiment> addExp(DriftExperimentRepository r, String hypothesisId) =>
      r.addExperiment(
        hypothesisId: hypothesisId,
        method: 'Beş görüşme',
        metric: 'ödeme isteyen görüşme',
        unit: 'kişi',
        direction: Direction.higherIsBetter,
        successValue: 3,
        stopValue: 1,
        deadline: nextWeek,
      );

  Future<void> result({
    double value = 3,
    ResultSource source = ResultSource.real,
    String? ref = 'görüşme notları',
  }) async {
    clock.advance(const Duration(days: 1));
    await repo.recordResult(
      experimentId: x.id,
      value: value,
      source: source,
      ref: source == ResultSource.real ? ref : null,
    );
    clock.advance(const Duration(days: 1));
  }

  Future<ExperimentDecision> decide(
    Decision d, {
    String experimentId = '',
    String rationale = '  Eşik tuttu  ',
    String? evidenceId,
    HypothesisKind? pivotKind,
    String? pivotStatement,
    DriftExperimentRepository? by,
  }) => (by ?? repo).decide(
    experimentId: experimentId.isEmpty ? x.id : experimentId,
    decision: d,
    rationale: rationale,
    evidenceId: evidenceId,
    pivotKind: pivotKind,
    pivotStatement: pivotStatement,
  );

  setUp(() async {
    clock = FixedClock(t0);
    db = memoryDatabase(clock);
    repo = repoFor(local, 'l');
    otherRepo = repoFor(other, 'o');
    await db.customStatement(
      'INSERT INTO users (id, name, created_at) VALUES (?, ?, ?)',
      [other, '', ms0],
    );
    await insertGoIdea('i1');
    await insertGoIdea('i2', owner: other);
    await insertGoIdea('i3');
    h = await repo.addHypothesis(
      ideaId: 'i1',
      kind: HypothesisKind.willingnessToPay,
      statement: 'Kurucular aylık öder',
    );
    x = await addExp(repo, h.id);
  });
  tearDown(() => db.close());

  group('meşru yol', () {
    test('go: gerçek sonuç ve uygun kanıt; olay aynı işlemde', () async {
      await insertEvidence('ev');
      await result();
      final at = clock.now();
      final d = await decide(Decision.go, evidenceId: 'ev');
      expect(
        (
          d.experimentId,
          d.decision,
          d.rationale,
          d.evidenceId,
          d.pivotHypothesisId,
          d.decidedAt,
        ),
        (x.id, Decision.go, 'Eşik tuttu', 'ev', null, at),
      );
      final e = (await events()).last;
      expect(
        (e.type, e.actor, e.ideaId, e.ownerId, e.createdAt),
        ('experiment.decided', 'user', 'i1', local, at),
      );
      expect(jsonDecode(e.payload), {'experimentId': x.id, 'decision': 'go'});
      // Fikrin durumu değişmez.
      final idea = await (db.select(
        db.ideas,
      )..where((i) => i.id.equals('i1'))).getSingle();
      expect(idea.status, 'go');
    });

    test('pivot: yeni hipotez ve karar tek işlemde, iki olay', () async {
      await result(value: 2, source: ResultSource.synthetic);
      final before = (await events()).length;
      final d = await decide(
        Decision.pivot,
        pivotKind: HypothesisKind.price,
        pivotStatement: '  Aylık 20 dolar öder  ',
      );
      final hs = await repo.watchHypotheses('i1').first;
      expect(hs.map((x) => (x.id, x.kind, x.statement)), [
        (h.id, HypothesisKind.willingnessToPay, 'Kurucular aylık öder'),
        (d.pivotHypothesisId, HypothesisKind.price, 'Aylık 20 dolar öder'),
      ]);
      expect((d.decision, d.evidenceId), (Decision.pivot, null));
      final added = (await events()).skip(before).toList();
      expect(added.map((e) => e.type), [
        'hypothesis.added',
        'experiment.decided',
      ]);
      expect(added.map((e) => e.createdAt).toSet(), {d.decidedAt});
      expect(jsonDecode(added.first.payload), {
        'hypothesisId': d.pivotHypothesisId,
        'kind': 'price',
      });
      expect(jsonDecode(added.last.payload), {
        'experimentId': x.id,
        'decision': 'pivot',
      });
    });

    test('stop: sonuçsuz, süresi geçmiş deneyde', () async {
      clock.advance(const Duration(days: 8));
      final d = await decide(Decision.stop);
      expect(d.decision, Decision.stop);
    });

    test('stop: sonuçlu deneyde', () async {
      await result(value: 1);
      expect((await decide(Decision.stop)).decision, Decision.stop);
    });

    test('risk_proceed: sonuçsuz, süre içinde; GO sayılmaz', () async {
      final d = await decide(Decision.riskProceed);
      expect((d.decision, d.evidenceId), (Decision.riskProceed, null));
      expect(jsonDecode((await events()).last.payload), {
        'experimentId': x.id,
        'decision': 'risk_proceed',
      });
    });

    test('watchDecision: önce null, sonra karar; başka sahip görmez', () async {
      expect(await repo.watchDecision(x.id).first, isNull);
      final d = await decide(Decision.riskProceed);
      final seen = await repo.watchDecision(x.id).first;
      expect((seen?.id, seen?.decision), (d.id, Decision.riskProceed));
      expect(await otherRepo.watchDecision(x.id).first, isNull);
    });
  });

  group('hatalarda sıfır yazım ve sıfır olay', () {
    test('olmayan ve başka sahibin deneyi: NotFoundError', () async {
      await rejects(
        () => decide(Decision.riskProceed, experimentId: 'yok'),
        isA<NotFoundError>(),
      );
      await rejects(
        () => decide(Decision.riskProceed, by: otherRepo),
        isA<NotFoundError>().having((e) => e.ideaId, 'id', x.id),
      );
    });

    test('fikir artık go değil: HypothesisStateError', () async {
      await db.customStatement(
        "UPDATE ideas SET status = 'pool', decided_at = NULL WHERE id = 'i1'",
      );
      await rejects(
        () => decide(Decision.riskProceed),
        isA<HypothesisStateError>().having(
          (e) => e.status,
          'status',
          IdeaStatus.pool,
        ),
      );
    });

    test('ikinci karar: ExperimentStateError (decided)', () async {
      await decide(Decision.riskProceed);
      await rejects(
        () => decide(Decision.riskProceed, rationale: 'başka'),
        isA<ExperimentStateError>().having(
          (e) => e.conflict,
          'conflict',
          ExperimentConflict.decided,
        ),
      );
    });

    final gates = <(String, Future<void> Function(), Decision, String?)>[
      (
        'go: sentetik sonuç',
        () => result(source: ResultSource.synthetic),
        Decision.go,
        'ev',
      ),
      ('go: eşik altı', () => result(value: 2.5), Decision.go, 'ev'),
      ('go: sonuçsuz', () async {}, Decision.go, 'ev'),
      ('go: başka fikrin kanıtı', result, Decision.go, 'ev-i3'),
      ('go: başka sahibin kanıtı', result, Decision.go, 'ev-other'),
      ('go: zayıf kanıt', result, Decision.go, 'ev-weak'),
      ('go: çelişen kanıt', result, Decision.go, 'ev-contra'),
      ('go: olmayan kanıt', result, Decision.go, 'yok'),
      ('pivot: sonuçsuz', () async {}, Decision.pivot, null),
      ('stop: sonuçsuz, süre içinde', () async {}, Decision.stop, null),
    ];
    for (final (name, prepare, d, ev) in gates) {
      test('$name: DecisionGateError', () async {
        await insertEvidence('ev');
        await insertEvidence('ev-i3', ideaId: 'i3');
        await insertEvidence('ev-other', owner: other, ideaId: 'i2');
        await insertEvidence('ev-weak', strength: 'weak');
        await insertEvidence('ev-contra', polarity: 'contradicts');
        await prepare();
        await rejects(
          () => decide(
            d,
            evidenceId: ev,
            pivotKind: d == Decision.pivot ? HypothesisKind.icp : null,
            pivotStatement: d == Decision.pivot ? 'Yeni' : null,
          ),
          isA<DecisionGateError>()
              .having((e) => e.decision, 'decision', d)
              .having((e) => e.experimentId, 'experimentId', x.id),
        );
      });
    }

    test('geçersiz gerekçe ve pivot cümlesi: ValidationError', () async {
      await result();
      for (final r in ['', '   ', 'a' * 501, 'a\u0001']) {
        await rejects(
          () => decide(Decision.stop, rationale: r),
          isA<ValidationError>().having(
            (e) => e.field,
            'field',
            IdeaField.rationale,
          ),
        );
      }
      await rejects(
        () => decide(
          Decision.pivot,
          pivotKind: HypothesisKind.icp,
          pivotStatement: 'a' * 281,
        ),
        isA<ValidationError>().having(
          (e) => e.field,
          'field',
          IdeaField.statement,
        ),
      );
    });

    test('kararla uyuşmayan girdi: ArgumentError', () async {
      await insertEvidence('ev');
      await result();
      for (final run in <Future<Object?> Function()>[
        () => decide(Decision.go),
        () => decide(Decision.stop, evidenceId: 'ev'),
        () => decide(Decision.pivot, pivotKind: HypothesisKind.icp),
        () => decide(Decision.pivot, pivotStatement: 'Yeni'),
        () => decide(
          Decision.stop,
          pivotKind: HypothesisKind.icp,
          pivotStatement: 'Yeni',
        ),
      ]) {
        await rejects(run, isA<ArgumentError>());
      }
    });
  });

  group('olay yazılamazsa işlem geri alınır', () {
    for (final (decision, failing) in [
      (Decision.go, 'experiment.decided'),
      (Decision.pivot, 'experiment.decided'),
      (Decision.pivot, 'hypothesis.added'),
      (Decision.riskProceed, 'experiment.decided'),
    ]) {
      test('${decision.json}: $failing', () async {
        await insertEvidence('ev');
        await result();
        await db.customStatement(
          'CREATE TEMP TRIGGER fail_event BEFORE INSERT ON events '
          "WHEN NEW.type = '$failing' "
          "BEGIN SELECT RAISE(ABORT, 'test: olay yazılamadı'); END",
        );
        await rejects(
          () => decide(
            decision,
            evidenceId: decision == Decision.go ? 'ev' : null,
            pivotKind: decision == Decision.pivot ? HypothesisKind.icp : null,
            pivotStatement: decision == Decision.pivot ? 'Yeni' : null,
          ),
          predicate<Object>((e) => '$e'.contains('olay yazılamadı')),
        );
        expect(await repo.watchDecision(x.id).first, isNull);
      });
    }
  });
}
