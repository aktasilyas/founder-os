import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_notice.dart';

final t0 = DateTime.utc(2026, 12, 1, 12);
final now = DateTime.utc(2026, 12, 10, 12);
final running = DateTime.utc(2026, 12, 20);
final overdue = DateTime.utc(2026, 12, 9);

/// Bir hipotez, varsa deneyi ve kararı.
typedef Row = ({
  Hypothesis hypothesis,
  Experiment? experiment,
  Decision? decision,
});

Hypothesis hyp(String id, {DateTime? createdAt}) => Hypothesis(
  id: id,
  ideaId: 'i1',
  kind: HypothesisKind.problem,
  statement: 'Kurucular ödeme yapar',
  createdAt: createdAt ?? t0,
);

/// [value] doluysa sonuç yazılmıştır; [emptyResult] sonuç anı dolu, değeri
/// boş kaydı kurar.
Row row(
  String id, {
  bool tested = true,
  double? value,
  bool emptyResult = false,
  ResultSource? source = ResultSource.real,
  Direction direction = Direction.higherIsBetter,
  DateTime? deadline,
  DateTime? createdAt,
  Decision? decision,
}) {
  final resulted = value != null || emptyResult;
  final higher = direction == Direction.higherIsBetter;
  return (
    hypothesis: hyp('h-$id', createdAt: tested ? t0 : createdAt),
    experiment: !tested
        ? null
        : Experiment(
            id: 'x-$id',
            hypothesisId: 'h-$id',
            method: 'Beş görüşme',
            metric: 'ödeme isteyen görüşme',
            unit: 'kişi',
            direction: direction,
            successValue: higher ? 3 : 1,
            stopValue: higher ? 1 : 3,
            deadline: deadline ?? running,
            createdAt: createdAt ?? t0,
            resultValue: value,
            resultSource: resulted ? source : null,
            resultRef: resulted ? 'görüşme notu' : null,
            resultRecordedAt: resulted ? t0 : null,
          ),
    decision: decision,
  );
}

ExperimentDecision decided(String experimentId, Decision decision) =>
    ExperimentDecision(
      id: 'd-$experimentId',
      experimentId: experimentId,
      decision: decision,
      rationale: 'gerekçe',
      decidedAt: t0,
    );

ExperimentNotice noticeOf(List<Row> rows, {DateTime? at}) => experimentNotice(
  hypotheses: [for (final r in rows) r.hypothesis],
  experimentsByHypothesis: {
    for (final r in rows)
      if (r.experiment case final e?) r.hypothesis.id: [e],
  },
  decisionByExperiment: {
    for (final r in rows)
      if ((r.experiment, r.decision) case (final e?, final d?))
        e.id: decided(e.id, d),
  },
  now: at ?? now,
);

RecordNotice top(List<Row> rows, {DateTime? at}) =>
    noticeOf(rows, at: at) as RecordNotice;

/// Sıra tablosu, 1'den 11'e. Her kaydın kimliği sıra numarasıdır.
final ranked = <(String, NoticeKind, Row)>[
  (
    'karar Bırak',
    NoticeKind.stopped,
    row('01', value: 0, decision: Decision.stop),
  ),
  ('bırakma eşiğinde', NoticeKind.failed, row('02', value: 1)),
  ('arada', NoticeKind.inconclusive, row('03', value: 2)),
  ('süre geçti', NoticeKind.overdue, row('04', deadline: overdue)),
  (
    'başarı, kaynak gerçek değil',
    NoticeKind.unverifiedSuccess,
    row('05', value: 3, source: ResultSource.synthetic),
  ),
  (
    'karar Riskle ilerle',
    NoticeKind.riskAccepted,
    row('06', decision: Decision.riskProceed),
  ),
  ('deneyi yok', NoticeKind.untested, row('07', tested: false)),
  ('sürüyor', NoticeKind.running, row('08')),
  ('başarı, kaynak gerçek', NoticeKind.succeeded, row('09', value: 3)),
  (
    'karar Pivot',
    NoticeKind.pivoted,
    row('10', value: 2, decision: Decision.pivot),
  ),
  (
    'karar Devam',
    NoticeKind.continued,
    row('11', value: 3, decision: Decision.go),
  ),
];

void main() {
  group('sıra tablosu', () {
    test('on bir tür tablodaki sıradadır', () {
      expect([for (final (_, kind, _) in ranked) kind], NoticeKind.values);
    });

    for (final (i, (name, kind, r)) in ranked.indexed) {
      test('${i + 1}. sıra: $name', () {
        final n = top([r]);
        expect(n.kind, kind);
        expect(n.hypothesis, same(r.hypothesis));
        expect(n.experiment, same(r.experiment));
        expect(n.remaining, 0);
      });
    }

    for (var i = 0; i + 1 < ranked.length; i++) {
      test('${i + 1}. sıra ${i + 2}. sıranın önündedir', () {
        final (_, kind, first) = ranked[i];
        final (_, _, second) = ranked[i + 1];
        for (final rows in [
          [first, second],
          [second, first],
        ]) {
          final n = top(rows);
          expect(n.kind, kind);
          expect(n.hypothesis.id, first.hypothesis.id);
          expect(n.remaining, 1);
        }
      });
    }

    test('hipotez yoksa deney yapılmadı', () {
      expect(noticeOf(const []), isA<NoHypothesisNotice>());
    });

    test('değeri boş sonuç arada sayılır, süresi geçse de', () {
      for (final deadline in [running, overdue]) {
        final n = top([row('a', emptyResult: true, deadline: deadline)]);
        expect(n.kind, NoticeKind.inconclusive);
      }
    });
  });

  group('düşük değer iyiyken', () {
    for (final (value, kind) in [
      (3.0, NoticeKind.failed),
      (2.0, NoticeKind.inconclusive),
      (1.0, NoticeKind.succeeded),
    ]) {
      test('$value: ${kind.name}', () {
        final r = row('a', value: value, direction: Direction.lowerIsBetter);
        expect(top([r]).kind, kind);
      });
    }
  });

  group('süre sınırı', () {
    final r = row('a', deadline: DateTime.utc(2026, 12, 10));
    test('son günün son anında sürüyor', () {
      final at = DateTime.utc(2026, 12, 10, 23, 59, 59, 999);
      expect(top([r], at: at).kind, NoticeKind.running);
    });
    test('ertesi UTC gününde süre geçti', () {
      final at = DateTime.utc(2026, 12, 11);
      expect(top([r], at: at).kind, NoticeKind.overdue);
    });
  });

  group('aynı sırada', () {
    final later = t0.add(const Duration(milliseconds: 1));
    for (final tested in [true, false]) {
      final name = tested ? 'deney' : 'deneysiz hipotez';
      test('$name: yeni olan öndedir', () {
        final older = row('z', tested: tested);
        final newer = row('a', tested: tested, createdAt: later);
        expect(top([older, newer]).hypothesis.id, 'h-a');
        expect(top([newer, older]).hypothesis.id, 'h-a');
      });
      test('$name: an eşitse büyük kimlik öndedir', () {
        final a = row('a', tested: tested);
        final b = row('b', tested: tested);
        expect(top([a, b]).hypothesis.id, 'h-b');
        expect(top([b, a]).hypothesis.id, 'h-b');
      });
    }

    test('deney kaydında hipotezin değil deneyin anı geçerlidir', () {
      final a = row('a', createdAt: later);
      final b = row('b');
      final n = top([
        a,
        (
          hypothesis: hyp('h-b', createdAt: later.add(const Duration(days: 1))),
          experiment: b.experiment,
          decision: null,
        ),
      ]);
      expect(n.experiment!.id, 'x-a');
    });
  });

  test('bütün kayıtlar birlikteyken girdi sırası sonucu değiştirmez', () {
    final rows = [for (final (_, _, r) in ranked) r];
    for (var i = 0; i < rows.length; i++) {
      final rotated = [...rows.skip(i), ...rows.take(i)];
      for (final input in [rotated, rotated.reversed.toList()]) {
        final n = top(input);
        expect(n.kind, NoticeKind.stopped);
        expect(n.experiment!.id, 'x-01');
        expect(n.remaining, 10);
      }
    }
  });

  group('bir hipotezde birden çok deney', () {
    final good = row('good', value: 3).experiment!;
    final bad = row('bad', value: 0).experiment!;

    RecordNotice pick(List<Experiment> experiments) => experimentNotice(
      hypotheses: [hyp('h1'), hyp('h2')],
      experimentsByHypothesis: {'h1': experiments, 'h2': const []},
      decisionByExperiment: const {},
      now: now,
    ) as RecordNotice;

    test('iki deney ve deneysiz hipotez: iki kayıt kalır', () {
      expect(pick([good, bad]).remaining, 2);
    });

    test('başarılı deney başarısızı gizlemez', () {
      for (final experiments in [
        [good, bad],
        [bad, good],
      ]) {
        final n = pick(experiments);
        expect(n.kind, NoticeKind.failed);
        expect(n.experiment, same(bad));
        expect(n.hypothesis.id, 'h1');
      }
    });
  });

  test('gerçek olmayan başarı doğrulanmış sayılmaz', () {
    for (final source in [ResultSource.synthetic, ResultSource.unknown, null]) {
      final n = top([row('a', value: 3, source: source)]);
      expect(n.kind, NoticeKind.unverifiedSuccess, reason: '$source');
    }
  });

  test('karar varsa sonuç ve süre sırayı değiştirmez', () {
    const kinds = {
      Decision.stop: NoticeKind.stopped,
      Decision.riskProceed: NoticeKind.riskAccepted,
      Decision.pivot: NoticeKind.pivoted,
      Decision.go: NoticeKind.continued,
    };
    expect(kinds.keys, unorderedEquals(Decision.values));
    for (final MapEntry(key: decision, value: kind) in kinds.entries) {
      for (final value in [null, 0.0, 2.0, 3.0]) {
        for (final deadline in [running, overdue]) {
          final n = top([
            row('a', value: value, deadline: deadline, decision: decision),
          ]);
          expect(n.kind, kind, reason: '$decision $value $deadline');
        }
      }
    }
  });

  test('riskle ilerlenen deneyin başarısız sonucu okunur', () {
    for (final (value, failed) in [
      (null, false),
      (0.0, true),
      (2.0, false),
      (3.0, false),
    ]) {
      final n = top([row('a', value: value, decision: Decision.riskProceed)]);
      expect(n.kind, NoticeKind.riskAccepted);
      expect(n.resultFailed, failed, reason: '$value');
    }
  });

  test('deneyi olan hipotez ayrıca denenmemiş kayıt eklemez', () {
    final n = top([row('a', value: 3, decision: Decision.go)]);
    expect(n.kind, NoticeKind.continued);
    expect(n.remaining, 0);
  });
}
