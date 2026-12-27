import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/project_seed.dart';

final _t = DateTime.utc(2026, 11, 30);

Idea _idea({String title = 'Kalem SDK', String pitch = 'PDF işaretleme.'}) =>
    Idea(
      id: 'i1',
      title: title,
      pitch: pitch,
      importance: Importance.high,
      status: IdeaStatus.go,
      revisitAt: null,
      createdAt: _t,
      pooledAt: _t,
      researchStartedAt: _t,
      decidedAt: _t,
    );

IdeaDecision _decision([String rationale = 'Orta kesim boş.']) => IdeaDecision(
  verdict: Verdict.go,
  rationale: rationale,
  rejectedAlternative: null,
  decidedAt: _t,
);

({String name, String idea}) _seed({
  Idea? idea,
  IdeaDecision? decision,
  String? summary,
}) => projectSeed(
  idea: idea ?? _idea(),
  decision: decision ?? _decision(),
  briefSummary: summary,
  rationaleLine: (r) => 'G: $r',
  summaryLine: (s) => 'Ö: $s',
);

Evidence _evidence(
  String claim, {
  Strength strength = Strength.medium,
  Polarity polarity = Polarity.supports,
  String source = 'Not',
}) => Evidence(
  id: claim,
  ideaId: 'i1',
  kind: EvidenceKind.manual,
  polarity: polarity,
  strength: strength,
  claim: claim,
  sourceRef: source,
  observedAt: _t,
  briefSuggestionId: null,
  createdAt: _t,
);

/// Kanıtlı tohumun metni. Gerekçe boştur: kanıtsız metin `Ad\n\n[pitch]`.
String _withEvidence(List<Evidence> items, {String pitch = 'Özet'}) =>
    projectSeed(
      idea: _idea(title: 'Ad', pitch: pitch),
      decision: _decision(''),
      rationaleLine: (r) => 'G: $r',
      summaryLine: (s) => 'Ö: $s',
      evidence: (
        items: items,
        title: 'K:',
        line: (e) =>
            '${e.polarity.json}/${e.strength.json}/${e.sourceRef}/${e.claim}',
        omittedLine: (n) => '$n yok',
      ),
    ).idea;

/// Kanıtsız metni tam [length] birim yapan fikir özeti.
String _pitchFor(int length) => 'p' * (length - 'Ad\n\n'.length);

void main() {
  group('projectSeed', () {
    test('özetsiz: başlık, boş satır, fikir özeti ve gerekçe', () {
      final s = _seed();
      expect(s.name, 'Kalem SDK');
      expect(s.idea, 'Kalem SDK\n\nPDF işaretleme.\n\nG: Orta kesim boş.');
    });

    test('araştırma özeti varsa sona eklenir', () {
      final s = _seed(summary: '  Talep güçlü.  ');
      expect(
        s.idea,
        'Kalem SDK\n\nPDF işaretleme.\n\nG: Orta kesim boş.\n\nÖ: Talep güçlü.',
      );
    });

    test('boş gerekçe, boş fikir özeti ve boş araştırma özeti atlanır', () {
      final s = _seed(
        idea: _idea(pitch: '  '),
        decision: _decision('   '),
        summary: '',
      );
      expect(s.idea, 'Kalem SDK');
    });

    test('uzun ad 80, uzun metin 8000 birime kırpılır', () {
      final s = _seed(
        idea: _idea(title: 'a' * 120, pitch: 'kelime ' * 3000),
      );
      expect(s.name.length, projectNameMaxLength);
      expect(s.name, '${'a' * 79}$clipMark');
      expect(s.idea.length, lessThanOrEqualTo(projectIdeaMaxLength));
      expect(s.idea, endsWith(clipMark));
    });
  });

  group('projectSeed kanıtları', () {
    test('güçlüden zayıfa, eşit güçte kayıt sırasıyla; iki yön', () {
      expect(
        _withEvidence([
          _evidence('a', strength: Strength.weak),
          _evidence('b'),
          _evidence('c', strength: Strength.strong),
          _evidence('d', polarity: Polarity.contradicts),
          _evidence(
            'e',
            strength: Strength.strong,
            polarity: Polarity.contradicts,
          ),
        ]),
        'Ad\n\nÖzet\n\nK:\n'
        'supports/strong/Not/c\n'
        'contradicts/strong/Not/e\n'
        'supports/medium/Not/b\n'
        'contradicts/medium/Not/d\n'
        'supports/weak/Not/a',
      );
    });

    test('çok sayıda eşit güçte kayıt sırası korunur', () {
      final items = [for (var i = 0; i < 100; i++) _evidence('n$i')];
      expect(_withEvidence(items).split('\n').skip(5), [
        for (var i = 0; i < 100; i++) 'supports/medium/Not/n$i',
      ]);
    });

    test('boş liste metni değiştirmez; uzun metin bugünkü gibi kırpılır', () {
      expect(_withEvidence([]), 'Ad\n\nÖzet');
      final long = 'kelime ' * 3000;
      expect(
        _withEvidence([], pitch: long),
        _seed(
          idea: _idea(title: 'Ad', pitch: long),
          decision: _decision(''),
        ).idea,
      );
    });

    test('satır sonu ve sekme taşıyan iddia ve kaynak tek satırda kalır', () {
      expect(
        _withEvidence([_evidence('bir\r\n\tiki\n\nüç', source: 'Not\n 3')]),
        'Ad\n\nÖzet\n\nK:\nsupports/medium/Not 3/bir iki üç',
      );
    });

    test('hepsi tam sınıra sığarsa sayı satırı yazılmaz', () {
      const section = '\n\nK:\nsupports/medium/Not/a\nsupports/medium/Not/b';
      final pitch = _pitchFor(projectIdeaMaxLength - section.length);
      final text = _withEvidence([
        _evidence('a'),
        _evidence('b'),
      ], pitch: pitch);
      expect(text, 'Ad\n\n$pitch$section');
      expect(text.length, projectIdeaMaxLength);
    });

    test('sığmayan ilk kanıtta durulur, kalan sayı sınıra dahildir', () {
      const section = '\n\nK:\nsupports/medium/Not/a\n2 yok';
      final items = [_evidence('a'), _evidence('b' * 50), _evidence('c')];
      final pitch = _pitchFor(projectIdeaMaxLength - section.length);
      final text = _withEvidence(items, pitch: pitch);
      // "c" kısadır ama sığmayan "b"den sonra geldiği için yazılmaz.
      expect(text, 'Ad\n\n$pitch$section');
      expect(text.length, projectIdeaMaxLength);
    });

    test('hiçbiri sığmazsa başlık yazılmaz, yalnız sayı satırı yazılır', () {
      const tail = '\n\n2 yok';
      final items = [_evidence('a'), _evidence('b')];
      final pitch = _pitchFor(projectIdeaMaxLength - tail.length);
      final text = _withEvidence(items, pitch: pitch);
      expect(text, 'Ad\n\n$pitch$tail');
      expect(text.length, projectIdeaMaxLength);
    });

    test('sayı satırına da yer yoksa önceki metin kırpılır', () {
      const tail = '\n\n2 yok';
      final items = [_evidence('a'), _evidence('b')];
      for (final length in [
        projectIdeaMaxLength - tail.length + 1,
        projectIdeaMaxLength,
        projectIdeaMaxLength * 2,
      ]) {
        final text = _withEvidence(items, pitch: _pitchFor(length));
        expect(text, endsWith('p$clipMark$tail'), reason: '$length');
        expect(text.length, projectIdeaMaxLength, reason: '$length');
      }
    });

    test('kırpma vekil çiftini bölmez', () {
      const tail = '\n\n1 yok';
      // Kesme, kırpma işaretine yer açınca çiftin tam ortasına düşer.
      final head = _pitchFor(projectIdeaMaxLength - tail.length - 2);
      final text = _withEvidence([_evidence('a')], pitch: '$head😀${'p' * 50}');
      expect(text, 'Ad\n\n$head$clipMark$tail');
      expect(text.length, projectIdeaMaxLength - 1);
    });
  });

  group('clipText', () {
    test('sınırdaki metin olduğu gibi kalır', () {
      expect(clipText('abcde', 5), 'abcde');
    });

    test('kırpınca sondaki boşluk atılır, işaret eklenir', () {
      expect(clipText('abc def ghi', 5), 'abc$clipMark');
      expect(clipText('abc def ghi', 6), 'abc d$clipMark');
    });

    test('vekil çifti bölünmez', () {
      // "😀" iki UTF-16 birimidir; kesme tam ortasına düşer.
      final text = 'abc😀def';
      final clipped = clipText(text, 5);
      expect(clipped, 'abc$clipMark');
      expect(clipped.length, lessThanOrEqualTo(5));
      // Kesme çiftten sonraya düşerse çift korunur.
      expect(clipText(text, 6), 'abc😀$clipMark');
    });
  });
}
