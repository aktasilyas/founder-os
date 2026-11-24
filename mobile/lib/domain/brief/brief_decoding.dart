import 'package:founder_os/domain/brief/research_brief.dart';

// Saklanmış dosyayı okur (web: depoda yalnız `JSON.parse`). İçe almadaki
// şema ve iş kuralları (`parseBrief`, `validateBrief`) burada YENİDEN
// UYGULANMAZ: kurallar sürümle sıkılaşır; telefondaki eski bir dosya (K3'ü
// karşılayan kabul edilmiş dosya dahil) her zaman açılabilmelidir.
//
// Hiçbir girdi için hata atmaz. Yedekler:
// - eksik ya da metin olmayan metin alanı → `''`; `pricing` → null
// - liste olmayan liste → boş liste; listede nesne/metin olmayan öğe atlanır
// - bilinmeyen enum değeri → en temkinli değer: `Strength.weak`,
//   `TrendDirection.unknown`, `BriefVerdict.park`, `Confidence.low`
//   (dosya olduğundan güçlü görünmesin; "park" kararı yönlendirmez)

/// Saklanmış (`suggestions.payload`, `jsonDecode` edilmiş) dosyayı modele
/// çevirir; doğrulama yapmaz, hata atmaz.
ResearchBrief decodeStoredBrief(Object? json) {
  final m = _map(json);
  final problem = _map(m['problem']);
  final rec = _map(m['recommendation']);
  return ResearchBrief(
    ideaId: _str(m['ideaId']),
    summary: _str(m['summary']),
    problem: BriefProblem(
      who: _str(problem['who']),
      pain: _str(problem['pain']),
      currentAlternatives: _strings(problem['currentAlternatives']),
    ),
    demandSignals: _objects(m['demandSignals'], (o) {
      return DemandSignal(
        sourceUrl: _str(o['sourceUrl']),
        accessedAt: _str(o['accessedAt']),
        claim: _str(o['claim']),
        strength: _enum(
          Strength.values,
          (e) => e.json,
          o['strength'],
          Strength.weak,
        ),
      );
    }),
    trends: _objects(
      m['trends'],
      (o) => TrendItem(
        sourceUrl: _str(o['sourceUrl']),
        accessedAt: _str(o['accessedAt']),
        term: _str(o['term']),
        direction: _enum(
          TrendDirection.values,
          (e) => e.json,
          o['direction'],
          TrendDirection.unknown,
        ),
      ),
    ),
    competitors: _objects(
      m['competitors'],
      (o) => Competitor(
        sourceUrl: _str(o['sourceUrl']),
        accessedAt: _str(o['accessedAt']),
        name: _str(o['name']),
        pricing: o['pricing'] is String ? o['pricing'] as String : null,
        gaps: _strings(o['gaps']),
      ),
    ),
    complaints: _objects(
      m['complaints'],
      (o) => Complaint(
        sourceUrl: _str(o['sourceUrl']),
        accessedAt: _str(o['accessedAt']),
        theme: _str(o['theme']),
        paraphrase: _str(o['paraphrase']),
      ),
    ),
    regulatory: _objects(
      m['regulatory'],
      (o) => RegulatoryItem(
        sourceUrl: _str(o['sourceUrl']),
        accessedAt: _str(o['accessedAt']),
        topic: _str(o['topic']),
        risk: _str(o['risk']),
        mitigation: _str(o['mitigation']),
      ),
    ),
    platformOptions: _objects(
      m['platformOptions'],
      (o) => PlatformOption(
        platform: _str(o['platform']),
        why: _str(o['why']),
        tradeoff: _str(o['tradeoff']),
      ),
    ),
    risks: _strings(m['risks']),
    openQuestions: _strings(m['openQuestions']),
    recommendation: Recommendation(
      verdict: _enum(
        BriefVerdict.values,
        (e) => e.json,
        rec['verdict'],
        BriefVerdict.park,
      ),
      rationale: _str(rec['rationale']),
      confidence: _enum(
        Confidence.values,
        (e) => e.json,
        rec['confidence'],
        Confidence.low,
      ),
    ),
    searchLog: _strings(m['searchLog']),
  );
}

Map<Object?, Object?> _map(Object? v) => v is Map ? v : const {};

String _str(Object? v) => v is String ? v : '';

List<String> _strings(Object? v) =>
    v is List ? v.whereType<String>().toList() : const [];

List<T> _objects<T>(Object? v, T Function(Map<Object?, Object?> o) build) =>
    v is List
    ? [for (final o in v.whereType<Map<Object?, Object?>>()) build(o)]
    : <T>[];

E _enum<E>(List<E> values, String Function(E) json, Object? v, E fallback) {
  for (final e in values) {
    if (json(e) == v) return e;
  }
  return fallback;
}
