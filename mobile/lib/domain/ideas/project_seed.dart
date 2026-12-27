import 'package:collection/collection.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/team/text_clip.dart' show collapseSpaces;

/// Köprünün proje adı sınırı (`MaxNameLength`, UTF-16 birimi).
const int projectNameMaxLength = 80;

/// Köprünün proje fikri sınırı (`MaxInputLength`, UTF-16 birimi).
const int projectIdeaMaxLength = 8000;

/// Kırpılan metnin sonuna eklenen işaret (tek UTF-16 birimi).
const String clipMark = '…';

/// Tohuma yazılacak kanıtlar (kayıt sırasıyla) ve l10n'dan gelen metinleri:
/// bölüm başlığı, kanıt satırı ve yazılmayan kanıt sayısı satırı.
typedef SeedEvidence = ({
  List<Evidence> items,
  String title,
  String Function(Evidence evidence) line,
  String Function(int count) omittedLine,
});

/// "Go" kararlı fikirden yeni proje sayfasının başlangıç değerleri.
///
/// Ad fikrin başlığıdır. Metin: başlık, boş satır, fikir özeti; sonra karar
/// gerekçesi ve (verilmişse) kabul edilmiş araştırma dosyasının özeti. Domain
/// cümle kurmaz: gerekçe ve özet satırları [rationaleLine] ve [summaryLine]
/// ile l10n'dan gelir. Boş parçalar atlanır. Ad [projectNameMaxLength], metin
/// [projectIdeaMaxLength] birime kırpılır (bkz. [clipText]). [evidence]
/// verilirse kanıt bölümü sona gelir (bkz. [_withEvidence]).
({String name, String idea}) projectSeed({
  required Idea idea,
  required IdeaDecision decision,
  required String Function(String rationale) rationaleLine,
  required String Function(String summary) summaryLine,
  String? briefSummary,
  SeedEvidence? evidence,
}) {
  final title = idea.title.trim();
  final pitch = idea.pitch.trim();
  final rationale = decision.rationale.trim();
  final summary = briefSummary?.trim() ?? '';
  final parts = [
    if (pitch.isEmpty) title else '$title\n\n$pitch',
    if (rationale.isNotEmpty) rationaleLine(rationale),
    if (summary.isNotEmpty) summaryLine(summary),
  ];
  return (
    name: clipText(title, projectNameMaxLength),
    idea: _withEvidence(parts.join('\n\n'), evidence),
  );
}

/// [text]'in sonuna kanıt bölümünü ekler; sonuç [projectIdeaMaxLength]'i
/// geçmez. Sıra güçlüden zayıfa, eşit güçte kayıt sırasıdır; her kanıt tek
/// satırdır ve bölünmez. Sığmayan varsa son satır kaçının yazılmadığını
/// söyler. Hiçbiri sığmıyorsa yalnız o satır yazılır, gerekirse [text]
/// kırpılır.
String _withEvidence(String text, SeedEvidence? evidence) {
  if (evidence == null || evidence.items.isEmpty) {
    return clipText(text, projectIdeaMaxLength);
  }
  final sorted = evidence.items.toList();
  // Kararlı sıralama: `List.sort` eşitlerin sırasını korumaz.
  mergeSort(
    sorted,
    compare: (a, b) =>
        strengthWeight(b.strength).compareTo(strengthWeight(a.strength)),
  );
  final lines = [for (final e in sorted) collapseSpaces(evidence.line(e))];

  for (var written = lines.length; written > 0; written--) {
    final omitted = lines.length - written;
    final section = [
      evidence.title,
      ...lines.take(written),
      if (omitted > 0) evidence.omittedLine(omitted),
    ].join('\n');
    final full = '$text\n\n$section';
    if (full.length <= projectIdeaMaxLength) return full;
  }
  final tail = '\n\n${evidence.omittedLine(lines.length)}';
  return '${clipText(text, projectIdeaMaxLength - tail.length)}$tail';
}

/// [text] en çok [max] UTF-16 birimi olacak biçimde kırpılır. Kırpılırsa
/// sona [clipMark] eklenir (sayıma dahil) ve kesme bir vekil çiftini
/// (surrogate pair) bölmez.
String clipText(String text, int max) {
  assert(max > clipMark.length, 'max must leave room for the clip mark');
  if (text.length <= max) return text;
  var end = max - clipMark.length;
  if (_isHighSurrogate(text.codeUnitAt(end - 1))) end--;
  return '${text.substring(0, end).trimRight()}$clipMark';
}

bool _isHighSurrogate(int unit) => unit >= 0xD800 && unit <= 0xDBFF;
