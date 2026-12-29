import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/decision_options.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../../support/decision_cases.dart';

final later = goT0.add(const Duration(days: 2));

/// Yüksek iyi: başarı 3, durdurma 1. [value] null ise sonuç yok.
Experiment experiment({
  Direction direction = Direction.higherIsBetter,
  double? value,
  ResultSource source = ResultSource.real,
  String? ref = 'görüşme notu 3',
  DateTime? resultAt,
}) => Experiment(
  id: 'x1',
  hypothesisId: 'h1',
  method: 'Beş görüşme',
  metric: 'ödeme isteyen',
  unit: 'kişi',
  direction: direction,
  successValue: 3,
  stopValue: direction == Direction.higherIsBetter ? 1 : 5,
  deadline: DateTime.utc(2026, 12, 8),
  createdAt: goT0,
  resultValue: value,
  resultSource: value == null ? null : source,
  resultRef: value == null ? null : ref,
  resultRecordedAt: value == null
      ? null
      : (resultAt ?? goT0.add(const Duration(days: 1))),
);

Evidence evidence({
  String id = 'e1',
  String ideaId = 'i1',
  EvidenceKind kind = EvidenceKind.manual,
  Polarity polarity = Polarity.supports,
  Strength strength = Strength.medium,
  DateTime? observedAt,
}) => Evidence(
  id: id,
  ideaId: ideaId,
  kind: kind,
  polarity: polarity,
  strength: strength,
  claim: 'Kurucular ödüyor',
  sourceRef: 'görüşme notu',
  observedAt: observedAt ?? goT0,
  briefSuggestionId: kind == EvidenceKind.brief ? 's1' : null,
  createdAt: goT0,
);

/// Kuralın kendisi: kanıtsız çağrı ile kanıt başına birer çağrının birleşimi.
Set<Decision> ruleUnion(
  Experiment e,
  IdeaStatus status,
  List<Evidence> list,
  DateTime now,
) {
  Set<Decision> allowed(Evidence? ev) => allowedDecisions(
    DecisionContext(
      ownerId: 'local',
      experiment: e,
      ideaId: 'i1',
      ideaStatus: status,
      evidence: ev == null
          ? null
          : DecisionEvidence(
              ownerId: 'local',
              ideaId: ev.ideaId,
              kind: ev.kind,
              polarity: ev.polarity,
              strength: ev.strength,
              observedAt: ev.observedAt,
            ),
    ),
    now: now,
  );
  return {...allowed(null), for (final ev in list) ...allowed(ev)};
}

/// İşlevi çağırır ve her girdide geçerli olması gerekenleri denetler.
DecisionOptions options(
  Experiment e, {
  IdeaStatus status = IdeaStatus.go,
  List<Evidence> list = const [],
  DateTime? now,
}) {
  final at = now ?? later;
  final o = decisionOptions(
    experiment: e,
    ideaId: 'i1',
    ideaStatus: status,
    evidence: list,
    now: at,
  );
  expect(o.open, ruleUnion(e, status, list, at));
  expect(o.closed.keys.toSet(), Decision.values.toSet().difference(o.open));
  expect(o.open.contains(Decision.go), o.goEvidence.isNotEmpty);
  return o;
}

void main() {
  group('ortak GO vakaları', () {
    for (final c in goCases) {
      test('${c.name} → Devam ${c.go ? 'açık' : 'kapalı'}', () {
        final ev = evidence(
          ideaId: switch (c.evidenceIdea) {
            EvidenceIdea.same => 'i1',
            EvidenceIdea.otherIdea => 'i3',
            // `Evidence` sahip taşımaz; başka sahibin fikri de başka fikirdir.
            EvidenceIdea.otherOwner => 'i2',
          },
          kind: c.kind,
          polarity: c.polarity,
          strength: c.strength,
          observedAt: c.observedAt,
        );
        final o = options(
          experiment(
            direction: c.direction,
            value: c.value,
            source: c.source,
            ref: c.ref,
            resultAt: c.resultAt,
          ),
          status: c.ideaStatus,
          list: [ev],
          now: c.decidedAt,
        );
        expect(o.open.contains(Decision.go), c.go);
        expect(o.goEvidence, c.go ? [ev] : isEmpty);
      });
    }
  });

  group('kapalı kararın nedeni', () {
    test('saat deneyin kaydından önce: dördü de saat', () {
      for (final e in [experiment(), experiment(value: 3)]) {
        final o = options(
          e,
          list: [evidence(observedAt: DateTime.utc(2026, 11))],
          now: goT0.subtract(const Duration(milliseconds: 1)),
        );
        expect(o.open, isEmpty);
        expect(o.closed, {
          for (final d in Decision.values) d: DecisionBlock.clock,
        });
      }
    });

    test('sonuç kaydı şimdiki andan sonra: Devam ve Pivot saat', () {
      // Değer eşik altında olsa da ilk uyan neden saattir.
      for (final value in [3.0, 0.0]) {
        final o = options(
          experiment(
            value: value,
            resultAt: later.add(const Duration(milliseconds: 1)),
          ),
          list: [evidence()],
        );
        expect(o.open, {Decision.stop, Decision.riskProceed});
        expect(o.closed, {
          Decision.go: DecisionBlock.clock,
          Decision.pivot: DecisionBlock.clock,
        });
      }
    });

    test('sonuç yok, süre içinde: iyi kanıt Devam açmaz', () {
      final o = options(experiment(), list: [evidence()]);
      expect(o.open, {Decision.riskProceed});
      expect(o.closed, {
        Decision.go: DecisionBlock.noResult,
        Decision.pivot: DecisionBlock.noResult,
        Decision.stop: DecisionBlock.notDue,
      });
    });

    test('son günün son anında Bırak kapalı, ertesi UTC günü açık', () {
      final last = options(
        experiment(),
        now: DateTime.utc(2026, 12, 8, 23, 59, 59, 999),
      );
      expect(last.closed[Decision.stop], DecisionBlock.notDue);
      final next = options(experiment(), now: DateTime.utc(2026, 12, 9));
      expect(next.open, {Decision.stop, Decision.riskProceed});
      expect(next.closed, {
        Decision.go: DecisionBlock.noResult,
        Decision.pivot: DecisionBlock.noResult,
      });
    });

    final onlyGo =
        <(String, Experiment, IdeaStatus, List<Evidence>, DecisionBlock)>[
          (
            'eşik altı, iyi kanıtla',
            experiment(value: 2.999),
            IdeaStatus.go,
            [evidence(strength: Strength.strong)],
            DecisionBlock.belowThreshold,
          ),
          (
            'eşik altı sentetikten önce gelir',
            experiment(value: 2, source: ResultSource.synthetic),
            IdeaStatus.pool,
            [],
            DecisionBlock.belowThreshold,
          ),
          (
            'sentetik, iyi kanıtla',
            experiment(value: 3, source: ResultSource.synthetic),
            IdeaStatus.go,
            [evidence()],
            DecisionBlock.notReal,
          ),
          (
            'kaynağı bilinmiyor, fikir GO değilden önce gelir',
            experiment(value: 3, source: ResultSource.unknown, ref: null),
            IdeaStatus.pool,
            [evidence()],
            DecisionBlock.notReal,
          ),
          (
            "ref'siz gerçek",
            experiment(value: 3, ref: null),
            IdeaStatus.go,
            [evidence()],
            DecisionBlock.notReal,
          ),
          (
            'fikir GO değil, iyi kanıtla',
            experiment(value: 3),
            IdeaStatus.parked,
            [evidence()],
            DecisionBlock.ideaNotGo,
          ),
          (
            'fikir GO değil, kanıtsızdan önce gelir',
            experiment(value: 3),
            IdeaStatus.noGo,
            [],
            DecisionBlock.ideaNotGo,
          ),
          (
            'kanıt listesi boş',
            experiment(value: 3),
            IdeaStatus.go,
            [],
            DecisionBlock.noEvidence,
          ),
        ];
    for (final (name, e, status, list, block) in onlyGo) {
      test('yalnız Devam kapalı: $name', () {
        final o = options(e, status: status, list: list);
        expect(o.open, {Decision.pivot, Decision.stop, Decision.riskProceed});
        expect(o.closed, {Decision.go: block});
        expect(o.goEvidence, isEmpty);
      });
    }
  });

  group('uygun kanıt', () {
    final unfit = [
      evidence(id: 'dosya', kind: EvidenceKind.brief),
      evidence(id: 'zayıf', strength: Strength.weak),
      evidence(id: 'çelişen', polarity: Polarity.contradicts),
      evidence(
        id: 'gelecek',
        observedAt: later.add(const Duration(milliseconds: 1)),
      ),
      evidence(id: 'başka fikir', ideaId: 'i3'),
    ];

    test('yalnız uygunsuz kanıt varken Devam kapalı', () {
      for (final list in [
        for (final ev in unfit) [ev],
        unfit,
      ]) {
        final o = options(experiment(value: 3), list: list);
        expect(o.goEvidence, isEmpty);
        expect(o.closed, {Decision.go: DecisionBlock.noEvidence});
      }
    });

    test('süzer; güç, yeni gözlem, kimlik sırasına dizer', () {
      final day1 = goT0.add(const Duration(days: 1));
      final list = [
        evidence(id: 'orta-yeni', observedAt: later),
        ...unfit,
        evidence(id: 'orta-b'),
        evidence(id: 'güçlü-eski', strength: Strength.strong),
        evidence(id: 'orta-a'),
        evidence(id: 'güçlü-yeni', strength: Strength.strong, observedAt: day1),
      ];
      final before = [...list];
      final o = options(experiment(value: 3), list: list);
      expect(o.goEvidence.map((e) => e.id), [
        'güçlü-yeni',
        'güçlü-eski',
        'orta-yeni',
        'orta-a',
        'orta-b',
      ]);
      expect(o.open, Decision.values.toSet());
      expect(o.closed, isEmpty);
      expect(list, before);
    });
  });
}
