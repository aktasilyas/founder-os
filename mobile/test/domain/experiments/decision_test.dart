import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../../support/decision_cases.dart';

const local = 'local';

Experiment experiment({
  Direction direction = Direction.higherIsBetter,
  double success = 3,
  double? stop,
  double? value,
  ResultSource source = ResultSource.real,
  String? ref = 'görüşme notu 3',
  DateTime? createdAt,
  DateTime? resultAt,
  DateTime? deadline,
}) {
  final created = createdAt ?? goT0;
  return Experiment(
    id: 'x1',
    hypothesisId: 'h1',
    method: 'Beş görüşme',
    metric: 'ödeme isteyen',
    unit: 'kişi',
    direction: direction,
    successValue: success,
    stopValue: stop ?? (direction == Direction.higherIsBetter ? 1 : 5),
    deadline: deadline ?? DateTime.utc(2026, 12, 8),
    createdAt: created,
    resultValue: value,
    resultSource: value == null ? null : source,
    resultRef: value == null ? null : ref,
    resultRecordedAt: value == null
        ? null
        : (resultAt ?? created.add(const Duration(days: 1))),
  );
}

DecisionEvidence evidence({
  String ownerId = local,
  String ideaId = 'i1',
  EvidenceKind kind = EvidenceKind.manual,
  Polarity polarity = Polarity.supports,
  Strength strength = Strength.medium,
  DateTime? observedAt,
}) => DecisionEvidence(
  ownerId: ownerId,
  ideaId: ideaId,
  kind: kind,
  polarity: polarity,
  strength: strength,
  observedAt: observedAt ?? goT0,
);

DecisionContext context(
  Experiment e, {
  IdeaStatus status = IdeaStatus.go,
  DecisionEvidence? ev,
}) => DecisionContext(
  ownerId: local,
  experiment: e,
  ideaId: 'i1',
  ideaStatus: status,
  evidence: ev,
);

/// Ortak vakadan alan bağlamı (şema testi aynı vakayı satırlarla kurar).
DecisionContext contextOf(GoCase c) => DecisionContext(
  ownerId: local,
  experiment: experiment(
    direction: c.direction,
    value: c.value,
    source: c.source,
    ref: c.ref,
    resultAt: c.resultAt,
  ),
  ideaId: 'i1',
  ideaStatus: c.ideaStatus,
  evidence: evidence(
    ownerId: c.evidenceIdea == EvidenceIdea.otherOwner ? 'other' : local,
    ideaId: switch (c.evidenceIdea) {
      EvidenceIdea.same => 'i1',
      EvidenceIdea.otherIdea => 'i3',
      EvidenceIdea.otherOwner => 'i2',
    },
    kind: c.kind,
    polarity: c.polarity,
    strength: c.strength,
    observedAt: c.observedAt,
  ),
);

void main() {
  group('Decision', () {
    test('json gidiş dönüş', () {
      for (final d in Decision.values) {
        expect(Decision.fromJson(d.json), d);
      }
      expect(Decision.values.map((d) => d.json), [
        'go',
        'pivot',
        'stop',
        'risk_proceed',
      ]);
    });

    test('bilinmeyen değer reddedilir', () {
      expect(() => Decision.fromJson('GO'), throwsArgumentError);
    });
  });

  group('resultOutcome', () {
    final cases = <(String, Direction, double?, ResultOutcome)>[
      ('yüksek iyi: sonuç yok', Direction.higherIsBetter, null, .pending),
      ('yüksek iyi: başarı eşiğinde', Direction.higherIsBetter, 3, .success),
      ('yüksek iyi: eşik üstü', Direction.higherIsBetter, 4, .success),
      (
        'yüksek iyi: eşiğin hemen altı',
        Direction.higherIsBetter,
        2.999,
        .inconclusive,
      ),
      ('yüksek iyi: ara değer', Direction.higherIsBetter, 2, .inconclusive),
      (
        'yüksek iyi: durdurmanın hemen üstü',
        Direction.higherIsBetter,
        1.001,
        .inconclusive,
      ),
      ('yüksek iyi: durdurma eşiğinde', Direction.higherIsBetter, 1, .stopHit),
      ('yüksek iyi: durdurma altı', Direction.higherIsBetter, 0, .stopHit),
      ('düşük iyi: sonuç yok', Direction.lowerIsBetter, null, .pending),
      ('düşük iyi: başarı eşiğinde', Direction.lowerIsBetter, 3, .success),
      ('düşük iyi: eşik altı', Direction.lowerIsBetter, 2, .success),
      (
        'düşük iyi: eşiğin hemen üstü',
        Direction.lowerIsBetter,
        3.001,
        .inconclusive,
      ),
      ('düşük iyi: ara değer', Direction.lowerIsBetter, 4, .inconclusive),
      ('düşük iyi: durdurma eşiğinde', Direction.lowerIsBetter, 5, .stopHit),
      ('düşük iyi: durdurma üstü', Direction.lowerIsBetter, 6, .stopHit),
    ];
    for (final (name, direction, value, expected) in cases) {
      test(name, () {
        expect(
          resultOutcome(experiment(direction: direction, value: value)),
          expected,
        );
      });
    }
  });

  group('allowedDecisions: ortak GO vakaları (şemada da koşar)', () {
    for (final c in goCases) {
      test('${c.name} → go ${c.go ? 'izinli' : 'yok'}', () {
        final allowed = allowedDecisions(contextOf(c), now: c.decidedAt);
        expect(allowed.contains(Decision.go), c.go);
      });
    }
  });

  group('allowedDecisions: yalnız alanda', () {
    test("ref'siz real sonuç go olamaz", () {
      final ctx = context(experiment(value: 3, ref: null), ev: evidence());
      expect(
        allowedDecisions(ctx, now: goT0.add(const Duration(days: 2))),
        isNot(contains(Decision.go)),
      );
    });

    test('kanıtsız go olamaz', () {
      final ctx = context(experiment(value: 3));
      expect(allowedDecisions(ctx, now: goT0.add(const Duration(days: 2))), {
        Decision.pivot,
        Decision.stop,
        Decision.riskProceed,
      });
    });

    test('gerekçe ya da öteki alanlar go kuralını aşmaz', () {
      // Bağlamda gerekçe yok: kural yalnız sonuç ve kanıta bakar.
      final ctx = context(
        experiment(value: 2.999),
        ev: evidence(strength: Strength.strong),
      );
      expect(
        allowedDecisions(ctx, now: goT0.add(const Duration(days: 2))),
        isNot(contains(Decision.go)),
      );
    });
  });

  group('allowedDecisions: karar tablosu', () {
    final deadline = DateTime.utc(2026, 12, 8);
    final cases =
        <(String, Experiment, DecisionEvidence?, DateTime, Set<Decision>)>[
          (
            'sonuçsuz, süre içinde',
            experiment(deadline: deadline),
            evidence(),
            DateTime.utc(2026, 12, 8, 23, 59),
            {Decision.riskProceed},
          ),
          (
            'sonuçsuz, süresi geçmiş',
            experiment(deadline: deadline),
            evidence(),
            DateTime.utc(2026, 12, 9),
            {Decision.stop, Decision.riskProceed},
          ),
          (
            'sentetik ara sonuç',
            experiment(value: 2, source: ResultSource.synthetic, ref: null),
            evidence(),
            goT0.add(const Duration(days: 2)),
            {Decision.pivot, Decision.stop, Decision.riskProceed},
          ),
          (
            'gerçek başarı ve uygun kanıt',
            experiment(value: 3),
            evidence(),
            goT0.add(const Duration(days: 2)),
            Decision.values.toSet(),
          ),
          (
            'gerçek durdurma',
            experiment(value: 1),
            evidence(),
            goT0.add(const Duration(days: 2)),
            {Decision.pivot, Decision.stop, Decision.riskProceed},
          ),
          (
            'karar anı deneyden önce',
            experiment(value: 3),
            evidence(observedAt: goT0.subtract(const Duration(days: 1))),
            goT0.subtract(const Duration(milliseconds: 1)),
            <Decision>{},
          ),
          (
            'karar anı deneyle aynı, sonuçsuz',
            experiment(),
            null,
            goT0,
            {Decision.riskProceed},
          ),
          (
            'sonuç var, karar anı sonuçtan önce',
            experiment(value: 3),
            evidence(),
            goT0.add(const Duration(hours: 23)),
            {Decision.stop, Decision.riskProceed},
          ),
        ];
    for (final (name, e, ev, now, expected) in cases) {
      test(name, () {
        expect(allowedDecisions(context(e, ev: ev), now: now), expected);
      });
    }

    test('fikir go değilse yalnız go kalkar (öteki kararlar aynı)', () {
      for (final s in [IdeaStatus.pool, IdeaStatus.noGo, IdeaStatus.parked]) {
        final ctx = context(experiment(value: 3), status: s, ev: evidence());
        expect(allowedDecisions(ctx, now: goT0.add(const Duration(days: 2))), {
          Decision.pivot,
          Decision.stop,
          Decision.riskProceed,
        });
      }
    });
  });

  group('validDecisionRationale', () {
    test('kırpar; 500 karakter geçer', () {
      expect(validDecisionRationale('  neden  '), 'neden');
      expect(validDecisionRationale('ğ' * 500), 'ğ' * 500);
      expect(validDecisionRationale(' ${'a' * 500} '), 'a' * 500);
    });

    final bad = <(String, String)>[
      ('boş', ''),
      ('yalnız boşluk', '   '),
      ('501 karakter', 'ğ' * 501),
      ('NUL', 'a\u0000b'),
      ('denetim karakteri', 'a\u0001b'),
      ('kenarda dikey sekme', '\u000Ba'),
    ];
    for (final (name, s) in bad) {
      test('reddeder: $name', () {
        expect(
          () => validDecisionRationale(s),
          throwsA(
            isA<ValidationError>().having(
              (e) => e.field,
              'field',
              IdeaField.rationale,
            ),
          ),
        );
      });
    }
  });
}
