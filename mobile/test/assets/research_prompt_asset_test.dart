import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/domain/brief/research_prompt.dart';

const _claudeSkill = '../.claude/skills/idea-research/SKILL.md';
const _agentsSkill = '../.agents/skills/idea-research/SKILL.md';
const _asset = 'assets/agent/research_prompt_tr.txt';
const _headings = [
  '## 2. Değişmez kurallar',
  '## 3. Arama planı',
  '## 4. Bölümler',
  '## 6. Dosya iskeleti',
  '## 7. Kayıt biçimleri',
];

String _read(String path) =>
    File(path).readAsStringSync().replaceAll('\r\n', '\n');

/// Başlıktan bir sonraki `## ` başlığına (ya da dosya sonuna) kadar.
String _section(String md, String heading) {
  final start = md.indexOf('$heading\n');
  expect(start, greaterThanOrEqualTo(0), reason: '$heading bulunamadı');
  final next = md.indexOf('\n## ', start + heading.length);
  return md.substring(start, next < 0 ? md.length : next).trim();
}

void main() {
  test('istem varlığı skill bölümlerini birebir içerir', () {
    final skill = _read(_claudeSkill);
    final asset = _read(_asset);
    for (final heading in _headings) {
      expect(
        asset,
        contains(_section(skill, heading)),
        reason: '$heading varlıkta aynen geçmiyor',
      );
    }
  });

  test('iki skill kopyası aynı', () {
    expect(
      File(_claudeSkill).readAsBytesSync(),
      File(_agentsSkill).readAsBytesSync(),
    );
  });

  test('skill iskeleti şemayla uyumlu', () {
    final md = _read(_claudeSkill);
    final part = md.split('## 6. Dosya iskeleti')[1];
    final json = RegExp(r'```json\n([\s\S]*?)```').firstMatch(part)!.group(1)!;
    final skeleton = jsonDecode(json) as Map<String, Object?>;
    final filled = {
      ...skeleton,
      'summary': 'x',
      'recommendation': {
        ...(skeleton['recommendation']! as Map<String, Object?>),
        'rationale': 'x',
      },
    };
    expect(parseBrief(filled), isA<BriefParsed>());
  });

  test('istem fikirle doldurulur', () {
    final text = buildResearchPrompt(
      _read(_asset),
      ResearchPromptInput(
        ideaId: 'fikir-123',
        title: 'Fatura hatırlatıcı',
        importance: 3,
        pitch: 'Ajanslar için fatura takibi',
        researchStartedAt: DateTime.utc(2026, 11, 25),
      ),
    );
    expect(text, isNot(contains('{{')));
    expect(text, contains('Fikir kimliği: fikir-123'));
    expect(text, contains('Başlık: Fatura hatırlatıcı'));
    expect(text, contains('Araştırma başladı: 2026-11-25'));
  });

  test('skill fos komutu içermez', () {
    expect(_read(_claudeSkill), isNot(contains('npm run fos')));
    expect(_read(_asset), isNot(contains('npm run fos')));
  });
}
