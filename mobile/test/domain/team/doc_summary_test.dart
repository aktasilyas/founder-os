import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/doc_summary.dart';

const scopeDoc = '''
## Öneri
Öneri: go
Araştırma talebi doğruluyor; kapsam dar tutulabilir.

## Platform ve teknoloji
Flutter, cihazda saklama.

## v1 kapsamı
- Not ekle: kullanıcı bir not yazıp kaydeder.
- Notları listele: kayıtlı notları görür.
- Not sil: bir notu kalıcı olarak siler.
- Not ara: başlıkta arar.
- Notu paylaş: metni dışarı gönderir.

## Kapsam dışı
Hesaplar.

## KVKK ve riskler
Veri cihazda.

## İlk özellik
Not listesi ekranı ve iskelet.

### Kabul ölçütleri
- Liste boşken ipucu görünür.
''';

const reviewDoc = '''
## Hüküm
Hüküm: birleştirilebilir

## Kabul ölçütleri
Hepsi karşılanıyor.

## Bulgular
Bulgu yok

## Doğrulanamayan
Testlerin geçtiği.
''';

const developDoc = '''
## Yapılan
- İskelet kuruldu (pubspec.yaml)
- Liste ekranı yazıldı
- Boş durum eklendi
- Dördüncü madde
- Beşinci madde

## Kabul ölçütleri
Karşılandı.
''';

void main() {
  group('scopeSummary', () {
    test('rol biçimine uyan belge', () {
      final s = scopeSummary(scopeDoc);
      expect(s.recommendation, Recommendation.go);
      expect(s.scope, [
        'Not ekle: kullanıcı bir not yazıp kaydeder.',
        'Notları listele: kayıtlı notları görür.',
        'Not sil: bir notu kalıcı olarak siler.',
      ]);
      expect(s.firstFeature, 'Not listesi ekranı ve iskelet.');
    });

    final recommendations = <String, Recommendation?>{
      '## Öneri\nÖneri: go': Recommendation.go,
      '## Öneri\nÖneri: no-go\nGerekçe.': Recommendation.noGo,
      '## Öneri\nÖneri: belirsiz': Recommendation.unclear,
      '## Öneri\n**Öneri: go**': Recommendation.go,
      '## Öneri\n**Öneri:** no-go': Recommendation.noGo,
      '## Öneri\n- Öneri: Go': Recommendation.go,
      '## Öneri\nÖneri: NO-GO': Recommendation.noGo,
      '## Öneri\nÖneri: no go': Recommendation.noGo,
      '## Öneri\nÖneri: bilmiyorum': null,
      '## Öneri\nBence olur.': null,
      '# Kapsam\nÖneri: go\n': Recommendation.go,
    };
    recommendations.forEach((doc, expected) {
      test('öneri: ${doc.replaceAll('\n', ' | ')}', () {
        expect(scopeSummary(doc).recommendation, expected);
      });
    });

    // Review Focus 1: başlık türevleri.
    final headings = <String>[
      '##v1 kapsamı',
      '## v1 kapsamı:',
      '### v1 kapsamı',
      '## V1 KAPSAMI',
      '## **v1 kapsamı**',
      '#  v1 kapsamı  ',
    ];
    for (final h in headings) {
      test('başlık türevi: $h', () {
        final s = scopeSummary('$h\n- bir\n- iki\n');
        expect(s.scope, ['bir', 'iki']);
      });
    }

    test('Türkçe büyük harf: İLK ÖZELLİK', () {
      expect(scopeSummary('## İLK ÖZELLİK\nİskelet.').firstFeature, 'İskelet.');
    });

    test('5 maddeden ilk 3', () {
      final s = scopeSummary(
        '## v1 kapsamı\n1. a\n2. b\n3. c\n4. d\n5. e\n\n## Kapsam dışı\nx',
      );
      expect(s.scope, ['a', 'b', 'c']);
    });

    test('madde işaretsiz satırlar da madde sayılır', () {
      final s = scopeSummary('## v1 kapsamı\nbir\n\niki\nüç\ndört');
      expect(s.scope, ['bir', 'iki', 'üç']);
    });

    test('ilk özellik en çok 80 karakter', () {
      final s = scopeSummary('## İlk özellik\n${'a' * 200}');
      expect(s.firstFeature!.length, lessThanOrEqualTo(80));
      expect(s.firstFeature, startsWith('aaaa'));
    });

    test('başlıklar yoksa parçalar boş, istisna yok', () {
      final s = scopeSummary('Merhaba\nBu bir belge.');
      expect(s.recommendation, isNull);
      expect(s.scope, isEmpty);
      expect(s.firstFeature, isNull);
    });

    test('başlık var ama altı boş', () {
      final s = scopeSummary('## v1 kapsamı\n\n## İlk özellik\n');
      expect(s.scope, isEmpty);
      expect(s.firstFeature, isNull);
    });

    test('boş ve null belge', () {
      for (final doc in <String?>[null, '', '   \n\n', '#', '##', '## ']) {
        final s = scopeSummary(doc);
        expect(s.recommendation, isNull, reason: '$doc');
        expect(s.scope, isEmpty);
        expect(s.firstFeature, isNull);
      }
    });

    test('CRLF satır sonu', () {
      final s = scopeSummary(
        '## Öneri\r\nÖneri: go\r\n## v1 kapsamı\r\n- a\r\n',
      );
      expect(s.recommendation, Recommendation.go);
      expect(s.scope, ['a']);
    });
  });

  group('mergeSummary', () {
    test('rol biçimine uyan belgeler', () {
      final m = mergeSummary(
        reviewMarkdown: reviewDoc,
        developMarkdown: developDoc,
        verifyPassed: true,
      );
      expect(m.verdict, Verdict.mergeable);
      expect(m.verifyPassed, isTrue);
      expect(m.built, [
        'İskelet kuruldu (pubspec.yaml)',
        'Liste ekranı yazıldı',
        'Boş durum eklendi',
      ]);
      expect(m.finding, isNull);
    });

    final verdicts = <String, Verdict?>{
      '## Hüküm\nHüküm: birleştirilebilir': Verdict.mergeable,
      '## Hüküm\nHüküm: düzeltme gerekli': Verdict.needsFix,
      '## Hüküm\n**Hüküm: düzeltme gerekli**': Verdict.needsFix,
      '##Hüküm\nHüküm: Birleştirilebilir.': Verdict.mergeable,
      '## HÜKÜM:\nHüküm: BİRLEŞTİRİLEBİLİR': Verdict.mergeable,
      '## Hüküm\nHüküm: belki': null,
      '## Hüküm\n': null,
    };
    verdicts.forEach((doc, expected) {
      test('hüküm: ${doc.replaceAll('\n', ' | ')}', () {
        expect(mergeSummary(reviewMarkdown: doc).verdict, expected);
      });
    });

    final findings = <String, String?>{
      '## Bulgular\nBulgu yok': null,
      '## Bulgular\nBulgu yok.': null,
      '## Bulgular\n**Bulgu yok**': null,
      '## Bulgular\n\n': null,
      '## Bulgular\n- Kritik: şifre günlüğe yazılıyor (lib/a.dart:3)\n- Küçük':
          'Kritik: şifre günlüğe yazılıyor (lib/a.dart:3)',
      '## Bulgular\n### Kritik\n1. Veri kaybı olabilir\n':
          'Veri kaybı olabilir',
      '## Bulgular\nTek satırlık bulgu': 'Tek satırlık bulgu',
    };
    findings.forEach((doc, expected) {
      test('bulgu: ${doc.replaceAll('\n', ' | ')}', () {
        expect(mergeSummary(reviewMarkdown: doc).finding, expected);
      });
    });

    test('Bulgular başlığı yoksa bulgu yok', () {
      expect(mergeSummary(reviewMarkdown: '## Hüküm\nx').finding, isNull);
    });

    test('doğrulama durumu olduğu gibi geçer', () {
      expect(mergeSummary().verifyPassed, isNull);
      expect(mergeSummary(verifyPassed: false).verifyPassed, isFalse);
    });

    test('belgeler null ya da boş: istisna yok', () {
      for (final doc in <String?>[null, '', '\n\n', '##']) {
        final m = mergeSummary(reviewMarkdown: doc, developMarkdown: doc);
        expect(m.verdict, isNull, reason: '$doc');
        expect(m.built, isEmpty);
        expect(m.finding, isNull);
      }
    });
  });

  group('düzeltmeler', () {
    test('çitli kod bloğundaki # satırı başlık sayılmaz', () {
      const doc = '## Yapılan\n- a\n```sh\n# yorum\n```\n- b\n## Sonraki\n- y';
      expect(sectionItems(doc, 'Yapılan'), ['a', 'b']);
    });

    test('çitin içindeki başlık hedef olarak bulunmaz', () {
      const doc = '```\n## Yapılan\n- x\n```\n';
      expect(sectionItems(doc, 'Yapılan'), isEmpty);
    });

    test('büyük ASCII I: noktalı ve noktasız i eşleşir', () {
      expect(
        mergeSummary(reviewMarkdown: 'HÜKÜM: BIRLEŞTIRILEBILIR').verdict,
        Verdict.mergeable,
      );
      expect(
        mergeSummary(reviewMarkdown: '## HÜKÜM\nHüküm: DÜZELTME GEREKLI')
            .verdict,
        Verdict.needsFix,
      );
      expect(scopeSummary('## ILK ÖZELLIK\nİskelet.').firstFeature, 'İskelet.');
    });
  });

  group('sectionItems', () {
    test('max parametresi', () {
      expect(sectionItems('## A\n- 1\n- 2\n- 3\n- 4', 'A', max: 2), ['1', '2']);
      expect(sectionItems('## A\n- 1\n- 2\n- 3\n- 4', 'A'), ['1', '2', '3']);
    });

    test('başlık bulunamazsa boş', () {
      expect(sectionItems('## A\n- 1', 'B'), isEmpty);
    });

    test('bölüm bir sonraki aynı düzeyli başlıkta biter', () {
      expect(sectionItems('## A\n- 1\n## B\n- 2', 'A'), ['1']);
    });

    test('alt başlık bölümü bitirmez, kendisi madde olmaz', () {
      expect(sectionItems('## A\n### alt\n- 1\n## B', 'A'), ['1']);
    });

    test('kalın işaretleri ve tırnakları temizler', () {
      expect(sectionItems('## A\n- **Kalın** yazı', 'A'), ['Kalın yazı']);
    });

    test('max sıfır ya da negatif boş döner', () {
      expect(sectionItems('## A\n- 1', 'A', max: 0), isEmpty);
    });
  });

  // A38 madde 6: özet satırında satır içi Markdown işareti ham görünmez.
  group('satır içi Markdown', () {
    String item(String line) => sectionItems('## A\n- $line', 'A').single;

    final stripped = <String, String>{
      // Ters tırnak.
      '`flutter test` geçti': 'flutter test geçti',
      'Dosyalar: `lib/main.dart` ve `pubspec.yaml`':
          'Dosyalar: lib/main.dart ve pubspec.yaml',
      // Kalın.
      '**Kalın** yazı': 'Kalın yazı',
      '__Kalın__ yazı': 'Kalın yazı',
      // Eğik.
      '*Eğik* yazı': 'Eğik yazı',
      '_Eğik_ yazı': 'Eğik yazı',
      'Liste *çok önemli*, kalanı _sonra_.': 'Liste çok önemli, kalanı sonra.',
      // Bağlantı.
      '[Kılavuz](https://ornek.test/kilavuz) okundu': 'Kılavuz okundu',
      'bkz. [not](docs/not.md).': 'bkz. not.',
      // Karma, iç içe olmayan.
      '**Liste** ekranı `lib/list.dart` içinde; bkz. [kılavuz](docs/k.md), '
              '*taslak*':
          'Liste ekranı lib/list.dart içinde; bkz. kılavuz, taslak',
      // Bağlantı metni kod olabilir.
      '[`README`](README.md) güncellendi': 'README güncellendi',
      // Çift ters tırnak ve görsel.
      '``a`b`` kaldı': 'a`b kaldı',
      '![Ekran](ekran.png) eklendi': 'Ekran eklendi',
    };
    stripped.forEach((line, expected) {
      test('temizlenir: $line', () => expect(item(line), expected));
    });

    final untouched = <String>[
      'snake_case_ad değişmez',
      '2*3 = 6',
      '2 * 3 * 4',
      'a_b ve c_d',
      '_özel alan ve alan_adı',
      'Fiyat 5* ve 6*',
      'yalnız * işareti',
      'köşeli [parantez] ve (ayraç)',
    ];
    for (final line in untouched) {
      test('değişmez: $line', () => expect(item(line), line));
    }

    test('ters tırnak içindeki işaretler metindir', () {
      expect(item('`__init__.py` ve `a*b*c`'), '__init__.py ve a*b*c');
      expect(item('`snake_case_ad` eklendi'), 'snake_case_ad eklendi');
    });

    test('madde işaretsiz satırda da temizlenir', () {
      expect(sectionItems('## A\n`kod` ve *eğik*', 'A'), ['kod ve eğik']);
    });

    test('D4 ve D5 özetleri: maddeler, ilk özellik ve bulgu', () {
      final s = scopeSummary(
        '## v1 kapsamı\n- `Not ekle`: *hızlı* kayıt\n\n'
        '## İlk özellik\n**Liste** ekranı (`lib/list.dart`)',
      );
      expect(s.scope, ['Not ekle: hızlı kayıt']);
      expect(s.firstFeature, 'Liste ekranı (lib/list.dart)');
      final m = mergeSummary(
        reviewMarkdown:
            '## Bulgular\n- **Kritik:** `lib/a.dart` içinde [hata](x.md)',
        developMarkdown: '## Yapılan\n- `pubspec.yaml` güncellendi',
      );
      expect(m.finding, 'Kritik: lib/a.dart içinde hata');
      expect(m.built, ['pubspec.yaml güncellendi']);
    });

    test('kırpma temizlenmiş metne uygulanır (80 karakter)', () {
      final s = scopeSummary('## İlk özellik\n`${'a' * 200}`');
      expect(s.firstFeature, '${'a' * 79}…');
    });

    test('kod bloğu satırı mevcut kuralla kalır', () {
      const doc = '## A\n```\nx = `a` + [b](c) * *d*\n```\n';
      expect(sectionItems(doc, 'A'), ['x = `a` + [b](c) * *d*']);
    });

    test('tablo satırı mevcut kuralla kalır', () {
      const doc = '## A\n| `a` | *b* | **c** |\n';
      expect(sectionItems(doc, 'A'), ['| `a` | *b* | c |']);
    });
  });
}
