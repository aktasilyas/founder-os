import 'dart:convert';

import 'package:meta/meta.dart';

/// Ajana verilecek araştırma isteminin fikir bilgileri.
@immutable
final class ResearchPromptInput {
  const ResearchPromptInput({
    required this.ideaId,
    required this.title,
    required this.importance,
    required this.pitch,
    required this.researchStartedAt,
    this.previousRejectReason,
  });

  final String ideaId;
  final String title;
  final int importance;
  final String pitch;
  final DateTime researchStartedAt;

  /// Bu turda önceki dosya reddedildiyse gerekçesi.
  final String? previousRejectReason;
}

const _previousBrief = '{{previousBrief}}';
final _placeholder = RegExp(r'\{\{(\w+)\}\}');

/// Skill iskeletindeki yer tutucu kimlik; ajan olduğu gibi bırakırsa içe
/// alma yanıltıcı biçimde "fikir araştırmada değil" der.
const _skeletonId = '"ideaId": "<fikir-kimliği>"';
final _fillable = RegExp(
  '${_placeholder.pattern}|${RegExp.escape(_skeletonId)}',
);

/// Şablondaki yer tutucuları doldurur. Değerler tek geçişte yazılır; bir
/// değerin içindeki `{{…}}` yeniden doldurulmaz. Ret gerekçesi yoksa (ya da
/// yalnız boşluksa) `{{previousBrief}}` satırı tamamen silinir. Bilinmeyen
/// yer tutucular olduğu gibi kalır. İskeletteki `"ideaId": "<fikir-kimliği>"`
/// gerçek kimlikle değişir.
String buildResearchPrompt(String template, ResearchPromptInput input) {
  final reason = input.previousRejectReason?.trim();
  final hasReason = reason != null && reason.isNotEmpty;
  var text = template;
  if (!hasReason) {
    // '\n' ile bölünür: CRLF satırının '\r'si satırla birlikte gider.
    final lines = text.split('\n');
    text = [
      for (final line in lines)
        if (!line.contains(_previousBrief)) line,
    ].join('\n');
  }
  final pitch = input.pitch.trim();
  final values = <String, String>{
    'ideaId': input.ideaId,
    'title': input.title,
    'importance': '${input.importance}',
    'pitch': pitch.isEmpty ? '-' : input.pitch,
    'researchStartedAt': utcDay(input.researchStartedAt),
    if (hasReason)
      'previousBrief': 'Önceki dosya: reddedildi, gerekçe: "$reason"',
  };
  return text.replaceAllMapped(_fillable, (m) {
    final key = m.group(1);
    if (key == null) return '"ideaId": ${jsonEncode(input.ideaId)}';
    return values[key] ?? m.group(0)!;
  });
}

/// UTC takvim günü, `YYYY-AA-GG`.
String utcDay(DateTime at) {
  final u = at.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${u.year.toString().padLeft(4, '0')}-${two(u.month)}-${two(u.day)}';
}
