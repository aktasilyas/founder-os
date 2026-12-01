import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/common/text_rules.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';

final t0 = DateTime.utc(2026, 12, 1, 12);
final today = DateTime.utc(2026, 12, 1);

Matcher invalid(IdeaField field) =>
    throwsA(isA<ValidationError>().having((e) => e.field, 'field', field));

HypothesisDraft hyp({String statement = 'Kurucular ödeme yapar'}) =>
    HypothesisDraft(kind: HypothesisKind.problem, statement: statement);

ExperimentDraft exp({
  String method = 'Beş görüşme',
  String metric = 'ödeme isteyen görüşme',
  String unit = 'kişi',
  Direction direction = Direction.higherIsBetter,
  double success = 3,
  double stop = 1,
  DateTime? deadline,
}) => ExperimentDraft(
  method: method,
  metric: metric,
  unit: unit,
  direction: direction,
  successValue: success,
  stopValue: stop,
  deadline: deadline ?? today.add(const Duration(days: 7)),
);

ResultDraft res({
  double value = 2,
  ResultSource source = ResultSource.synthetic,
  String? ref,
}) => ResultDraft(value: value, source: source, ref: ref);

Experiment stored({
  DateTime? deadline,
  DateTime? recordedAt,
  ResultSource? source,
}) => Experiment(
  id: 'x1',
  hypothesisId: 'h1',
  method: 'm',
  metric: 'k',
  unit: 'u',
  direction: Direction.higherIsBetter,
  successValue: 3,
  stopValue: 1,
  deadline: deadline ?? today,
  createdAt: t0,
  resultValue: recordedAt == null ? null : 2,
  resultSource: recordedAt == null ? null : (source ?? ResultSource.real),
  resultRef: recordedAt == null ? null : 'görüşme notu',
  resultRecordedAt: recordedAt,
);

void main() {
  group('metin sınırları', () {
    final cases = <(String, IdeaField, int, Object Function(String))>[
      (
        'hipotez cümlesi',
        IdeaField.statement,
        280,
        (s) => hyp(statement: s).validated(),
      ),
      ('yöntem', IdeaField.method, 280, (s) => exp(method: s).validated(t0)),
      ('ölçüt', IdeaField.metric, 120, (s) => exp(metric: s).validated(t0)),
      ('birim', IdeaField.unit, 40, (s) => exp(unit: s).validated(t0)),
      (
        'sonuç kaynağı',
        IdeaField.resultRef,
        500,
        (s) => res(ref: s).validated(experimentCreatedAt: t0, recordedAt: t0),
      ),
    ];
    for (final (name, field, max, run) in cases) {
      test('$name: $max geçer, ${max + 1} reddedilir', () {
        expect(() => run('a' * max), returnsNormally);
        expect(() => run('a' * (max + 1)), throwsA(isA<ValidationError>()));
        expect(() => run('a' * (max + 1)), invalid(field));
      });
      test('$name: boş ve yalnız boşluk reddedilir', () {
        expect(() => run(''), invalid(field));
        expect(() => run('  \n '), invalid(field));
      });
      test('$name: sınır kırpılmış metne uygulanır', () {
        expect(() => run('  ${'a' * max}  '), returnsNormally);
      });
      test('$name: sınır kod noktasıyla sayılır', () {
        expect(() => run('ğ' * max), returnsNormally);
        expect(() => run('😀' * max), returnsNormally);
        expect(() => run('😀' * (max + 1)), invalid(field));
      });

      // NUL ve sekme, satır sonu, satır başı dışındaki C0 karakterleri.
      for (var c = 0; c < 0x20; c++) {
        final hex = c.toRadixString(16).padLeft(4, '0').toUpperCase();
        final ch = String.fromCharCode(c);
        final allowed = c == 0x09 || c == 0x0A || c == 0x0D;
        test('$name: U+$hex ${allowed ? 'geçer' : 'reddedilir'}', () {
          for (final text in ['ab${ch}cd', '${ch}abc', 'abc$ch']) {
            if (allowed) {
              expect(() => run(text), returnsNormally);
            } else {
              expect(() => run(text), invalid(field));
            }
          }
        });
      }
    }

    test('kırpılmış değer saklanır', () {
      expect(hyp(statement: '  cümle \n').validated().statement, 'cümle');
      final e = exp(method: ' y ', metric: ' k ', unit: ' % ').validated(t0);
      expect((e.method, e.metric, e.unit), ('y', 'k', '%'));
      expect(
        res(ref: ' not ')
            .validated(experimentCreatedAt: t0, recordedAt: t0)
            .ref,
        'not',
      );
    });
  });

  test('hasControlChar A2 kuralıyla aynı', () {
    expect(hasControlChar('a\tb\nc\rd'), isFalse);
    expect(hasControlChar('a\u0000b'), isTrue);
    expect(hasControlChar('a\u000Bb'), isTrue);
    expect(hasControlChar('a\u001Fb'), isTrue);
    expect(hasControlChar('a\u007Fb'), isFalse);
  });

  group('sayısal değerler', () {
    final bad = <(String, double)>[
      ('NaN', double.nan),
      ('+sonsuz', double.infinity),
      ('-sonsuz', double.negativeInfinity),
      ('1e15 üstü', 1e15 * 1.0000001),
      ('-1e15 altı', -1e15 * 1.0000001),
    ];
    for (final (name, v) in bad) {
      test('$name başarı eşiğinde reddedilir', () {
        expect(
          () => exp(success: v, stop: -1).validated(t0),
          invalid(IdeaField.successValue),
        );
      });
      test('$name durdurma eşiğinde reddedilir', () {
        expect(() => exp(stop: v).validated(t0), invalid(IdeaField.stopValue));
      });
      test('$name sonuçta reddedilir', () {
        expect(
          () =>
              res(value: v).validated(experimentCreatedAt: t0, recordedAt: t0),
          invalid(IdeaField.resultValue),
        );
      });
    }

    test('sınır değerleri geçer', () {
      expect(
        () => exp(success: 1e15, stop: -1e15).validated(t0),
        returnsNormally,
      );
      expect(
        () =>
            res(value: -1e15)
                .validated(experimentCreatedAt: t0, recordedAt: t0),
        returnsNormally,
      );
      expect(
        () => res(value: 0).validated(experimentCreatedAt: t0, recordedAt: t0),
        returnsNormally,
      );
    });
  });

  group('yön ve eşik sırası', () {
    final cases = <(String, Direction, double, double, bool)>[
      ('yüksek iyi: durdurma < başarı', Direction.higherIsBetter, 3, 1, true),
      ('yüksek iyi: durdurma > başarı', Direction.higherIsBetter, 1, 3, false),
      ('yüksek iyi: eşit eşik', Direction.higherIsBetter, 2, 2, false),
      ('düşük iyi: durdurma > başarı', Direction.lowerIsBetter, 1, 3, true),
      ('düşük iyi: durdurma < başarı', Direction.lowerIsBetter, 3, 1, false),
      ('düşük iyi: eşit eşik', Direction.lowerIsBetter, 2, 2, false),
    ];
    for (final (name, dir, success, stop, ok) in cases) {
      test(name, () {
        final run = exp(direction: dir, success: success, stop: stop).validated;
        if (ok) {
          expect(() => run(t0), returnsNormally);
        } else {
          expect(() => run(t0), invalid(IdeaField.stopValue));
        }
      });
    }
  });

  group('son gün', () {
    test('bugün geçer', () {
      expect(exp(deadline: today).validated(t0).deadline, today);
    });
    test('dün reddedilir', () {
      expect(
        () =>
            exp(deadline: today.subtract(const Duration(days: 1)))
                .validated(t0),
        invalid(IdeaField.deadline),
      );
    });
    test('gün başı olmayan an reddedilir', () {
      expect(
        () => exp(deadline: today.add(const Duration(hours: 1))).validated(t0),
        invalid(IdeaField.deadline),
      );
      expect(
        () =>
            exp(deadline: today.add(const Duration(microseconds: 1)))
                .validated(t0),
        invalid(IdeaField.deadline),
      );
    });
    test('oluşturma günü UTC ile hesaplanır', () {
      // 23:59 UTC'de oluşturulan deney o günü son gün yapabilir.
      final late = DateTime.utc(2026, 12, 1, 23, 59, 59);
      expect(() => exp(deadline: today).validated(late), returnsNormally);
      // Yerel saatle verilen an UTC'ye çevrilir.
      final next = DateTime.utc(2026, 12, 2);
      expect(
        () => exp(deadline: today).validated(next),
        invalid(IdeaField.deadline),
      );
    });
  });

  group('sonuç', () {
    test('real için kaynak zorunlu', () {
      expect(
        () =>
            res(source: ResultSource.real)
                .validated(experimentCreatedAt: t0, recordedAt: t0),
        invalid(IdeaField.resultRef),
      );
      expect(
        () => res(
          source: ResultSource.real,
          ref: 'görüşme 3',
        ).validated(experimentCreatedAt: t0, recordedAt: t0),
        returnsNormally,
      );
    });
    for (final s in [ResultSource.synthetic, ResultSource.unknown]) {
      test('${s.json} için kaynak isteğe bağlı', () {
        expect(
          res(source: s).validated(experimentCreatedAt: t0, recordedAt: t0).ref,
          isNull,
        );
      });
    }
    test('kayıt anı oluşturmadan önce olamaz', () {
      expect(
        () => res().validated(
          experimentCreatedAt: t0,
          recordedAt: t0.subtract(const Duration(milliseconds: 1)),
        ),
        invalid(IdeaField.resultRecordedAt),
      );
      expect(
        () => res().validated(experimentCreatedAt: t0, recordedAt: t0),
        returnsNormally,
      );
    });
  });

  group('experimentState', () {
    final deadline = DateTime.utc(2026, 12, 5);
    final cases = <(String, DateTime, DateTime?, ExperimentState)>[
      (
        'son günden önce',
        DateTime.utc(2026, 12, 4, 23),
        null,
        ExperimentState.running,
      ),
      (
        'son gün başı',
        DateTime.utc(2026, 12, 5),
        null,
        ExperimentState.running,
      ),
      (
        'son günün son anı',
        DateTime.utc(2026, 12, 5, 23, 59, 59, 999),
        null,
        ExperimentState.running,
      ),
      (
        'ertesi gün başı',
        DateTime.utc(2026, 12, 6),
        null,
        ExperimentState.overdue,
      ),
      (
        'süre geçmiş ama sonuç var',
        DateTime.utc(2026, 12, 9),
        DateTime.utc(2026, 12, 8),
        ExperimentState.resulted,
      ),
      (
        'süre içinde sonuç var',
        DateTime.utc(2026, 12, 2),
        DateTime.utc(2026, 12, 2),
        ExperimentState.resulted,
      ),
    ];
    for (final (name, now, recordedAt, expected) in cases) {
      test(name, () {
        expect(
          experimentState(
            stored(deadline: deadline, recordedAt: recordedAt),
            now,
          ),
          expected,
        );
      });
    }
    test('yerel saat dilimindeki an UTC gününe çevrilir', () {
      // UTC+3'te 6 Aralık 01:00 = UTC 5 Aralık 22:00: hâlâ son gün.
      final local = DateTime.utc(2026, 12, 5, 22).toLocal();
      expect(
        experimentState(stored(deadline: deadline), local),
        ExperimentState.running,
      );
    });
  });

  group('json eşlemeleri', () {
    test('tür, yön ve kaynak gidip gelir', () {
      for (final k in HypothesisKind.values) {
        expect(HypothesisKind.fromJson(k.json), k);
      }
      for (final d in Direction.values) {
        expect(Direction.fromJson(d.json), d);
      }
      for (final s in ResultSource.values) {
        expect(ResultSource.fromJson(s.json), s);
      }
      expect(HypothesisKind.willingnessToPay.json, 'willingness_to_pay');
      expect(() => Direction.fromJson('x'), throwsArgumentError);
    });
  });
}
