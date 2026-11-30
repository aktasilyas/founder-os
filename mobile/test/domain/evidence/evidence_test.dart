import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../../support/brief_fixture.dart';

final t0 = DateTime.utc(2026, 12, 1, 12);

Evidence ev(
  String id, {
  String ideaId = 'i1',
  Polarity polarity = Polarity.supports,
  Strength strength = Strength.medium,
  EvidenceKind kind = EvidenceKind.manual,
}) => Evidence(
  id: id,
  ideaId: ideaId,
  kind: kind,
  polarity: polarity,
  strength: strength,
  claim: 'iddia $id',
  sourceRef: 'kaynak $id',
  observedAt: t0,
  briefSuggestionId: kind == EvidenceKind.brief ? 's1' : null,
  createdAt: t0,
);

Idea idea(
  String id, {
  Importance importance = Importance.medium,
  DateTime? pooledAt,
}) => Idea(
  id: id,
  title: 'Fikir $id',
  pitch: '',
  importance: importance,
  status: IdeaStatus.pool,
  revisitAt: null,
  createdAt: t0,
  pooledAt: pooledAt ?? t0,
  researchStartedAt: null,
  decidedAt: null,
);

EvidenceDraft draft({
  String claim = 'Kullanıcılar fiyatı açık istiyor',
  String sourceRef = 'https://example.com/a',
  Polarity polarity = Polarity.supports,
}) => EvidenceDraft(
  kind: EvidenceKind.manual,
  polarity: polarity,
  strength: Strength.medium,
  claim: claim,
  sourceRef: sourceRef,
  observedAt: t0,
);

void main() {
  group('tekrar anahtarı: aynı anahtar', () {
    const base = 'https://example.com/yol/a?x=1&y=2';
    final same = <String, String>{
      'şema büyük harf': 'HTTPS://example.com/yol/a?x=1&y=2',
      'alan adı büyük harf': 'https://Example.COM/yol/a?x=1&y=2',
      'parça (#)': 'https://example.com/yol/a?x=1&y=2#bolum',
      'utm_* parametreleri':
          'https://example.com/yol/a?utm_source=x&x=1&utm_medium=y&y=2',
      'sondaki /': 'https://example.com/yol/a/?x=1&y=2',
      'baş ve sondaki boşluk': '  https://example.com/yol/a?x=1&y=2 ',
    };
    for (final MapEntry(:key, :value) in same.entries) {
      test(key, () {
        expect(
          evidenceDedupeKey(value, 'iddia', Polarity.supports),
          evidenceDedupeKey(base, 'iddia', Polarity.supports),
        );
      });
    }

    test('kök adreste sondaki / ve yalnız utm sorgusu', () {
      expect(
        normalizeSourceRef('https://Example.com/?utm_source=a'),
        'https://example.com',
      );
    });

    test('iddiada boşluk ve büyük harf farkı', () {
      expect(
        evidenceDedupeKey('k', '  Fiyat   NET\tdeğil ', Polarity.supports),
        evidenceDedupeKey('k', 'fiyat net değil', Polarity.supports),
      );
    });

    test('adres olmayan kaynak kırpılır, boşluklar teke iner', () {
      expect(
        normalizeSourceRef('  Kurucu   görüşmesi \n 3 '),
        'Kurucu görüşmesi 3',
      );
    });
  });

  group('tekrar anahtarı: ayrı anahtar', () {
    const base = 'https://example.com/yol/a?x=1&y=2';
    final different = <String, String>{
      'yol farkı': 'https://example.com/yol/b?x=1&y=2',
      'yolda büyük harf': 'https://example.com/Yol/a?x=1&y=2',
      'izleme dışı sorgu farkı': 'https://example.com/yol/a?x=1&y=3',
      'sorgu sırası': 'https://example.com/yol/a?y=2&x=1',
      'iki sondaki /': 'https://example.com/yol/a//?x=1&y=2',
    };
    for (final MapEntry(:key, :value) in different.entries) {
      test(key, () {
        expect(
          evidenceDedupeKey(value, 'iddia', Polarity.supports),
          isNot(evidenceDedupeKey(base, 'iddia', Polarity.supports)),
        );
      });
    }

    test('zıt yön ayrı anahtar verir', () {
      expect(
        evidenceDedupeKey(base, 'iddia', Polarity.contradicts),
        isNot(evidenceDedupeKey(base, 'iddia', Polarity.supports)),
      );
    });

    test('farklı iddia ayrı anahtar verir', () {
      expect(
        evidenceDedupeKey(base, 'iddia 1', Polarity.supports),
        isNot(evidenceDedupeKey(base, 'iddia 2', Polarity.supports)),
      );
    });
  });

  group('alan doğrulama', () {
    test('iddia 280 geçer, 281 reddedilir', () {
      expect(draft(claim: 'a' * 280).validated().claim.length, 280);
      expect(
        () => draft(claim: 'a' * 281).validated(),
        throwsA(
          isA<ValidationError>().having(
            (e) => e.field,
            'field',
            IdeaField.claim,
          ),
        ),
      );
    });

    test('kaynak 500 geçer, 501 reddedilir', () {
      expect(draft(sourceRef: 'k' * 500).validated().sourceRef.length, 500);
      expect(
        () => draft(sourceRef: 'k' * 501).validated(),
        throwsA(
          isA<ValidationError>().having(
            (e) => e.field,
            'field',
            IdeaField.sourceRef,
          ),
        ),
      );
    });

    test('sınır kırpılmış metne uygulanır', () {
      expect(draft(claim: '  ${'a' * 280}  ').validated().claim, 'a' * 280);
    });

    // R2: NUL ve sekme, satır sonu, satır başı dışındaki C0 denetim
    // karakterleri (U+0000–U+001F) iddiada ve kaynakta reddedilir.
    final controls = [
      for (var c = 0; c < 0x20; c++)
        if (c != 0x09 && c != 0x0A && c != 0x0D) c,
    ];
    for (final c in controls) {
      final hex = c.toRadixString(16).padLeft(4, '0').toUpperCase();
      final ch = String.fromCharCode(c);
      for (final (where, text) in [
        ('yalnız', ch),
        ('başta', '${ch}abc'),
        ('ortada', 'ab${ch}cd'),
        ('sonda', 'abc$ch'),
      ]) {
        test('U+$hex iddiada reddedilir ($where)', () {
          expect(
            () => draft(claim: text).validated(),
            throwsA(
              isA<ValidationError>().having(
                (e) => e.field,
                'field',
                IdeaField.claim,
              ),
            ),
          );
        });
        test('U+$hex kaynakta reddedilir ($where)', () {
          expect(
            () => draft(sourceRef: text).validated(),
            throwsA(
              isA<ValidationError>().having(
                (e) => e.field,
                'field',
                IdeaField.sourceRef,
              ),
            ),
          );
        });
      }
    }

    test('iç sekme, satır sonu ve satır başı geçerlidir', () {
      for (final text in ['a\tb', 'a\nb', 'a\r\nb']) {
        expect(draft(claim: text).validated().claim, text);
        expect(draft(sourceRef: text).validated().sourceRef, text);
      }
    });

    for (final blank in ['', '   ', '\n\t']) {
      test('boş iddia "${blank.length}" reddedilir', () {
        expect(
          () => draft(claim: blank).validated(),
          throwsA(isA<ValidationError>()),
        );
      });
      test('boş kaynak "${blank.length}" reddedilir', () {
        expect(
          () => draft(sourceRef: blank).validated(),
          throwsA(isA<ValidationError>()),
        );
      });
    }
  });

  group('özet ve puan', () {
    test('güçlü destek, orta ve zayıf çelişki: 3 − 2 − 1 = 0', () {
      final s = summarize([
        ev('a', strength: Strength.strong),
        ev('b', polarity: Polarity.contradicts),
        ev('c', polarity: Polarity.contradicts, strength: Strength.weak),
      ]);
      expect(s, const EvidenceSummary(supports: 1, contradicts: 2, score: 0));
    });

    test('kanıtsız özet sıfırdır', () {
      expect(summarize(const []), EvidenceSummary.empty);
    });

    test('aynı kaynak ve iddia zıt yönle: iki sırada da puan aynı', () {
      final a = ev('a', strength: Strength.strong);
      final b = ev(
        'b',
        polarity: Polarity.contradicts,
        strength: Strength.weak,
      );
      expect(summarize([a, b]), summarize([b, a]));
      expect(summarize([a, b]).score, 2);
    });
  });

  group('rankIdeas', () {
    final a = idea('a', importance: Importance.low);
    final b = idea('b', importance: Importance.high);
    final c = idea('c', importance: Importance.high);
    final summaries = {
      'a': const EvidenceSummary(supports: 2, contradicts: 0, score: 5),
      'b': const EvidenceSummary(supports: 1, contradicts: 0, score: 1),
    };

    test('üç giriş sırasında aynı sonuç', () {
      for (final order in [
        [a, b, c],
        [c, b, a],
        [b, a, c],
      ]) {
        expect(rankIdeas(order, summaries).map((i) => i.id), ['a', 'b', 'c']);
      }
    });

    test('özeti olmayan fikir 0 sayılır', () {
      final neg = {
        ...summaries,
        'b': const EvidenceSummary(supports: 0, contradicts: 1, score: -1),
      };
      expect(rankIdeas([a, b, c], neg).map((i) => i.id), ['a', 'c', 'b']);
    });

    test('puan eşitse önem, sonra eski pooledAt', () {
      final older = idea('z', pooledAt: t0.subtract(const Duration(days: 1)));
      final newer = idea('y');
      final high = idea(
        'x',
        pooledAt: t0.add(const Duration(days: 3)),
        importance: Importance.high,
      );
      expect(rankIdeas([newer, older, high], const {}).map((i) => i.id), [
        'x',
        'z',
        'y',
      ]);
    });

    test('puan, önem ve tarih eşitse id belirler', () {
      expect(
        rankIdeas([idea('q'), idea('m'), idea('p')], const {}).map((i) => i.id),
        ['m', 'p', 'q'],
      );
    });
  });

  group('evidenceFromBrief', () {
    Map<String, Object?> signal({
      Object? claim = 'Ekipler açık fiyat istiyor',
      Object? url = 'https://forum.example.com/t/1',
      Object? at = '2026-11-24',
      Object? strength = 'strong',
    }) => {
      'sourceUrl': ?url,
      'accessedAt': ?at,
      'claim': ?claim,
      'strength': ?strength,
    };
    Map<String, Object?> complaint({
      Object? theme = 'Fiyat',
      Object? paraphrase = 'Teklif almak zor',
      Object? url = 'https://reviews.example.com/r',
      Object? at = '2026-11-25',
    }) => {
      'sourceUrl': ?url,
      'accessedAt': ?at,
      'theme': ?theme,
      'paraphrase': ?paraphrase,
    };
    BriefEvidence fromJson({
      List<Object?> signals = const [],
      List<Object?> complaints = const [],
    }) => evidenceFromBrief(
      briefJson(
        'i1',
        over: {'demandSignals': signals, 'complaints': complaints},
      ),
      's1',
    );

    test('boş demandSignals ve complaints kayıt üretmez', () {
      final r = fromJson();
      expect(r.drafts, isEmpty);
      expect(r.rejected, 0);
    });

    test('talep sinyali kendi gücüyle, şikâyet zayıf; ikisi de destekler', () {
      final r = fromJson(signals: [signal()], complaints: [complaint()]);
      expect(r.rejected, 0);
      expect(
        r.drafts.map(
          (d) => (
            d.kind,
            d.polarity,
            d.strength,
            d.claim,
            d.sourceRef,
            d.observedAt,
            d.briefSuggestionId,
          ),
        ),
        [
          (
            EvidenceKind.brief,
            Polarity.supports,
            Strength.strong,
            'Ekipler açık fiyat istiyor',
            'https://forum.example.com/t/1',
            DateTime.utc(2026, 11, 24),
            's1',
          ),
          (
            EvidenceKind.brief,
            Polarity.supports,
            Strength.weak,
            'Fiyat: Teklif almak zor',
            'https://reviews.example.com/r',
            DateTime.utc(2026, 11, 25),
            's1',
          ),
        ],
      );
      expect(r.drafts.every((d) => d.observedAt.isUtc), isTrue);
    });

    test('artık yıl: 2028-02-29 geçerli, UTC gün başı', () {
      final r = fromJson(signals: [signal(at: '2028-02-29')]);
      expect(r.drafts.single.observedAt, DateTime.utc(2028, 2, 29));
      expect(r.rejected, 0);
    });

    final badDates = <String, Object?>{
      'olmayan gün 2026-02-31': '2026-02-31',
      'artık olmayan yıl 2026-02-29': '2026-02-29',
      'ay 13': '2026-13-01',
      'gün 00': '2026-11-00',
      'tek haneli ay': '2026-1-05',
      'saatli': '2026-11-24T00:00:00Z',
      'boş': '',
      'metin değil': 20261124,
      'eksik': null,
    };
    for (final MapEntry(:key, :value) in badDates.entries) {
      test('bozuk tarih atlanır, kardeş satır kalır: $key', () {
        final r = fromJson(
          signals: [
            signal(at: value),
            signal(claim: 'Kardeş'),
          ],
          complaints: [complaint(at: value)],
        );
        expect(r.drafts.map((d) => d.claim), ['Kardeş']);
        expect(r.rejected, 2);
      });
    }

    test('boş şikâyet kanıt olmaz', () {
      final r = fromJson(
        complaints: [
          complaint(paraphrase: '   '),
          complaint(paraphrase: null),
          complaint(),
        ],
      );
      expect(r.drafts.map((d) => d.claim), ['Fiyat: Teklif almak zor']);
      expect(r.rejected, 2);
    });

    test('teması boş şikâyetin iddiası yalnız açıklamadır', () {
      final r = fromJson(
        complaints: [
          complaint(theme: '  ', paraphrase: '  Teklif almak zor '),
          complaint(theme: null, paraphrase: 'Destek yavaş'),
        ],
      );
      expect(r.drafts.map((d) => d.claim), [
        'Teklif almak zor',
        'Destek yavaş',
      ]);
      expect(r.rejected, 0);
    });

    test('iddiası boş talep sinyali kanıt olmaz', () {
      final r = fromJson(
        signals: [
          signal(claim: ''),
          signal(claim: ' \t '),
          signal(claim: null),
        ],
      );
      expect(r.drafts, isEmpty);
      expect(r.rejected, 3);
    });

    test('kaynağı tam http(s) adresi olmayan satır atlanır', () {
      final r = fromJson(
        signals: [
          signal(url: 'Görüşme notu'),
          signal(url: 'ftp://example.com/a'),
          signal(url: 'https://'),
          signal(url: null),
        ],
        complaints: [complaint(url: 'example.com/r')],
      );
      expect(r.drafts, isEmpty);
      expect(r.rejected, 5);
    });

    test('bilinmeyen ya da eksik güç zayıf sayılıp puanlanmaz, atlanır', () {
      final r = fromJson(
        signals: [
          signal(strength: 'huge'),
          signal(strength: null),
          signal(),
        ],
      );
      expect(r.drafts.map((d) => d.strength), [Strength.strong]);
      expect(r.rejected, 2);
    });

    test('nesne olmayan liste öğesi atlanır', () {
      final r = fromJson(signals: ['metin', 3, signal()], complaints: [null]);
      expect(r.drafts, hasLength(1));
      expect(r.rejected, 3);
    });

    test('bozuk dosya hata atmaz', () {
      for (final json in <Object?>[null, 'x', 3, const <Object?>[]]) {
        final r = evidenceFromBrief(json, 's1');
        expect(r.drafts, isEmpty);
        expect(r.rejected, 0);
      }
      final r = evidenceFromBrief({'demandSignals': 'liste değil'}, 's1');
      expect(r.drafts, isEmpty);
      expect(r.rejected, 0);
    });
  });
}
