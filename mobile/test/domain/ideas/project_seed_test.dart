import 'package:flutter_test/flutter_test.dart';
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
