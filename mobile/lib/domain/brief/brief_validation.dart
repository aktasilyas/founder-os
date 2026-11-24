import 'package:collection/collection.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/brief/source_url.dart';
import 'package:meta/meta.dart';

// Araştırma dosyası şeması ve iş kuralları (web `src/domain/brief.ts`).
// Özel mesajlar web ile birebir; tür ve eksik alan hataları Türkçedir (web
// zod'un İngilizce mesajını gösterir, bkz. docs/flutter/web-farklari.md).

/// Doğrulama hatası. [path] nokta ile ayrılmış alan yolu, dizi sırası sayı
/// (`competitors.0.sourceUrl`); kök için boş metin.
@immutable
final class BriefIssue {
  const BriefIssue(this.path, this.message);

  final String path;
  final String message;

  @override
  bool operator ==(Object other) =>
      other is BriefIssue && other.path == path && other.message == message;

  @override
  int get hashCode => Object.hash(path, message);

  @override
  String toString() => 'BriefIssue($path, $message)';
}

@immutable
sealed class BriefParse {
  const BriefParse();
}

final class BriefParsed extends BriefParse {
  const BriefParsed(this.brief);

  final ResearchBrief brief;

  @override
  bool operator ==(Object other) =>
      other is BriefParsed && other.brief == brief;

  @override
  int get hashCode => brief.hashCode;

  @override
  String toString() => 'BriefParsed(${brief.ideaId})';
}

final class BriefInvalid extends BriefParse {
  const BriefInvalid(this.issues);

  final List<BriefIssue> issues;

  @override
  bool operator ==(Object other) =>
      other is BriefInvalid &&
      const ListEquality<BriefIssue>().equals(other.issues, issues);

  @override
  int get hashCode => const ListEquality<BriefIssue>().hash(issues);

  @override
  String toString() => 'BriefInvalid($issues)';
}

const msgSummaryBlank = 'Özet boş olamaz';
const msgRationaleBlank = 'Öneri gerekçesi boş olamaz';
const msgSourceUrl = 'Kaynak linki http(s) ile başlayan tam bir adres olmalı';
const msgAccessedAt = 'Erişim tarihi YYYY-AA-GG biçiminde olmalı';
const msgNotResearching = 'Bu fikir araştırmada değil';
const msgTooFewSources = 'En az 2 rakip ya da en az 3 arama sorgusu gerekli';
const msgMissing = 'Alan eksik';
const msgNotString = 'Metin olmalı';
const msgNotList = 'Liste olmalı';
const msgNotObject = 'Nesne olmalı';
String msgOneOf(Iterable<String> values) =>
    'Şunlardan biri olmalı: ${values.join(', ')}';

const _minCompetitors = 2;
const _minQueries = 3;
final _accessedAt = RegExp(r'^\d{4}-\d{2}-\d{2}$');

typedef _Path = List<Object>;
typedef _Read<T> = T? Function(Object? value, _Path path);

/// JSON'dan dosya okur; bütün hataları toplar, ilkinde durmaz. Bilinmeyen
/// alanlar yok sayılır (zod `object`).
BriefParse parseBrief(Object? json) {
  final r = _Reader();
  final brief = r._brief(json, const []);
  if (r.issues.isNotEmpty || brief == null) return BriefInvalid(r.issues);
  return BriefParsed(brief);
}

/// Şemadan sonraki iş kuralları, web ile aynı sırada. Boş liste = geçerli.
List<BriefIssue> validateBrief(
  ResearchBrief brief,
  Iterable<String> researchingIdeaIds,
) => [
  if (!researchingIdeaIds.contains(brief.ideaId))
    const BriefIssue('ideaId', msgNotResearching),
  if (brief.competitors.length < _minCompetitors &&
      brief.searchLog.length < _minQueries)
    const BriefIssue('competitors', msgTooFewSources),
];

final class _Reader {
  final issues = <BriefIssue>[];

  Null _fail(_Path path, String message) {
    issues.add(BriefIssue(path.join('.'), message));
    return null;
  }

  Map<Object?, Object?>? _object(Object? v, _Path p) =>
      v is Map ? v : _fail(p, msgNotObject);

  /// Zorunlu alan: yoksa `Alan eksik`, varsa [read] ile okunur.
  T? _field<T>(Map<Object?, Object?> m, String key, _Path p, _Read<T> read) =>
      m.containsKey(key)
      ? read(m[key], [...p, key])
      : _fail([...p, key], msgMissing);

  String? _string(Object? v, _Path p) =>
      v is String ? v : _fail(p, msgNotString);

  String? _nonBlank(Object? v, _Path p, String message) {
    final s = _string(v, p);
    if (s == null) return null;
    return s.trim().isEmpty ? _fail(p, message) : s;
  }

  E? _enum<E>(Object? v, _Path p, List<E> values, String Function(E) json) {
    for (final e in values) {
      if (json(e) == v) return e;
    }
    return _fail(p, msgOneOf(values.map(json)));
  }

  List<T>? _list<T>(Object? v, _Path p, _Read<T> read) {
    if (v is! List) return _fail(p, msgNotList);
    final out = <T>[];
    var ok = true;
    for (var i = 0; i < v.length; i++) {
      final x = read(v[i], [...p, i]);
      if (x == null) {
        ok = false;
      } else {
        out.add(x);
      }
    }
    return ok ? List.unmodifiable(out) : null;
  }

  List<String>? _strings(Object? v, _Path p) => _list(v, p, _string);

  /// Kaynaklı kayıtların ortak alanları; zod sırasıyla önce okunur.
  (String, String)? _sourced(Map<Object?, Object?> m, _Path p) {
    final url = _field(m, 'sourceUrl', p, (v, p) {
      final s = _string(v, p);
      if (s == null) return null;
      return isFullHttpUrl(s) ? s : _fail(p, msgSourceUrl);
    });
    final at = _field(m, 'accessedAt', p, (v, p) {
      final s = _string(v, p);
      if (s == null) return null;
      return _accessedAt.hasMatch(s) ? s : _fail(p, msgAccessedAt);
    });
    return url == null || at == null ? null : (url, at);
  }

  ResearchBrief? _brief(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final ideaId = _field(m, 'ideaId', p, _string);
    final summary = _field(
      m,
      'summary',
      p,
      (v, p) => _nonBlank(v, p, msgSummaryBlank),
    );
    final problem = _field(m, 'problem', p, _problem);
    final demand = _field(
      m,
      'demandSignals',
      p,
      (v, p) => _list(v, p, _demandSignal),
    );
    final trends = _field(m, 'trends', p, (v, p) => _list(v, p, _trend));
    final competitors = _field(
      m,
      'competitors',
      p,
      (v, p) => _list(v, p, _competitor),
    );
    final complaints = _field(
      m,
      'complaints',
      p,
      (v, p) => _list(v, p, _complaint),
    );
    final regulatory = _field(
      m,
      'regulatory',
      p,
      (v, p) => _list(v, p, _regulatory),
    );
    final platforms = _field(
      m,
      'platformOptions',
      p,
      (v, p) => _list(v, p, _platform),
    );
    final risks = _field(m, 'risks', p, _strings);
    final questions = _field(m, 'openQuestions', p, _strings);
    final recommendation = _field(m, 'recommendation', p, _recommendation);
    final searchLog = _field(m, 'searchLog', p, _strings);
    if (ideaId == null ||
        summary == null ||
        problem == null ||
        demand == null ||
        trends == null ||
        competitors == null ||
        complaints == null ||
        regulatory == null ||
        platforms == null ||
        risks == null ||
        questions == null ||
        recommendation == null ||
        searchLog == null) {
      return null;
    }
    return ResearchBrief(
      ideaId: ideaId,
      summary: summary,
      problem: problem,
      demandSignals: demand,
      trends: trends,
      competitors: competitors,
      complaints: complaints,
      regulatory: regulatory,
      platformOptions: platforms,
      risks: risks,
      openQuestions: questions,
      recommendation: recommendation,
      searchLog: searchLog,
    );
  }

  BriefProblem? _problem(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final who = _field(m, 'who', p, _string);
    final pain = _field(m, 'pain', p, _string);
    final alternatives = _field(m, 'currentAlternatives', p, _strings);
    if (who == null || pain == null || alternatives == null) return null;
    return BriefProblem(
      who: who,
      pain: pain,
      currentAlternatives: alternatives,
    );
  }

  DemandSignal? _demandSignal(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final src = _sourced(m, p);
    final claim = _field(m, 'claim', p, _string);
    final strength = _field(
      m,
      'strength',
      p,
      (v, p) => _enum(v, p, Strength.values, (e) => e.json),
    );
    if (src == null || claim == null || strength == null) return null;
    return DemandSignal(
      sourceUrl: src.$1,
      accessedAt: src.$2,
      claim: claim,
      strength: strength,
    );
  }

  TrendItem? _trend(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final src = _sourced(m, p);
    final term = _field(m, 'term', p, _string);
    final direction = _field(
      m,
      'direction',
      p,
      (v, p) => _enum(v, p, TrendDirection.values, (e) => e.json),
    );
    if (src == null || term == null || direction == null) return null;
    return TrendItem(
      sourceUrl: src.$1,
      accessedAt: src.$2,
      term: term,
      direction: direction,
    );
  }

  Competitor? _competitor(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final src = _sourced(m, p);
    final name = _field(m, 'name', p, _string);
    // İsteğe bağlı: anahtar yoksa geçer; varsa (null dahil) metin olmalı.
    final hasPricing = m.containsKey('pricing');
    final pricing = hasPricing
        ? _string(m['pricing'], [...p, 'pricing'])
        : null;
    final gaps = _field(m, 'gaps', p, _strings);
    if (src == null ||
        name == null ||
        (hasPricing && pricing == null) ||
        gaps == null) {
      return null;
    }
    return Competitor(
      sourceUrl: src.$1,
      accessedAt: src.$2,
      name: name,
      pricing: pricing,
      gaps: gaps,
    );
  }

  Complaint? _complaint(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final src = _sourced(m, p);
    final theme = _field(m, 'theme', p, _string);
    final paraphrase = _field(m, 'paraphrase', p, _string);
    if (src == null || theme == null || paraphrase == null) return null;
    return Complaint(
      sourceUrl: src.$1,
      accessedAt: src.$2,
      theme: theme,
      paraphrase: paraphrase,
    );
  }

  RegulatoryItem? _regulatory(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final src = _sourced(m, p);
    final topic = _field(m, 'topic', p, _string);
    final risk = _field(m, 'risk', p, _string);
    final mitigation = _field(m, 'mitigation', p, _string);
    if (src == null || topic == null || risk == null || mitigation == null) {
      return null;
    }
    return RegulatoryItem(
      sourceUrl: src.$1,
      accessedAt: src.$2,
      topic: topic,
      risk: risk,
      mitigation: mitigation,
    );
  }

  PlatformOption? _platform(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final platform = _field(m, 'platform', p, _string);
    final why = _field(m, 'why', p, _string);
    final tradeoff = _field(m, 'tradeoff', p, _string);
    if (platform == null || why == null || tradeoff == null) return null;
    return PlatformOption(platform: platform, why: why, tradeoff: tradeoff);
  }

  Recommendation? _recommendation(Object? v, _Path p) {
    final m = _object(v, p);
    if (m == null) return null;
    final verdict = _field(
      m,
      'verdict',
      p,
      (v, p) => _enum(v, p, BriefVerdict.values, (e) => e.json),
    );
    final rationale = _field(
      m,
      'rationale',
      p,
      (v, p) => _nonBlank(v, p, msgRationaleBlank),
    );
    final confidence = _field(
      m,
      'confidence',
      p,
      (v, p) => _enum(v, p, Confidence.values, (e) => e.json),
    );
    if (verdict == null || rationale == null || confidence == null) {
      return null;
    }
    return Recommendation(
      verdict: verdict,
      rationale: rationale,
      confidence: confidence,
    );
  }
}
