import 'package:founder_os/domain/ideas/idea.dart';

/// Köprünün proje adı sınırı (`MaxNameLength`, UTF-16 birimi).
const int projectNameMaxLength = 80;

/// Köprünün proje fikri sınırı (`MaxInputLength`, UTF-16 birimi).
const int projectIdeaMaxLength = 8000;

/// Kırpılan metnin sonuna eklenen işaret (tek UTF-16 birimi).
const String clipMark = '…';

/// "Go" kararlı fikirden yeni proje sayfasının başlangıç değerleri.
///
/// Ad fikrin başlığıdır. Metin: başlık, boş satır, fikir özeti; sonra karar
/// gerekçesi ve (verilmişse) kabul edilmiş araştırma dosyasının özeti. Domain
/// cümle kurmaz: gerekçe ve özet satırları [rationaleLine] ve [summaryLine]
/// ile l10n'dan gelir. Boş parçalar atlanır. Ad [projectNameMaxLength], metin
/// [projectIdeaMaxLength] birime kırpılır (bkz. [clipText]).
({String name, String idea}) projectSeed({
  required Idea idea,
  required IdeaDecision decision,
  required String Function(String rationale) rationaleLine,
  required String Function(String summary) summaryLine,
  String? briefSummary,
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
    idea: clipText(parts.join('\n\n'), projectIdeaMaxLength),
  );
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
