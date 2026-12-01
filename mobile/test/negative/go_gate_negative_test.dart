// BETA-B3: GO kapısının bağımsız negatif test paketi.
// Plan: docs/superpowers/plans/2026-12-01-beta-b3-negatif-test.md (matris
// N1–N13, P1). "İki katman" vakaları aynı girdiyle hem depo (`decide`) hem
// ham SQL (normal uygulama bağlantısı) yolunda koşar; her redde anlık
// görüntü (karar, olay, fikir, deney, kanıt) önce ve sonra aynıdır.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';

import 'go_gate_fixture.dart';

const _rationale = 'Sentetik gerekçe';

final Matcher _gateRepo = isA<DecisionGateError>().having(
  (e) => e.decision,
  'decision',
  Decision.go,
);
final Matcher _gateSql = sqlError(['decision go gate']);

/// Yol kuralı (plan): iki katmanlı her GO vakası ham SQL'de iki fiille koşar.
const _sqlVerbs = ['INSERT', 'INSERT OR REPLACE'];

void main() {
  late GoGateFixture f;

  setUp(() async => f = await GoGateFixture.open());
  tearDown(() => f.close());

  Future<ExperimentDecision> repoGo(
    String experimentId, {
    String? ev = 'ev1',
  }) => f.repo.decide(
    experimentId: experimentId,
    decision: Decision.go,
    rationale: _rationale,
    evidenceId: ev,
  );

  /// İki katman: aynı girdiyle önce depo, sonra ham SQL; ikisi de reddeder
  /// ve anlık görüntü değişmez.
  Future<void> goRejectedBoth(
    String experimentId, {
    String? ev = 'ev1',
    Matcher? repo,
    Matcher? sql,
  }) async {
    await f.rejects(() => repoGo(experimentId, ev: ev), repo ?? _gateRepo);
    for (final verb in _sqlVerbs) {
      await f.rejects(
        () => f.sqlDecision(
          experimentId: experimentId,
          evidenceId: ev,
          verb: verb,
        ),
        sql ?? _gateSql,
      );
    }
    expect(await f.decisionCount(), 0);
  }

  // --- P1: pozitif kontrol ------------------------------------------------------

  group('P1 pozitif kontrol', () {
    test(
      'depo: go yazılır, tek experiment.decided olayı, fikir aynı',
      () async {
        final e = await f.baseGo();
        final before = await f.snapshot();
        final d = await repoGo(e.id);
        expect(
          (d.decision, d.evidenceId, d.experimentId),
          (Decision.go, 'ev1', e.id),
        );
        final after = await f.snapshot();
        expect(after['ideas'], before['ideas']);
        expect(after['decisions'], before['decisions']);
        expect(after['experiments'], before['experiments']);
        expect(after['experiment_decisions'], hasLength(1));
        final newEvents = after['events']!
            .skip(before['events']!.length)
            .toList();
        expect(newEvents, hasLength(1));
        expect(newEvents.single['type'], 'experiment.decided');
        expect(newEvents.single['idea_id'], 'i1');
        expect(jsonDecode(newEvents.single['payload']! as String), {
          'experimentId': e.id,
          'decision': 'go',
        });
      },
    );

    for (final verb in _sqlVerbs) {
      test('ham SQL $verb: go yazılır, fikir ve olaylar aynı', () async {
        final e = await f.baseGo();
        final before = await f.snapshot();
        await f.sqlDecision(experimentId: e.id, verb: verb);
        final after = await f.snapshot();
        expect(after['ideas'], before['ideas']);
        expect(after['events'], before['events']);
        expect(after['experiment_decisions']!.single['decision'], 'go');
      });
    }
  });

  // --- N1 -----------------------------------------------------------------------

  test('N1 sonuç yazılmamış deney: go reddi (iki katman)', () async {
    await f.insertIdea('i1');
    await f.insertEvidence('ev1');
    final e = await f.addExperiment();
    f.clock.advance(const Duration(hours: 1));
    await goRejectedBoth(
      e.id,
      sql: sqlError(['decision needs result', 'decision go gate']),
    );
  });

  // --- N2 -----------------------------------------------------------------------

  group('N2 evidence_id yok ya da var olmayan', () {
    test('evidence_id boş: depo ArgumentError, SQL CHECK', () async {
      final e = await f.baseGo();
      await f.rejects(() => repoGo(e.id, ev: null), isA<ArgumentError>());
      for (final verb in _sqlVerbs) {
        await f.rejects(
          () => f.sqlDecision(experimentId: e.id, evidenceId: null, verb: verb),
          sqlError(['experiment_decisions_evidence', 'decision go gate']),
        );
      }
      expect(await f.decisionCount(), 0);
    });

    test('var olmayan kimlik: go reddi (kapı ya da FK)', () async {
      final e = await f.baseGo();
      await goRejectedBoth(
        e.id,
        ev: 'yok',
        sql: sqlError(['decision go gate', 'FOREIGN KEY']),
      );
    });
  });

  // --- N3 -----------------------------------------------------------------------

  group('N3 kanıt başka fikrin ya da başka sahibin', () {
    test('aynı sahibin başka fikri', () async {
      final e = await f.baseGo();
      await f.insertIdea('i3');
      await f.insertEvidence('ev3', ideaId: 'i3');
      await goRejectedBoth(e.id, ev: 'ev3');
    });

    test('başka sahibin fikri', () async {
      final e = await f.baseGo();
      await f.insertIdea('i2', owner: other);
      await f.insertEvidence('evO', owner: other, ideaId: 'i2');
      await goRejectedBoth(e.id, ev: 'evO');
    });

    test('aynı fikre başka sahibin yazdığı kanıt', () async {
      final e = await f.baseGo();
      await f.insertEvidence('evX', owner: other);
      await goRejectedBoth(e.id, ev: 'evX');
    });

    test('başka sahip local deneye karar veremez', () async {
      final e = await f.baseGo();
      await f.rejects(
        () => f.otherRepo.decide(
          experimentId: e.id,
          decision: Decision.go,
          rationale: _rationale,
          evidenceId: 'ev1',
        ),
        isA<NotFoundError>(),
      );
      for (final verb in _sqlVerbs) {
        await f.rejects(
          () => f.sqlDecision(experimentId: e.id, owner: other, verb: verb),
          sqlError(['decision owner chain', 'decision go gate']),
        );
      }
    });
  });

  // --- N4 -----------------------------------------------------------------------

  group('N4 nitelikli olmayan kanıt', () {
    test('brief kanıtı', () async {
      final e = await f.baseGo();
      await f.insertBriefSuggestion('s1');
      await f.insertEvidence('evB', kind: 'brief', briefSuggestionId: 's1');
      await goRejectedBoth(e.id, ev: 'evB');
    });

    test('contradicts kanıtı', () async {
      final e = await f.baseGo();
      await f.insertEvidence('evC', polarity: 'contradicts');
      await goRejectedBoth(e.id, ev: 'evC');
    });

    test('weak kanıt', () async {
      final e = await f.baseGo();
      await f.insertEvidence('evW', strength: 'weak');
      await goRejectedBoth(e.id, ev: 'evW');
    });

    test('karardan sonra gözlenmiş kanıt', () async {
      final e = await f.baseGo();
      await f.insertEvidence(
        'evF',
        observedAt: f.clock.now().add(const Duration(minutes: 1)),
      );
      await goRejectedBoth(e.id, ev: 'evF');
    });
  });

  // --- N5 -----------------------------------------------------------------------

  group('N5a kaynak synthetic ya da unknown (ref ve kanıt var)', () {
    for (final source in [ResultSource.synthetic, ResultSource.unknown]) {
      test('${source.json}: go reddi', () async {
        final e = await f.baseGo(source: source);
        await goRejectedBoth(e.id);
      });
    }
  });

  group('N5b real etiketi tek başına yetmez', () {
    test(
      'ref\'siz real yazılamaz (B1 katmanı); sonuçsuz deneye go yok',
      () async {
        await f.insertIdea('i1');
        await f.insertEvidence('ev1');
        final e = await f.addExperiment();
        f.clock.advance(const Duration(hours: 1));
        await f.rejects(
          () => f.db.customStatement(
            'UPDATE experiments SET result_value = 5.0, result_source = ?, '
            'result_ref = NULL, result_recorded_at = ? WHERE id = ?',
            ['real', f.nowMs, e.id],
          ),
          sqlError(['experiments_result_real_ref']),
        );
        await f.rejects(
          () => f.repo.recordResult(
            experimentId: e.id,
            value: 5,
            source: ResultSource.real,
          ),
          isA<ValidationError>().having(
            (v) => v.field,
            'field',
            IdeaField.resultRef,
          ),
        );
        await goRejectedBoth(
          e.id,
          sql: sqlError(['decision needs result', 'decision go gate']),
        );
      },
    );

    test('kanıtsız real: go reddi', () async {
      final e = await f.baseGo(withEvidence: false);
      await goRejectedBoth(
        e.id,
        sql: sqlError(['decision go gate', 'FOREIGN KEY']),
      );
      await f.rejects(() => repoGo(e.id, ev: null), isA<ArgumentError>());
      for (final verb in _sqlVerbs) {
        await f.rejects(
          () => f.sqlDecision(experimentId: e.id, evidenceId: null, verb: verb),
          sqlError(['experiment_decisions_evidence', 'decision go gate']),
        );
      }
    });
  });

  // --- N6, N7 -------------------------------------------------------------------

  group('N6 başarı eşiği karşılanmıyor', () {
    // higher_is_better: başarı 3, durdurma 1; lower_is_better: başarı 1,
    // durdurma 3.
    final cases = {
      Direction.higherIsBetter: [2.0, 1.0, 0.0],
      Direction.lowerIsBetter: [2.0, 3.0, 4.0],
    };
    for (final MapEntry(key: dir, value: values) in cases.entries) {
      for (final v in values) {
        test('${dir.json} değer $v: go reddi', () async {
          final e = await f.baseGo(direction: dir, value: v);
          await goRejectedBoth(e.id);
        });
      }
    }
  });

  group('N7 eşiğe tam eşit değer go kabul (>= / <=)', () {
    final cases = {Direction.higherIsBetter: 3.0, Direction.lowerIsBetter: 1.0};
    for (final MapEntry(key: dir, value: v) in cases.entries) {
      test('${dir.json} değer $v: depo', () async {
        final e = await f.baseGo(direction: dir, value: v);
        expect((await repoGo(e.id)).decision, Decision.go);
      });
      for (final verb in _sqlVerbs) {
        test('${dir.json} değer $v: ham SQL $verb', () async {
          final e = await f.baseGo(direction: dir, value: v);
          await f.sqlDecision(experimentId: e.id, verb: verb);
          expect(await f.decisionCount(), 1);
        });
      }
    }
  });

  // --- N8 -----------------------------------------------------------------------

  group('N8 eşik ve yön değişmez (yalnız ham SQL)', () {
    const cols =
        'id, owner_id, hypothesis_id, method, metric, unit, direction, '
        'success_value, stop_value, deadline, result_value, result_source, '
        'result_ref, result_recorded_at, created_at';
    // Her değişiklik eşik sırası CHECK'ini korur: yalnız değişmezlik reddeder.
    const changes = {
      'success_value': {'success_value': '2.0'},
      'stop_value': {'stop_value': '0.0'},
      'direction': {
        'direction': "'lower_is_better'",
        'success_value': '1.0',
        'stop_value': '3.0',
      },
    };
    const sqlImmutable = [
      'experiment result is written once',
      'experiments are immutable',
    ];

    String select(Map<String, String> change) =>
        cols.split(', ').map((c) => change[c] ?? c).join(', ');

    List<(String, Future<void> Function(String id))> verbs(
      Map<String, String> change,
    ) {
      final set = change.entries.map((c) => '${c.key} = ${c.value}').join(', ');
      return [
        (
          'UPDATE',
          (id) => f.db.customStatement(
            'UPDATE experiments SET $set WHERE id = ?',
            [id],
          ),
        ),
        (
          'UPDATE OR REPLACE',
          (id) => f.db.customStatement(
            'UPDATE OR REPLACE experiments SET $set WHERE id = ?',
            [id],
          ),
        ),
        (
          'INSERT OR REPLACE',
          (id) => f.db.customStatement(
            'INSERT OR REPLACE INTO experiments ($cols) '
            'SELECT ${select(change)} FROM experiments WHERE id = ?',
            [id],
          ),
        ),
      ];
    }

    // Durumlar: oluşturulmuş (sonuçsuz), sonuçlanmış (ara değer 2: eşik
    // gevşetilirse GO'ya dönerdi) ve kararlı (risk_proceed).
    final states = <String, Future<String> Function()>{
      'oluşturulduktan sonra': () async {
        await f.insertIdea('i1');
        await f.insertEvidence('ev1');
        return (await f.addExperiment()).id;
      },
      'sonuçlandıktan sonra': () async => (await f.baseGo(value: 2)).id,
      'karardan sonra': () async {
        final e = await f.baseGo(value: 2);
        await f.repo.decide(
          experimentId: e.id,
          decision: Decision.riskProceed,
          rationale: _rationale,
        );
        return e.id;
      },
    };

    for (final MapEntry(key: state, value: arrange) in states.entries) {
      for (final MapEntry(key: name, value: change) in changes.entries) {
        for (final (verb, run) in verbs(change)) {
          test('$state $name: $verb reddi', () async {
            final id = await arrange();
            await f.rejects(() => run(id), sqlError(sqlImmutable));
          });
        }
      }
    }

    test(
      'sonuç yazarken eşiği aynı UPDATE ile değiştirmek reddedilir',
      () async {
        await f.insertIdea('i1');
        await f.insertEvidence('ev1');
        final e = await f.addExperiment();
        f.clock.advance(const Duration(hours: 1));
        await f.rejects(
          () => f.db.customStatement(
            'UPDATE experiments SET result_value = 2.0, result_source = ?, '
            'result_ref = ?, result_recorded_at = ?, success_value = 2.0 '
            'WHERE id = ?',
            ['real', 'sentetik-olcum-1', f.nowMs, e.id],
          ),
          sqlError(sqlImmutable),
        );
      },
    );

    test(
      'eşik değiştirme denemesinden sonra ara değerle go yine reddedilir',
      () async {
        final e = await f.baseGo(value: 2);
        await f.rejects(
          () => f.db.customStatement(
            'UPDATE experiments SET success_value = 2.0 WHERE id = ?',
            [e.id],
          ),
          sqlError(sqlImmutable),
        );
        await goRejectedBoth(e.id);
      },
    );
  });

  // --- N9 -----------------------------------------------------------------------

  group('N9 elle risk kaydı GO sayılmaz', () {
    test(
      'kayıt yazılır, fikir aynı, sonradan go yazılamaz, GO okunmaz',
      () async {
        final e = await f.baseGo(value: 2);
        final before = await f.snapshot();
        final d = await f.repo.decide(
          experimentId: e.id,
          decision: Decision.riskProceed,
          rationale: _rationale,
        );
        expect((d.decision, d.evidenceId), (Decision.riskProceed, null));
        final after = await f.snapshot();
        expect(after['ideas'], before['ideas']);
        expect(after['decisions'], before['decisions']);
        expect(
          await f.db
              .customSelect(
                "SELECT count(*) AS n FROM experiment_decisions WHERE decision = 'go'",
              )
              .getSingle()
              .then((r) => r.read<int>('n')),
          0,
        );

        // Aynı deneye go: deney başına tek karar.
        await f.rejects(
          () => repoGo(e.id),
          isA<ExperimentStateError>().having(
            (s) => s.conflict,
            'conflict',
            ExperimentConflict.decided,
          ),
        );
        for (final verb in _sqlVerbs) {
          await f.rejects(
            () => f.sqlDecision(experimentId: e.id, id: 'sql-d2', verb: verb),
            sqlError(['one decision per experiment', 'decision go gate']),
          );
        }

        // Okuma yolları onu GO olarak vermez.
        expect(
          (await f.repo.watchDecision(e.id).first)?.decision,
          Decision.riskProceed,
        );
        final container = ProviderContainer(
          overrides: [experimentRepositoryProvider.overrideWithValue(f.repo)],
        );
        addTearDown(container.dispose);
        final sub = container.listen(
          experimentDecisionProvider(e.id),
          (_, _) {},
        );
        addTearDown(sub.close);
        final read = await container.read(
          experimentDecisionProvider(e.id).future,
        );
        expect(read?.decision, isNot(Decision.go));
        expect(read?.decision, Decision.riskProceed);
      },
    );

    test('sonuçsuz deneyde de risk kaydı fikri değiştirmez', () async {
      await f.insertIdea('i1');
      final e = await f.addExperiment();
      final before = await f.snapshot();
      await f.repo.decide(
        experimentId: e.id,
        decision: Decision.riskProceed,
        rationale: _rationale,
      );
      expect((await f.snapshot())['ideas'], before['ideas']);
    });
  });

  // --- N10 ----------------------------------------------------------------------

  group('N10a aynı deneye ikinci karar (farklı kimlik)', () {
    late String expId;
    setUp(() async {
      expId = (await f.baseGo()).id;
      await repoGo(expId);
    });

    test('depo: go ve öteki kararlar reddedilir', () async {
      final decided = isA<ExperimentStateError>().having(
        (s) => s.conflict,
        'conflict',
        ExperimentConflict.decided,
      );
      await f.rejects(() => repoGo(expId), decided);
      await f.rejects(
        () => f.repo.decide(
          experimentId: expId,
          decision: Decision.stop,
          rationale: _rationale,
        ),
        decided,
      );
    });

    for (final verb in ['INSERT', 'INSERT OR REPLACE', 'INSERT OR IGNORE']) {
      for (final decision in ['go', 'stop']) {
        test('SQL $verb $decision reddi', () async {
          await f.rejects(
            () => f.sqlDecision(
              experimentId: expId,
              id: 'sql-d2',
              decision: decision,
              evidenceId: decision == 'go' ? 'ev1' : null,
              verb: verb,
            ),
            sqlError(['one decision per experiment']),
          );
          expect(await f.decisionCount(), 1);
        });
      }
    }
  });

  group('N10b karar değişmez (yalnız ham SQL)', () {
    late String expId;
    late String decisionId;
    late String exp2;
    setUp(() async {
      expId = (await f.baseGo()).id;
      decisionId = (await repoGo(expId)).id;
      // Kararsız ikinci deney: aynı kimlikle yeniden yazımı tek-karar
      // tetikleyicisinden ayırmak için.
      exp2 = (await f.addExperiment()).id;
      await f.recordResult(exp2, value: 5);
      f.clock.advance(const Duration(hours: 1));
    });

    for (final verb in ['INSERT', 'INSERT OR REPLACE']) {
      test('aynı kimlikle $verb reddi', () async {
        await f.rejects(
          () => f.sqlDecision(experimentId: exp2, id: decisionId, verb: verb),
          sqlError(['experiment decisions are immutable']),
        );
      });
    }

    for (final set in [
      "rationale = 'Değişti'",
      "decision = 'stop', evidence_id = NULL",
      'decided_at = decided_at + 1',
      "experiment_id = 'baska'",
    ]) {
      for (final verb in ['UPDATE', 'UPDATE OR REPLACE']) {
        test('$verb SET $set reddi', () async {
          await f.rejects(
            () => f.db.customStatement(
              '$verb experiment_decisions SET $set WHERE id = ?',
              [decisionId],
            ),
            sqlError(['experiment decisions are immutable']),
          );
        });
      }
    }

    test('stop kararını go\'ya çevirmek reddedilir', () async {
      final d = await f.repo.decide(
        experimentId: exp2,
        decision: Decision.stop,
        rationale: _rationale,
      );
      await f.rejects(
        () => f.db.customStatement(
          "UPDATE experiment_decisions SET decision = 'go', evidence_id = 'ev1' "
          'WHERE id = ?',
          [d.id],
        ),
        sqlError(['experiment decisions are immutable']),
      );
    });

    test('DELETE reddi', () async {
      await f.rejects(
        () => f.db.customStatement(
          'DELETE FROM experiment_decisions WHERE id = ?',
          [decisionId],
        ),
        sqlError(['experiment decisions are immutable']),
      );
    });
  });

  // --- N11 ----------------------------------------------------------------------

  group('N11 gerekçe kapıyı aşmaz', () {
    final validation = isA<ValidationError>().having(
      (v) => v.field,
      'field',
      IdeaField.rationale,
    );

    test('501 karakter: depo ValidationError, SQL CHECK', () async {
      final e = await f.baseGo();
      final long = 'a' * (decisionRationaleMaxLength + 1);
      await f.rejects(
        () => f.repo.decide(
          experimentId: e.id,
          decision: Decision.go,
          rationale: long,
          evidenceId: 'ev1',
        ),
        validation,
      );
      for (final verb in _sqlVerbs) {
        await f.rejects(
          () => f.sqlDecision(experimentId: e.id, rationale: long, verb: verb),
          sqlError(['experiment_decisions_rationale_len']),
        );
      }
      expect(await f.decisionCount(), 0);
    });

    test('kırpılmamış ve boş gerekçe: SQL CHECK', () async {
      final e = await f.baseGo();
      for (final r in [' Gerekçe ', '', '   ']) {
        for (final verb in _sqlVerbs) {
          await f.rejects(
            () => f.sqlDecision(experimentId: e.id, rationale: r, verb: verb),
            sqlError(['experiment_decisions_rationale_len']),
          );
        }
      }
    });

    // Denetim karakteri yasağı alan katmanındadır; SQL CHECK yalnız uzunluk ve
    // kırpma (B1 biçimi, #192 mimar notu). SQL'de beklenen red değildir.
    test('denetim karakteri: depo ValidationError', () async {
      final e = await f.baseGo();
      await f.rejects(
        () => f.repo.decide(
          experimentId: e.id,
          decision: Decision.go,
          rationale: 'Gerekçe\u0007zil',
          evidenceId: 'ev1',
        ),
        validation,
      );
    });
  });

  // --- N12 ----------------------------------------------------------------------

  group('N12 fikir artık go değil', () {
    for (final status in [
      IdeaStatus.pool,
      IdeaStatus.noGo,
      IdeaStatus.parked,
    ]) {
      test('${status.dbValue}: go reddi (iki katman)', () async {
        final e = await f.baseGo();
        await f.setIdeaStatus('i1', status);
        await goRejectedBoth(
          e.id,
          repo: isA<HypothesisStateError>().having(
            (s) => s.status,
            'status',
            status,
          ),
        );
      });
    }
  });

  // --- N13 ----------------------------------------------------------------------

  group(
    'N13 karar anı deneyden ya da sonuç kaydından eski (yalnız ham SQL)',
    () {
      late String expId;
      late int createdMs;
      late int recordedMs;
      setUp(() async {
        // Kanıt erken gözlenmiş: yalnız zaman sırası reddetsin.
        await f.insertIdea('i1');
        await f.insertEvidence(
          'ev1',
          observedAt: t0.subtract(const Duration(days: 1)),
        );
        final e = await f.addExperiment();
        final r = await f.recordResult(e.id, value: 5);
        f.clock.advance(const Duration(hours: 1));
        expId = e.id;
        createdMs = e.createdAt.millisecondsSinceEpoch;
        recordedMs = r.resultRecordedAt!.millisecondsSinceEpoch;
      });

      test('go, decided_at < created_at', () async {
        await f.rejects(
          () => f.sqlDecision(experimentId: expId, decidedAtMs: createdMs - 1),
          sqlError(['decision time order']),
        );
      });

      test('go, created_at <= decided_at < result_recorded_at', () async {
        await f.rejects(
          () => f.sqlDecision(experimentId: expId, decidedAtMs: recordedMs - 1),
          sqlError(['decision time order']),
        );
      });

      test('stop, decided_at < created_at', () async {
        await f.rejects(
          () => f.sqlDecision(
            experimentId: expId,
            decision: 'stop',
            evidenceId: null,
            decidedAtMs: createdMs - 1,
          ),
          sqlError(['decision time order']),
        );
      });

      test(
        'sınır kontrolü: decided_at = result_recorded_at go kabul',
        () async {
          await f.sqlDecision(experimentId: expId, decidedAtMs: recordedMs);
          expect(await f.decisionCount(), 1);
        },
      );
    },
  );
}
