import 'package:founder_os/domain/team/text_clip.dart';

/// Şefin kapsam önerisi (`## Öneri` altındaki "Öneri: go | no-go | belirsiz").
enum Recommendation { go, noGo, unclear }

/// İnceleyicinin hükmü (`## Hüküm` altındaki "Hüküm: birleştirilebilir |
/// düzeltme gerekli").
enum Verdict { mergeable, needsFix }

/// D4 karar kartının özeti. Bulunamayan parça null ya da boştur; özet
/// hiçbir girdide istisna atmaz.
class ScopeSummary {
  const ScopeSummary({
    this.recommendation,
    this.scope = const [],
    this.firstFeature,
  });

  final Recommendation? recommendation;

  /// `## v1 kapsamı` altındaki ilk 3 madde.
  final List<String> scope;

  /// `## İlk özellik` altındaki ilk dolu satır (en çok 80 karakter).
  final String? firstFeature;
}

/// D5 karar kartının özeti.
class MergeSummary {
  const MergeSummary({
    this.verdict,
    this.verifyPassed,
    this.built = const [],
    this.finding,
  });

  final Verdict? verdict;

  /// Son `verify` işinin sonucu: geçti → true, kaldı → false, koşulmadı → null.
  final bool? verifyPassed;

  /// Geliştirme belgesinde `## Yapılan` altındaki ilk 3 madde.
  final List<String> built;

  /// `## Bulgular` altındaki ilk satır; "Bulgu yok" ya da boşsa null.
  final String? finding;
}

const _featureMax = 80;

ScopeSummary scopeSummary(String? scopeMarkdown) {
  final md = scopeMarkdown ?? '';
  final feature = _sectionLines(md, 'İlk özellik');
  return ScopeSummary(
    recommendation: _recommendation(md),
    scope: sectionItems(md, 'v1 kapsamı'),
    firstFeature: feature.isEmpty
        ? null
        : clipText(feature.first.text, _featureMax),
  );
}

MergeSummary mergeSummary({
  String? reviewMarkdown,
  String? developMarkdown,
  bool? verifyPassed,
}) {
  final review = reviewMarkdown ?? '';
  final findings = sectionItems(review, 'Bulgular', max: 1);
  final finding = findings.isEmpty || _noFinding(findings.first)
      ? null
      : findings.first;
  return MergeSummary(
    verdict: _verdict(review),
    verifyPassed: verifyPassed,
    built: sectionItems(developMarkdown ?? '', 'Yapılan'),
    finding: finding,
  );
}

/// [heading] başlığının altındaki maddeler (yoksa dolu satırlar), en çok
/// [max] tane. Başlık büyük-küçük harfe, düzeye (`#`..`######`), boşluk
/// eksikliğine (`##Öneri`), kalın yazıya ve sondaki `:` işaretine bakmaz.
/// Bölüm, aynı ya da üst düzeyli sonraki başlıkta biter; alt başlıklar
/// bölümün içindedir ama madde olmaz.
List<String> sectionItems(String markdown, String heading, {int max = 3}) {
  if (max < 1) return const [];
  final lines = _sectionLines(markdown, heading);
  final bullets = lines.where((l) => l.bullet);
  final chosen = bullets.isNotEmpty ? bullets : lines;
  return [for (final l in chosen.take(max)) l.text];
}

final _headingLine = RegExp(r'^\s{0,3}(#{1,6})\s*(.*?)\s*#*\s*$');
final _bulletLine = RegExp(r'^\s*(?:[-*+]|\d+[.)])\s+(.*)$');

final _fenceLine = RegExp(r'^\s*(```|~~~)');

/// Çitli kod bloğunun içindeki satırlar (çit satırları dahil) true olur.
List<bool> _fencedRows(List<String> rows) {
  final result = <bool>[];
  var inside = false;
  for (final row in rows) {
    if (_fenceLine.hasMatch(row)) {
      inside = !inside;
      result.add(true);
    } else {
      result.add(inside);
    }
  }
  return result;
}

class _Line {
  const _Line(this.text, {required this.bullet});

  final String text;
  final bool bullet;
}

/// Karşılaştırma için küçültür; noktalı ve noktasız i aynı sayılır
/// (`I`, `İ`, `ı` hepsi `i`).
String _lower(String s) => s
    .replaceAll('İ', 'i')
    .replaceAll('I', 'i')
    .toLowerCase()
    .replaceAll('ı', 'i');

String _headingKey(String title) =>
    _lower(title.replaceAll(RegExp(r'[*_`]'), ''))
        .replaceAll(RegExp(r'\s*:\s*$'), '')
        .trim();

String _clean(String text) => collapseSpaces(
  text.replaceAll(RegExp(r'\*\*|__'), '').replaceFirst(RegExp(r'^>\s*'), ''),
);

List<_Line> _sectionLines(String markdown, String heading) {
  final wanted = _headingKey(heading);
  final rows = markdown.split(RegExp(r'\r?\n'));
  final fenced = _fencedRows(rows);
  var start = -1;
  var level = 0;
  for (var i = 0; i < rows.length; i++) {
    if (fenced[i]) continue;
    final m = _headingLine.firstMatch(rows[i]);
    if (m == null) continue;
    if (_headingKey(m.group(2)!) == wanted) {
      start = i;
      level = m.group(1)!.length;
      break;
    }
  }
  if (start < 0) return const [];
  final out = <_Line>[];
  for (var i = start + 1; i < rows.length; i++) {
    final row = rows[i];
    if (_fenceLine.hasMatch(row)) continue;
    final h = fenced[i] ? null : _headingLine.firstMatch(row);
    if (h != null) {
      if (h.group(1)!.length <= level) break;
      continue;
    }
    if (row.trim().isEmpty) continue;
    final b = _bulletLine.firstMatch(row);
    final text = _clean(b == null ? row : b.group(1)!);
    if (text.isEmpty) continue;
    out.add(_Line(text, bullet: b != null));
  }
  return out;
}

final _recommendationPattern = RegExp(
  r'öneri[ \t]*:[ \t]*(no[- ]?go|go|belirsiz)\b',
);
final _verdictPattern = RegExp(
  r'hüküm[ \t]*:[ \t]*(birleştirilebilir|düzeltme gerekli)',
);

/// Önce başlığın altında, bulunamazsa belgenin her yerinde aranır; kalın
/// işaretler (`**Öneri: go**`) atılır.
String? _find(String markdown, String heading, RegExp pattern) {
  final inSection = _sectionLines(
    markdown,
    heading,
  ).map((l) => l.text).join('\n');
  for (final source in [inSection, markdown]) {
    final m = pattern.firstMatch(_lower(source.replaceAll('*', '')));
    if (m != null) return m.group(1);
  }
  return null;
}

Recommendation? _recommendation(String markdown) =>
    switch (_find(markdown, 'Öneri', _recommendationPattern)) {
      'go' => Recommendation.go,
      'belirsiz' => Recommendation.unclear,
      final String s when s.startsWith('no') => Recommendation.noGo,
      _ => null,
    };

Verdict? _verdict(String markdown) =>
    switch (_find(markdown, 'Hüküm', _verdictPattern)) {
      'birleştirilebilir' => Verdict.mergeable,
      'düzeltme gerekli' => Verdict.needsFix,
      _ => null,
    };

bool _noFinding(String line) => _lower(line).trim().startsWith('bulgu yok');
