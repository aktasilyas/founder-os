import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/research_prompt.dart';

const template = '''
Founder OS araştırma istemi (biçim 1)

Fikir kimliği: {{ideaId}}
Başlık: {{title}}
Önem: {{importance}}/3
Açıklama: {{pitch}}
Araştırma başladı: {{researchStartedAt}}
{{previousBrief}}

Kurallar burada.
''';

ResearchPromptInput input({
  String pitch = 'Ajanslar için fatura takibi',
  String? reason,
  DateTime? startedAt,
}) => ResearchPromptInput(
  ideaId: 'i1',
  title: 'Fatura hatırlatıcı',
  importance: 2,
  pitch: pitch,
  researchStartedAt: startedAt ?? DateTime.utc(2026, 12, 1, 9),
  previousRejectReason: reason,
);

void main() {
  test('bütün yer tutucular dolar', () {
    final out = buildResearchPrompt(template, input(reason: 'Kaynak az'));
    expect(out, '''
Founder OS araştırma istemi (biçim 1)

Fikir kimliği: i1
Başlık: Fatura hatırlatıcı
Önem: 2/3
Açıklama: Ajanslar için fatura takibi
Araştırma başladı: 2026-12-01
Önceki dosya: reddedildi, gerekçe: "Kaynak az"

Kurallar burada.
''');
    expect(out, isNot(contains('{{')));
  });

  test('ret gerekçesi yoksa satır ve boş satır kalmaz', () {
    final out = buildResearchPrompt(template, input());
    expect(out, contains('Araştırma başladı: 2026-12-01\n\nKurallar burada.'));
    expect(out, isNot(contains('Önceki dosya')));
    expect(out, isNot(contains('{{')));
    expect(out, isNot(contains('\n\n\n')));
  });

  test('ret gerekçesi yoksa CRLF şablonda da satır silinir', () {
    final out = buildResearchPrompt(template.replaceAll('\n', '\r\n'), input());
    expect(
      out,
      contains('Araştırma başladı: 2026-12-01\r\n\r\nKurallar burada.'),
    );
  });

  test('açıklama boşsa -', () {
    expect(
      buildResearchPrompt(template, input(pitch: '  ')),
      contains('Açıklama: -\n'),
    );
  });

  test('tarih UTC: yerel saatte ertesi güne geçen an', () {
    // UTC 23:30; UTC+3'te ertesi gün 02:30.
    final at = DateTime.utc(2026, 12, 1, 23, 30);
    final local = DateTime.fromMillisecondsSinceEpoch(
      at.millisecondsSinceEpoch,
    );
    expect(
      buildResearchPrompt(template, input(startedAt: local)),
      contains('Araştırma başladı: 2026-12-01\n'),
    );
    expect(
      buildResearchPrompt(
        template,
        input(startedAt: DateTime.utc(2026, 12, 2)),
      ),
      contains('Araştırma başladı: 2026-12-02\n'),
    );
  });

  test('değerlerdeki yer tutucular yeniden doldurulmaz', () {
    final out = buildResearchPrompt(
      template,
      input(pitch: '{{ideaId}}', reason: '{{title}}'),
    );
    expect(out, contains('Açıklama: {{ideaId}}\n'));
    expect(out, contains('gerekçe: "{{title}}"'));
  });
}
