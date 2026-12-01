import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

// BETA-B2 ortak GO vakaları. Aynı girdi hem alan kuralında
// (`allowedDecisions`) hem şemada (`experiment_decisions` tetikleyicileri)
// koşar; iki katman aynı sonucu vermeli.
//
// Sabit düzen: deney t0'da yazılır (yüksek iyi: başarı 3, durdurma 1; düşük
// iyi: başarı 3, durdurma 5), sonuç t0 + 1 gün, karar sonuçtan
// [GoCase.decidedAfterResult] sonra, kanıt karardan [GoCase.observedAfterDecision]
// sonra gözlenir (negatif: önce).

final goT0 = DateTime.utc(2026, 12, 1, 12);

/// Kanıtın hangi fikre ait olduğu.
enum EvidenceIdea {
  /// Deneyin fikri.
  same,

  /// Aynı sahibin başka bir (go) fikri.
  otherIdea,

  /// Başka sahibin fikri.
  otherOwner,
}

final class GoCase {
  const GoCase(
    this.name, {
    required this.go,
    this.direction = Direction.higherIsBetter,
    this.value = 3,
    this.source = ResultSource.real,
    this.ref = 'görüşme notu 3',
    this.ideaStatus = IdeaStatus.go,
    this.evidenceIdea = EvidenceIdea.same,
    this.kind = EvidenceKind.manual,
    this.polarity = Polarity.supports,
    this.strength = Strength.medium,
    this.decidedAfterResult = const Duration(days: 1),
    this.observedAfterDecision = const Duration(days: -2),
  });

  final String name;

  /// Beklenen: `go` izinli mi.
  final bool go;
  final Direction direction;

  /// Sonuç değeri; null ise sonuç yok.
  final double? value;
  final ResultSource source;
  final String? ref;

  /// Fikrin karar anındaki güncel durumu.
  final IdeaStatus ideaStatus;
  final EvidenceIdea evidenceIdea;
  final EvidenceKind kind;
  final Polarity polarity;
  final Strength strength;
  final Duration decidedAfterResult;
  final Duration observedAfterDecision;

  double get successValue => 3;
  double get stopValue => direction == Direction.higherIsBetter ? 1 : 5;
  DateTime get createdAt => goT0;
  DateTime get resultAt => goT0.add(const Duration(days: 1));
  DateTime get decidedAt => resultAt.add(decidedAfterResult);
  DateTime get observedAt => decidedAt.add(observedAfterDecision);
}

/// Ortak vakalar. `ref'siz real` burada yok: şema `real` sonucu ref'siz
/// yazdırmaz (B1 CHECK); alan testinde ayrıca denenir.
const goCases = <GoCase>[
  GoCase('meşru: gerçek, eşik eşit, orta kanıt', go: true),
  GoCase('meşru: güçlü kanıt', go: true, strength: Strength.strong),
  GoCase('meşru: eşik üstü', go: true, value: 5),
  GoCase(
    'meşru: düşük iyi, eşik eşit',
    go: true,
    direction: Direction.lowerIsBetter,
  ),
  GoCase(
    'meşru: düşük iyi, eşik altı',
    go: true,
    direction: Direction.lowerIsBetter,
    value: 2,
  ),
  GoCase(
    'meşru: kanıt karar anında gözlenmiş',
    go: true,
    observedAfterDecision: Duration.zero,
  ),
  GoCase(
    'meşru: karar sonuç anında',
    go: true,
    decidedAfterResult: Duration.zero,
  ),
  GoCase(
    'sentetik sonuç, ref yok',
    go: false,
    source: ResultSource.synthetic,
    ref: null,
  ),
  GoCase('sentetik sonuç, ref ile', go: false, source: ResultSource.synthetic),
  GoCase(
    'belirsiz kaynak, ref yok',
    go: false,
    source: ResultSource.unknown,
    ref: null,
  ),
  GoCase('eşik altı (ara değer)', go: false, value: 2.999),
  GoCase('durdurma eşiğinde', go: false, value: 1),
  GoCase('durdurma eşiği altı', go: false, value: 0),
  GoCase(
    'düşük iyi: ara değer',
    go: false,
    direction: Direction.lowerIsBetter,
    value: 4,
  ),
  GoCase('sonuçsuz', go: false, value: null),
  GoCase(
    'fikir yeniden açılmış (pool)',
    go: false,
    ideaStatus: IdeaStatus.pool,
  ),
  GoCase(
    'fikrin kararı değişmiş (no_go)',
    go: false,
    ideaStatus: IdeaStatus.noGo,
  ),
  GoCase('fikir park edilmiş', go: false, ideaStatus: IdeaStatus.parked),
  GoCase(
    'başka fikrin kanıtı',
    go: false,
    evidenceIdea: EvidenceIdea.otherIdea,
  ),
  GoCase(
    'başka sahibin kanıtı',
    go: false,
    evidenceIdea: EvidenceIdea.otherOwner,
  ),
  GoCase('brief kanıtı', go: false, kind: EvidenceKind.brief),
  GoCase('çelişen kanıt', go: false, polarity: Polarity.contradicts),
  GoCase('zayıf kanıt', go: false, strength: Strength.weak),
  GoCase(
    'kanıt karardan sonra gözlenmiş',
    go: false,
    observedAfterDecision: Duration(milliseconds: 1),
  ),
  GoCase(
    'karar sonuç kaydından önce',
    go: false,
    decidedAfterResult: Duration(milliseconds: -1),
  ),
];
