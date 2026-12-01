import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/experiments/drift_experiment_repository.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../../support/fixed_clock.dart';
import '../../support/test_database.dart';

const local = AppDatabase.localUserId;
const other = 'other';

void main() {
  final t0 = DateTime.utc(2026, 12, 1, 12);
  final ms0 = t0.millisecondsSinceEpoch;
  final nextWeek = DateTime.utc(2026, 12, 8);
  late FixedClock clock;
  late AppDatabase db;
  late DriftExperimentRepository repo;
  late DriftExperimentRepository otherRepo;

  DriftExperimentRepository repoFor(String userId, String prefix) {
    var n = 0;
    return DriftExperimentRepository(
      db,
      userId: userId,
      clock: clock,
      newId: () => '$prefix${++n}',
    );
  }

  /// Fikri doğrudan yazar; `go`, `no_go`, `parked` karar zamanı,
  /// `researching` başlangıç zamanı taşır.
  Future<void> insertIdea(
    String id, {
    String owner = local,
    IdeaStatus status = IdeaStatus.go,
  }) => db.customStatement(
    'INSERT INTO ideas (id, owner_id, title, importance, status, created_at, '
    'pooled_at, research_started_at, decided_at) '
    'VALUES (?, ?, ?, 2, ?, ?, ?, ?, ?)',
    [
      id,
      owner,
      'Fikir $id',
      status.dbValue,
      ms0,
      ms0,
      status == IdeaStatus.pool ? null : ms0,
      switch (status) {
        IdeaStatus.go || IdeaStatus.noGo || IdeaStatus.parked => ms0,
        _ => null,
      },
    ],
  );

  /// Fikri yeniden açar (go → pool); B1 kayıtları silinmez.
  Future<void> reopen(String id) => db.customStatement(
    "UPDATE ideas SET status = 'pool', decided_at = NULL WHERE id = ?",
    [id],
  );

  Future<List<EventRow>> events() => db.select(db.events).get();

  Future<Map<String, List<Map<String, Object?>>>> snapshot() async => {
    for (final t in ['hypotheses', 'experiments', 'events'])
      t: [
        for (final r
            in await db
                .customSelect(
                  // B1 tabloları WITHOUT ROWID (R1): kimliğe göre sıra.
                  'SELECT * FROM $t ORDER BY ${t == 'events' ? 'rowid' : 'id'}',
                )
                .get())
          r.data,
      ],
  };

  /// Çağrı [matcher] ile düşer; sıfır yazım ve sıfır olay.
  Future<void> rejects(Future<Object?> Function() run, Matcher matcher) async {
    final before = await snapshot();
    await expectLater(run(), throwsA(matcher));
    expect(await snapshot(), before);
  }

  Future<Hypothesis> addHyp(
    DriftExperimentRepository r, [
    String ideaId = 'i1',
  ]) => r.addHypothesis(
    ideaId: ideaId,
    kind: HypothesisKind.willingnessToPay,
    statement: '  Kurucular aylık öder  ',
  );

  Future<Experiment> addExp(
    DriftExperimentRepository r,
    String hypothesisId, {
    Direction direction = Direction.higherIsBetter,
    double success = 3,
    double stop = 1,
    DateTime? deadline,
  }) => r.addExperiment(
    hypothesisId: hypothesisId,
    method: 'Beş görüşme',
    metric: 'ödeme isteyen görüşme',
    unit: 'kişi',
    direction: direction,
    successValue: success,
    stopValue: stop,
    deadline: deadline ?? nextWeek,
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
    await insertIdea('i1');
    await insertIdea('i2', owner: other);
  });
  tearDown(() => db.close());

  group('addHypothesis', () {
    test('go fikre ekler; kırpılmış cümle, olay aynı işlemde', () async {
      final h = await addHyp(repo);
      expect(
        (h.id, h.ideaId, h.kind, h.statement, h.createdAt),
        (
          'l1',
          'i1',
          HypothesisKind.willingnessToPay,
          'Kurucular aylık öder',
          t0,
        ),
      );
      final e = (await events()).single;
      expect(
        (e.type, e.actor, e.ideaId, e.ownerId),
        ('hypothesis.added', 'user', 'i1', local),
      );
      expect(jsonDecode(e.payload), {
        'hypothesisId': 'l1',
        'kind': 'willingness_to_pay',
      });
    });

    for (final status in [
      IdeaStatus.pool,
      IdeaStatus.researching,
      IdeaStatus.noGo,
      IdeaStatus.parked,
    ]) {
      test('${status.dbValue} fikirde reddedilir', () async {
        await insertIdea('s', status: status);
        await rejects(
          () => addHyp(repo, 's'),
          isA<HypothesisStateError>()
              .having((e) => e.ideaId, 'ideaId', 's')
              .having((e) => e.status, 'status', status),
        );
      });
    }

    test('yok ve başka sahibin fikri: NotFoundError', () async {
      await rejects(() => addHyp(repo, 'yok'), isA<NotFoundError>());
      await rejects(
        () => addHyp(repo, 'i2'),
        isA<NotFoundError>().having((e) => e.ideaId, 'id', 'i2'),
      );
    });

    test('geçersiz cümle: ValidationError', () async {
      await rejects(
        () => repo.addHypothesis(
          ideaId: 'i1',
          kind: HypothesisKind.icp,
          statement: 'a' * 281,
        ),
        isA<ValidationError>().having(
          (e) => e.field,
          'field',
          IdeaField.statement,
        ),
      );
    });
  });

  group('addExperiment', () {
    late Hypothesis h;
    setUp(() async {
      h = await addHyp(repo);
    });

    test('ekler; eşikler ve son gün aynen, olay aynı işlemde', () async {
      clock.advance(const Duration(hours: 1));
      final x = await addExp(
        repo,
        h.id,
        direction: Direction.lowerIsBetter,
        success: 10,
        stop: 25.5,
      );
      expect(
        (
          x.hypothesisId,
          x.direction,
          x.successValue,
          x.stopValue,
          x.deadline,
          x.createdAt,
          x.hasResult,
        ),
        (
          h.id,
          Direction.lowerIsBetter,
          10.0,
          25.5,
          nextWeek,
          t0.add(const Duration(hours: 1)),
          false,
        ),
      );
      expect(experimentState(x, clock.now()), ExperimentState.running);
      final e = (await events()).last;
      expect((e.type, e.actor, e.ideaId), ('experiment.added', 'user', 'i1'));
      expect(jsonDecode(e.payload), {
        'experimentId': x.id,
        'hypothesisId': h.id,
      });
    });

    test('yok ve başka sahibin hipotezi: NotFoundError', () async {
      final theirs = await addHyp(otherRepo, 'i2');
      await rejects(() => addExp(repo, 'yok'), isA<NotFoundError>());
      await rejects(
        () => addExp(repo, theirs.id),
        isA<NotFoundError>().having((e) => e.ideaId, 'id', theirs.id),
      );
    });

    test('geçersiz alanlar: ValidationError', () async {
      final cases = <(IdeaField, Future<Object?> Function())>[
        (IdeaField.stopValue, () => addExp(repo, h.id, success: 2, stop: 2)),
        (
          IdeaField.stopValue,
          () => addExp(
            repo,
            h.id,
            direction: Direction.lowerIsBetter,
            success: 2,
            stop: 1,
          ),
        ),
        (IdeaField.successValue, () => addExp(repo, h.id, success: double.nan)),
        (
          IdeaField.deadline,
          () => addExp(repo, h.id, deadline: DateTime.utc(2026, 11, 30)),
        ),
        (
          IdeaField.unit,
          () => repo.addExperiment(
            hypothesisId: h.id,
            method: 'm',
            metric: 'k',
            unit: 'a' * 41,
            direction: Direction.higherIsBetter,
            successValue: 2,
            stopValue: 1,
            deadline: nextWeek,
          ),
        ),
      ];
      for (final (field, run) in cases) {
        await rejects(
          run,
          isA<ValidationError>().having((e) => e.field, 'field', field),
        );
      }
    });
  });

  group('recordResult', () {
    late Experiment x;
    setUp(() async {
      x = await addExp(repo, (await addHyp(repo)).id);
      clock.advance(const Duration(days: 2));
    });

    test('bir kez yazılır; olay aynı işlemde', () async {
      final r = await repo.recordResult(
        experimentId: x.id,
        value: 4,
        source: ResultSource.real,
        ref: ' görüşme notları 1-5 ',
      );
      expect(
        (r.resultValue, r.resultSource, r.resultRef, r.resultRecordedAt),
        (4.0, ResultSource.real, 'görüşme notları 1-5', clock.now()),
      );
      expect(experimentState(r, clock.now()), ExperimentState.resulted);
      // Kilitli alanlar aynı.
      expect(
        (r.successValue, r.stopValue, r.deadline, r.createdAt),
        (x.successValue, x.stopValue, x.deadline, x.createdAt),
      );
      final e = (await events()).last;
      expect(
        (e.type, e.actor, e.ideaId),
        ('experiment.result_recorded', 'user', 'i1'),
      );
      expect(jsonDecode(e.payload), {'experimentId': x.id, 'source': 'real'});

      await rejects(
        () => repo.recordResult(
          experimentId: x.id,
          value: 9,
          source: ResultSource.synthetic,
        ),
        isA<ExperimentStateError>().having((e) => e.experimentId, 'id', x.id),
      );
    });

    test('synthetic ve unknown kaynaksız yazılır', () async {
      final y = await addExp(repo, x.hypothesisId);
      final a = await repo.recordResult(
        experimentId: x.id,
        value: 0,
        source: ResultSource.synthetic,
      );
      final b = await repo.recordResult(
        experimentId: y.id,
        value: -1.5,
        source: ResultSource.unknown,
      );
      expect((a.resultRef, b.resultRef), (null, null));
      expect(
        (a.resultSource, b.resultSource),
        (ResultSource.synthetic, ResultSource.unknown),
      );
    });

    test('yok ve başka sahibin deneyi: NotFoundError', () async {
      final theirs = await addExp(
        otherRepo,
        (await addHyp(otherRepo, 'i2')).id,
      );
      await rejects(
        () => repo.recordResult(
          experimentId: 'yok',
          value: 1,
          source: ResultSource.synthetic,
        ),
        isA<NotFoundError>(),
      );
      await rejects(
        () => repo.recordResult(
          experimentId: theirs.id,
          value: 1,
          source: ResultSource.synthetic,
        ),
        isA<NotFoundError>().having((e) => e.ideaId, 'id', theirs.id),
      );
    });

    test('geçersiz sonuç: ValidationError', () async {
      for (final (field, run) in <(IdeaField, Future<Object?> Function())>[
        (
          IdeaField.resultRef,
          () => repo.recordResult(
            experimentId: x.id,
            value: 1,
            source: ResultSource.real,
          ),
        ),
        (
          IdeaField.resultValue,
          () => repo.recordResult(
            experimentId: x.id,
            value: double.nan,
            source: ResultSource.synthetic,
          ),
        ),
        (
          IdeaField.resultValue,
          () => repo.recordResult(
            experimentId: x.id,
            value: double.infinity,
            source: ResultSource.synthetic,
          ),
        ),
        (
          IdeaField.resultRef,
          () => repo.recordResult(
            experimentId: x.id,
            value: 1,
            source: ResultSource.synthetic,
            ref: 'a' * 501,
          ),
        ),
      ]) {
        await rejects(
          run,
          isA<ValidationError>().having((e) => e.field, 'field', field),
        );
      }
    });

    test('saat deneyden önceyse: ValidationError, yazım yok', () async {
      final back = FixedClock(t0.subtract(const Duration(minutes: 1)));
      final early = DriftExperimentRepository(db, userId: local, clock: back);
      await rejects(
        () => early.recordResult(
          experimentId: x.id,
          value: 1,
          source: ResultSource.synthetic,
        ),
        isA<ValidationError>().having(
          (e) => e.field,
          'field',
          IdeaField.resultRecordedAt,
        ),
      );
    });
  });

  group('fikir go olmaktan çıkarsa', () {
    test(
      'yeni hipotez, deney ve sonuç reddedilir; eski kayıtlar okunur',
      () async {
        final h = await addHyp(repo);
        final x = await addExp(repo, h.id);
        await reopen('i1');

        final stateError = isA<HypothesisStateError>()
            .having((e) => e.ideaId, 'ideaId', 'i1')
            .having((e) => e.status, 'status', IdeaStatus.pool);
        await rejects(() => addHyp(repo), stateError);
        await rejects(() => addExp(repo, h.id), stateError);
        await rejects(
          () => repo.recordResult(
            experimentId: x.id,
            value: 1,
            source: ResultSource.synthetic,
          ),
          stateError,
        );

        expect((await repo.watchHypotheses('i1').first).map((e) => e.id), [
          h.id,
        ]);
        final xs = await repo.watchExperiments(h.id).first;
        expect(xs.map((e) => (e.id, e.hasResult)), [(x.id, false)]);
      },
    );
  });

  group('okuma', () {
    test('yalnız aynı sahibin zinciri, kayıt sırasıyla', () async {
      final a = await addHyp(repo);
      clock.advance(const Duration(minutes: 1));
      final b = await repo.addHypothesis(
        ideaId: 'i1',
        kind: HypothesisKind.channel,
        statement: 'İkinci',
      );
      final theirs = await addHyp(otherRepo, 'i2');
      final theirX = await addExp(otherRepo, theirs.id);

      expect((await repo.watchHypotheses('i1').first).map((h) => h.id), [
        a.id,
        b.id,
      ]);
      expect(await repo.watchHypotheses('i2').first, isEmpty);
      expect(await repo.watchExperiments(theirs.id).first, isEmpty);
      expect(
        (await otherRepo.watchExperiments(theirs.id).first).single.id,
        theirX.id,
      );
    });

    test('akış yeni deneyde ve sonuçta yeni değer verir', () async {
      final h = await addHyp(repo);
      final seen = <List<(String, bool)>>[];
      final sub = repo
          .watchExperiments(h.id)
          .listen((xs) => seen.add([for (final x in xs) (x.id, x.hasResult)]));
      addTearDown(sub.cancel);
      await pumpEventQueue();
      final x = await addExp(repo, h.id);
      await pumpEventQueue();
      await repo.recordResult(
        experimentId: x.id,
        value: 1,
        source: ResultSource.synthetic,
      );
      await pumpEventQueue();
      expect(seen, [
        <(String, bool)>[],
        [(x.id, false)],
        [(x.id, true)],
      ]);
    });
  });

  group('olay yazılamazsa işlem geri alınır', () {
    for (final type in [
      'hypothesis.added',
      'experiment.added',
      'experiment.result_recorded',
    ]) {
      test(type, () async {
        final h = type == 'hypothesis.added' ? null : await addHyp(repo);
        final x = type == 'experiment.result_recorded'
            ? await addExp(repo, h!.id)
            : null;
        await db.customStatement(
          'CREATE TEMP TRIGGER fail_event BEFORE INSERT ON events '
          "WHEN NEW.type = '$type' "
          "BEGIN SELECT RAISE(ABORT, 'test: olay yazılamadı'); END",
        );
        Future<Object?> run() => switch (type) {
          'hypothesis.added' => addHyp(repo),
          'experiment.added' => addExp(repo, h!.id),
          _ => repo.recordResult(
            experimentId: x!.id,
            value: 1,
            source: ResultSource.synthetic,
          ),
        };
        await rejects(
          run,
          predicate<Object>((e) => '$e'.contains('olay yazılamadı')),
        );
        if (x != null) {
          final row = (await repo.watchExperiments(h!.id).first).single;
          expect(row.hasResult, isFalse);
        }
      });
    }
  });
}
