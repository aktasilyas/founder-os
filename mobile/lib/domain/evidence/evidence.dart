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
    if (cl < 1 || cl > evidenceClaimMaxLength || _hasControl(claim)) {
      throw const ValidationError(IdeaField.claim);
    }
    if (sl < 1 || sl > evidenceSourceRefMaxLength || _hasControl(sourceRef)) {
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

/// NUL ve sekme, satır sonu, satır başı dışındaki C0 denetim karakterleri
/// (U+0000–U+001F). SQLite `length()` ilk NUL'da durduğundan NUL'lu metin
/// CHECK kısıtına takılır; Dart doğrulaması aynı kararı önce verir (R2).
/// Kırpılmamış girdiye bakılır: `trim()` kenardaki U+000B ve U+000C'yi
/// sessizce silerdi.
bool _hasControl(String s) =>
    s.codeUnits.any((u) => u < 0x20 && u != 0x09 && u != 0x0A && u != 0x0D);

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

/// Dosyadan üretilen kanıtlar ve kanıt olamayan satır sayısı.
typedef BriefEvidence = ({List<EvidenceDraft> drafts, int rejected});

final _isoDay = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// `YYYY-MM-DD` gerçek bir takvim günüyse o günün UTC gece yarısı; değilse
/// null. `2026-02-31` 3 Mart'a kaydırılmaz, geçersizdir.
DateTime? strictUtcDay(Object? value) {
  if (value is! String) return null;
  final m = _isoDay.firstMatch(value);
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  final day = DateTime.utc(y, mo, d);
  return day.year == y && day.month == mo && day.day == d ? day : null;
}

String? _nonBlank(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}

/// Kaynak tam bir http(s) adresi değilse null.
String? _httpSource(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return isFullHttpUrl(t) ? t : null;
}

Strength? _knownStrength(Object? v) {
  for (final s in Strength.values) {
    if (s.json == v) return s;
  }
  return null;
}

/// Saklanmış (`jsonDecode` edilmiş) araştırma dosyasından aktarılacak
/// kanıtlar. `demandSignals` kendi gücüyle, `complaints` zayıf; ikisi de
/// destekler. Ham JSON okunur: `decodeStoredBrief` görüntüleme için bilinmeyen
/// gücü `weak` yapar; burada öyle bir satır puanlanmaz.
///
/// Kanıt olamayan satır `rejected` sayısına girer, hata atılmaz: nesne
/// değil; kaynak tam http(s) adresi değil; tarih katı takvim günü değil;
/// sinyalde iddia boş ya da güç bilinmiyor; şikâyette açıklama boş. Teması
/// boş şikâyetin iddiası yalnız açıklamadır. Uzunluk sınırını depo denetler.
BriefEvidence evidenceFromBrief(Object? storedJson, String suggestionId) {
  final m = storedJson is Map ? storedJson : const <Object?, Object?>{};
  List<Object?> list(Object? v) => v is List ? v : const [];
  final drafts = <EvidenceDraft>[];
  var rejected = 0;

  for (final o in list(m['demandSignals'])) {
    final row = o is Map ? o : const <Object?, Object?>{};
    final source = _httpSource(row['sourceUrl']);
    final day = strictUtcDay(row['accessedAt']);
    final claim = _nonBlank(row['claim']);
    final strength = _knownStrength(row['strength']);
    if (o is! Map ||
        source == null ||
        day == null ||
        claim == null ||
        strength == null) {
      rejected++;
      continue;
    }
    drafts.add(
      EvidenceDraft(
        kind: EvidenceKind.brief,
        polarity: Polarity.supports,
        strength: strength,
        claim: claim,
        sourceRef: source,
        observedAt: day,
        briefSuggestionId: suggestionId,
      ),
    );
  }

  for (final o in list(m['complaints'])) {
    final row = o is Map ? o : const <Object?, Object?>{};
    final source = _httpSource(row['sourceUrl']);
    final day = strictUtcDay(row['accessedAt']);
    final paraphrase = _nonBlank(row['paraphrase']);
    if (o is! Map || source == null || day == null || paraphrase == null) {
      rejected++;
      continue;
    }
    final theme = _nonBlank(row['theme']);
    drafts.add(
      EvidenceDraft(
        kind: EvidenceKind.brief,
        polarity: Polarity.supports,
        strength: Strength.weak,
        claim: theme == null ? paraphrase : '$theme: $paraphrase',
        sourceRef: source,
        observedAt: day,
        briefSuggestionId: suggestionId,
      ),
    );
  }
  return (drafts: drafts, rejected: rejected);
}
