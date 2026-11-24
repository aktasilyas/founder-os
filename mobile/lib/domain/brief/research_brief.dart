import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

// Araştırma dosyası (web `src/domain/brief.ts` `ResearchBrief` karşılığı).
// Alan sırası ve JSON anahtarları web şemasıyla aynıdır; kaynaklı kayıtlarda
// `sourceUrl` ve `accessedAt` önce gelir (zod `Sourced.extend`).

const _list = ListEquality<Object?>();

enum Strength {
  weak('weak'),
  medium('medium'),
  strong('strong');

  const Strength(this.json);
  final String json;
}

enum TrendDirection {
  up('up'),
  flat('flat'),
  down('down'),
  unknown('unknown');

  const TrendDirection(this.json);
  final String json;
}

enum BriefVerdict {
  go('go'),
  noGo('no_go'),
  park('park');

  const BriefVerdict(this.json);
  final String json;
}

enum Confidence {
  low('low'),
  medium('medium'),
  high('high');

  const Confidence(this.json);
  final String json;
}

@immutable
final class BriefProblem {
  const BriefProblem({
    required this.who,
    required this.pain,
    required this.currentAlternatives,
  });

  final String who;
  final String pain;
  final List<String> currentAlternatives;

  Map<String, Object?> toJson() => {
    'who': who,
    'pain': pain,
    'currentAlternatives': [...currentAlternatives],
  };

  @override
  bool operator ==(Object other) =>
      other is BriefProblem &&
      other.who == who &&
      other.pain == pain &&
      _list.equals(other.currentAlternatives, currentAlternatives);

  @override
  int get hashCode => Object.hash(who, pain, _list.hash(currentAlternatives));
}

@immutable
final class DemandSignal {
  const DemandSignal({
    required this.sourceUrl,
    required this.accessedAt,
    required this.claim,
    required this.strength,
  });

  final String sourceUrl;
  final String accessedAt;
  final String claim;
  final Strength strength;

  Map<String, Object?> toJson() => {
    'sourceUrl': sourceUrl,
    'accessedAt': accessedAt,
    'claim': claim,
    'strength': strength.json,
  };

  @override
  bool operator ==(Object other) =>
      other is DemandSignal &&
      other.sourceUrl == sourceUrl &&
      other.accessedAt == accessedAt &&
      other.claim == claim &&
      other.strength == strength;

  @override
  int get hashCode => Object.hash(sourceUrl, accessedAt, claim, strength);
}

@immutable
final class TrendItem {
  const TrendItem({
    required this.sourceUrl,
    required this.accessedAt,
    required this.term,
    required this.direction,
  });

  final String sourceUrl;
  final String accessedAt;
  final String term;
  final TrendDirection direction;

  Map<String, Object?> toJson() => {
    'sourceUrl': sourceUrl,
    'accessedAt': accessedAt,
    'term': term,
    'direction': direction.json,
  };

  @override
  bool operator ==(Object other) =>
      other is TrendItem &&
      other.sourceUrl == sourceUrl &&
      other.accessedAt == accessedAt &&
      other.term == term &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(sourceUrl, accessedAt, term, direction);
}

@immutable
final class Competitor {
  const Competitor({
    required this.sourceUrl,
    required this.accessedAt,
    required this.name,
    this.pricing,
    required this.gaps,
  });

  final String sourceUrl;
  final String accessedAt;
  final String name;

  /// İsteğe bağlı; yoksa `toJson` anahtarı yazmaz (zod `optional`).
  final String? pricing;
  final List<String> gaps;

  Map<String, Object?> toJson() => {
    'sourceUrl': sourceUrl,
    'accessedAt': accessedAt,
    'name': name,
    if (pricing != null) 'pricing': pricing,
    'gaps': [...gaps],
  };

  @override
  bool operator ==(Object other) =>
      other is Competitor &&
      other.sourceUrl == sourceUrl &&
      other.accessedAt == accessedAt &&
      other.name == name &&
      other.pricing == pricing &&
      _list.equals(other.gaps, gaps);

  @override
  int get hashCode =>
      Object.hash(sourceUrl, accessedAt, name, pricing, _list.hash(gaps));
}

@immutable
final class Complaint {
  const Complaint({
    required this.sourceUrl,
    required this.accessedAt,
    required this.theme,
    required this.paraphrase,
  });

  final String sourceUrl;
  final String accessedAt;
  final String theme;
  final String paraphrase;

  Map<String, Object?> toJson() => {
    'sourceUrl': sourceUrl,
    'accessedAt': accessedAt,
    'theme': theme,
    'paraphrase': paraphrase,
  };

  @override
  bool operator ==(Object other) =>
      other is Complaint &&
      other.sourceUrl == sourceUrl &&
      other.accessedAt == accessedAt &&
      other.theme == theme &&
      other.paraphrase == paraphrase;

  @override
  int get hashCode => Object.hash(sourceUrl, accessedAt, theme, paraphrase);
}

/// Mevzuat kaydı (KVKK dahil).
@immutable
final class RegulatoryItem {
  const RegulatoryItem({
    required this.sourceUrl,
    required this.accessedAt,
    required this.topic,
    required this.risk,
    required this.mitigation,
  });

  final String sourceUrl;
  final String accessedAt;
  final String topic;
  final String risk;
  final String mitigation;

  Map<String, Object?> toJson() => {
    'sourceUrl': sourceUrl,
    'accessedAt': accessedAt,
    'topic': topic,
    'risk': risk,
    'mitigation': mitigation,
  };

  @override
  bool operator ==(Object other) =>
      other is RegulatoryItem &&
      other.sourceUrl == sourceUrl &&
      other.accessedAt == accessedAt &&
      other.topic == topic &&
      other.risk == risk &&
      other.mitigation == mitigation;

  @override
  int get hashCode =>
      Object.hash(sourceUrl, accessedAt, topic, risk, mitigation);
}

@immutable
final class PlatformOption {
  const PlatformOption({
    required this.platform,
    required this.why,
    required this.tradeoff,
  });

  final String platform;
  final String why;
  final String tradeoff;

  Map<String, Object?> toJson() => {
    'platform': platform,
    'why': why,
    'tradeoff': tradeoff,
  };

  @override
  bool operator ==(Object other) =>
      other is PlatformOption &&
      other.platform == platform &&
      other.why == why &&
      other.tradeoff == tradeoff;

  @override
  int get hashCode => Object.hash(platform, why, tradeoff);
}

@immutable
final class Recommendation {
  const Recommendation({
    required this.verdict,
    required this.rationale,
    required this.confidence,
  });

  final BriefVerdict verdict;
  final String rationale;
  final Confidence confidence;

  Map<String, Object?> toJson() => {
    'verdict': verdict.json,
    'rationale': rationale,
    'confidence': confidence.json,
  };

  @override
  bool operator ==(Object other) =>
      other is Recommendation &&
      other.verdict == verdict &&
      other.rationale == rationale &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(verdict, rationale, confidence);
}

@immutable
final class ResearchBrief {
  const ResearchBrief({
    required this.ideaId,
    required this.summary,
    required this.problem,
    required this.demandSignals,
    required this.trends,
    required this.competitors,
    required this.complaints,
    required this.regulatory,
    required this.platformOptions,
    required this.risks,
    required this.openQuestions,
    required this.recommendation,
    required this.searchLog,
  });

  final String ideaId;
  final String summary;
  final BriefProblem problem;
  final List<DemandSignal> demandSignals;
  final List<TrendItem> trends;
  final List<Competitor> competitors;
  final List<Complaint> complaints;
  final List<RegulatoryItem> regulatory;
  final List<PlatformOption> platformOptions;
  final List<String> risks;
  final List<String> openQuestions;
  final Recommendation recommendation;

  /// Yapılan sorgular; "bulunamadı" iddiasının dayanağı.
  final List<String> searchLog;

  Map<String, Object?> toJson() => {
    'ideaId': ideaId,
    'summary': summary,
    'problem': problem.toJson(),
    'demandSignals': [for (final x in demandSignals) x.toJson()],
    'trends': [for (final x in trends) x.toJson()],
    'competitors': [for (final x in competitors) x.toJson()],
    'complaints': [for (final x in complaints) x.toJson()],
    'regulatory': [for (final x in regulatory) x.toJson()],
    'platformOptions': [for (final x in platformOptions) x.toJson()],
    'risks': [...risks],
    'openQuestions': [...openQuestions],
    'recommendation': recommendation.toJson(),
    'searchLog': [...searchLog],
  };

  @override
  bool operator ==(Object other) =>
      other is ResearchBrief &&
      other.ideaId == ideaId &&
      other.summary == summary &&
      other.problem == problem &&
      _list.equals(other.demandSignals, demandSignals) &&
      _list.equals(other.trends, trends) &&
      _list.equals(other.competitors, competitors) &&
      _list.equals(other.complaints, complaints) &&
      _list.equals(other.regulatory, regulatory) &&
      _list.equals(other.platformOptions, platformOptions) &&
      _list.equals(other.risks, risks) &&
      _list.equals(other.openQuestions, openQuestions) &&
      other.recommendation == recommendation &&
      _list.equals(other.searchLog, searchLog);

  @override
  int get hashCode => Object.hash(
    ideaId,
    summary,
    problem,
    _list.hash(demandSignals),
    _list.hash(trends),
    _list.hash(competitors),
    _list.hash(complaints),
    _list.hash(regulatory),
    _list.hash(platformOptions),
    _list.hash(risks),
    _list.hash(openQuestions),
    recommendation,
    _list.hash(searchLog),
  );
}
