import 'package:meta/meta.dart';

import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/brief/source_url.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';

// Fikir kanıtı (ALPHA-A2): kaynaklı, fikri destekleyen ya da fikirle çelişen
// bir gözlem. Tablo adı `idea_evidence` (KAPSAM §4.2'deki `evidence` proje
// adımı kanıtıdır).

/// İddianın en çok uzunluğu (kırpılmış, karakter).
const int evidenceClaimMaxLength = 280;

/// Kaynağın en çok uzunluğu (kırpılmış, karakter).
const int evidenceSourceRefMaxLength = 500;

/// Kanıtın nereden geldiği.
enum EvidenceKind {
  manual('manual'),
  brief('brief');

  const EvidenceKind(this.json);
  final String json;

  static EvidenceKind fromJson(String value) => values.firstWhere(
    (k) => k.json == value,
    orElse: () => throw ArgumentError.value(value, 'value', 'Bilinmeyen tür'),
  );
}

/// Kanıt fikri destekler mi, fikirle çelişir mi.
enum Polarity {
  supports('supports'),
  contradicts('contradicts');

  const Polarity(this.json);
  final String json;

  static Polarity fromJson(String value) => values.firstWhere(
    (p) => p.json == value,
    orElse: () => throw ArgumentError.value(value, 'value', 'Bilinmeyen yön'),
  );
}

/// `Strength` değerini JSON metninden okur.
Strength strengthFromJson(String value) => Strength.values.firstWhere(
  (s) => s.json == value,
  orElse: () => throw ArgumentError.value(value, 'value', 'Bilinmeyen güç'),
);

/// Puan ağırlığı: zayıf 1, orta 2, güçlü 3.
int strengthWeight(Strength s) => switch (s) {
  Strength.weak => 1,
  Strength.medium => 2,
  Strength.strong => 3,
};

/// Yazılmaya hazır kanıt (kimlik ve kayıt zamanı depoda verilir).
@immutable
final class EvidenceDraft {
  const EvidenceDraft({
    required this.kind,
    required this.polarity,
    required this.strength,
    required this.claim,
    required this.sourceRef,
    required this.observedAt,
    this.briefSuggestionId,
  });

  final EvidenceKind kind;
  final Polarity polarity;
  final Strength strength;

  /// Kırpılmış iddia.
  final String claim;

  /// Kırpılmış kaynak: adres ya da etiket.
  final String sourceRef;
  final DateTime observedAt;

  /// Yalnız `brief` türünde dolu.
  final String? briefSuggestionId;

  String get dedupeKey => evidenceDedupeKey(sourceRef, claim, polarity);

  /// Alan kurallarını denetler; geçmezse [ValidationError].
  EvidenceDraft validated() {
    final c = claim.trim();
    final s = sourceRef.trim();
    final cl = c.runes.length;
    final sl = s.runes.length;
    if (cl < 1 || cl > evidenceClaimMaxLength) {
      throw const ValidationError(IdeaField.claim);
    }
    if (sl < 1 || sl > evidenceSourceRefMaxLength) {
      throw const ValidationError(IdeaField.sourceRef);
    }
    if ((kind == EvidenceKind.brief) != (briefSuggestionId != null)) {
      throw ArgumentError('brief kanıtı ve öneri kimliği birlikte gelir');
    }
    return EvidenceDraft(
      kind: kind,
      polarity: polarity,
      strength: strength,
      claim: c,
      sourceRef: s,
      observedAt: observedAt.toUtc(),
      briefSuggestionId: briefSuggestionId,
    );
  }
}

/// Saklanmış kanıt (`idea_evidence` satırı).
@immutable
final class Evidence {
  const Evidence({
    required this.id,
    required this.ideaId,
    required this.kind,
    required this.polarity,
    required this.strength,
    required this.claim,
    required this.sourceRef,
    required this.observedAt,
    required this.briefSuggestionId,
    required this.createdAt,
  });

  final String id;
  final String ideaId;
  final EvidenceKind kind;
  final Polarity polarity;
  final Strength strength;
  final String claim;
  final String sourceRef;
  final DateTime observedAt;
  final String? briefSuggestionId;
  final DateTime createdAt;

  @override
  String toString() =>
      'Evidence($id, ${kind.json}, ${polarity.json}, ${strength.json})';
}

// --- Tekrar anahtarı ----------------------------------------------------------

final _spaces = RegExp(r'\s+');

String _squash(String s) => s.trim().replaceAll(_spaces, ' ');

/// Kaynağın karşılaştırma biçimi. Adres ise yalnız şema ve alan adı küçük
/// harfe çevrilir; `#…`, `utm_*` parametreleri ve yolun sonundaki tek `/`
/// atılır; yol, öteki parametreler ve sıraları korunur. Adres değilse kırpılır,
/// boşluklar teke indirilir.
String normalizeSourceRef(String sourceRef) {
  final trimmed = sourceRef.trim();
  if (!isFullHttpUrl(trimmed)) return _squash(trimmed);

  var rest = trimmed;
  final hash = rest.indexOf('#');
  if (hash >= 0) rest = rest.substring(0, hash);

  String? query;
  final q = rest.indexOf('?');
  if (q >= 0) {
    query = rest.substring(q + 1);
    rest = rest.substring(0, q);
  }

  final sep = rest.indexOf('://');
  final scheme = rest.substring(0, sep).toLowerCase();
  final afterScheme = rest.substring(sep + 3);
  final slash = afterScheme.indexOf('/');
  var authority = slash < 0 ? afterScheme : afterScheme.substring(0, slash);
  var path = slash < 0 ? '' : afterScheme.substring(slash);

  final at = authority.lastIndexOf('@');
  authority = at < 0
      ? authority.toLowerCase()
      : authority.substring(0, at + 1) +
            authority.substring(at + 1).toLowerCase();

  if (path.endsWith('/')) path = path.substring(0, path.length - 1);

  var kept = '';
  if (query != null) {
    kept = query
        .split('&')
        .where((p) => p.isNotEmpty && !p.toLowerCase().startsWith('utm_'))
        .join('&');
  }
  return '$scheme://$authority$path${kept.isEmpty ? '' : '?$kept'}';
}

/// İddianın karşılaştırma biçimi: boşluklar teke, kırpılmış, küçük harf.
String normalizeClaim(String claim) => _squash(claim).toLowerCase();

/// Tekrar anahtarı. Yön anahtarın parçasıdır: aynı kaynak ve iddia zıt yönle
/// gelirse iki kayıt da saklanır.
String evidenceDedupeKey(String sourceRef, String claim, Polarity polarity) =>
    '${normalizeSourceRef(sourceRef)}\n${normalizeClaim(claim)}\n'
    '${polarity.json}';

// --- Özet ve sıra -------------------------------------------------------------

/// Bir fikrin kanıt özeti. Kanıtı olmayan fikir [EvidenceSummary.empty].
@immutable
final class EvidenceSummary {
  const EvidenceSummary({
    required this.supports,
    required this.contradicts,
    required this.score,
  });

  static const empty = EvidenceSummary(supports: 0, contradicts: 0, score: 0);

  /// Destekleyen kayıt sayısı.
  final int supports;

  /// Çelişen kayıt sayısı.
  final int contradicts;

  /// Destekleyenin ağırlığı artı, çelişeninki eksi.
  final int score;

  @override
  bool operator ==(Object other) =>
      other is EvidenceSummary &&
      other.supports == supports &&
      other.contradicts == contradicts &&
      other.score == score;

  @override
  int get hashCode => Object.hash(supports, contradicts, score);

  @override
  String toString() => 'EvidenceSummary(+$supports, -$contradicts, $score)';
}

/// Kanıt listesinin özeti; giriş sırasından bağımsızdır.
EvidenceSummary summarize(Iterable<Evidence> evidence) {
  var supports = 0;
  var contradicts = 0;
  var score = 0;
  for (final e in evidence) {
    final w = strengthWeight(e.strength);
    switch (e.polarity) {
      case Polarity.supports:
        supports++;
        score += w;
      case Polarity.contradicts:
        contradicts++;
        score -= w;
    }
  }
  return EvidenceSummary(
    supports: supports,
    contradicts: contradicts,
    score: score,
  );
}

/// Belirlenimci sıra: puan büyükten küçüğe, önem büyükten küçüğe, `pooledAt`
/// eskiden yeniye, `id`. Özeti olmayan fikrin puanı 0'dır.
List<Idea> rankIdeas(
  Iterable<Idea> ideas,
  Map<String, EvidenceSummary> summaries,
) {
  int score(Idea i) => (summaries[i.id] ?? EvidenceSummary.empty).score;
  return ideas.toList()..sort((a, b) {
    final s = score(b).compareTo(score(a));
    if (s != 0) return s;
    final imp = b.importance.value.compareTo(a.importance.value);
    if (imp != 0) return imp;
    final p = a.pooledAt.compareTo(b.pooledAt);
    if (p != 0) return p;
    return a.id.compareTo(b.id);
  });
}

// --- Araştırma dosyasından ----------------------------------------------------

/// `accessedAt` (`YYYY-MM-DD`) gününün UTC gece yarısı.
DateTime _dayStartUtc(String accessedAt) {
  final parts = accessedAt.split('-').map(int.parse).toList();
  return DateTime.utc(parts[0], parts[1], parts[2]);
}

/// Kabul edilmiş dosyadan aktarılacak kanıtlar. `demandSignals` kendi
/// gücüyle, `complaints` zayıf; ikisi de destekler. Alan kuralları burada
/// denetlenmez (depo geçmeyen satırı atlar).
List<EvidenceDraft> evidenceFromBrief(
  ResearchBrief brief,
  String suggestionId,
) => [
  for (final s in brief.demandSignals)
    EvidenceDraft(
      kind: EvidenceKind.brief,
      polarity: Polarity.supports,
      strength: s.strength,
      claim: s.claim,
      sourceRef: s.sourceUrl,
      observedAt: _dayStartUtc(s.accessedAt),
      briefSuggestionId: suggestionId,
    ),
  for (final c in brief.complaints)
    EvidenceDraft(
      kind: EvidenceKind.brief,
      polarity: Polarity.supports,
      strength: Strength.weak,
      claim: '${c.theme}: ${c.paraphrase}',
      sourceRef: c.sourceUrl,
      observedAt: _dayStartUtc(c.accessedAt),
      briefSuggestionId: suggestionId,
    ),
];
