import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/domain/brief/research_brief.dart';

const src = {'sourceUrl': 'https://example.com/a', 'accessedAt': '2026-12-01'};

Map<String, Object?> valid([Map<String, Object?> over = const {}]) => {
  'ideaId': 'i1',
  'summary': 'Ajanslar geciken faturayı elle takip ediyor.',
  'problem': {
    'who': 'Küçük ajans kurucuları',
    'pain': 'Geciken fatura',
    'currentAlternatives': ['Excel'],
  },
  'demandSignals': [
    {'claim': 'c', 'strength': 'weak', ...src},
  ],
  'trends': <Object?>[],
  'competitors': [
    {
      'name': 'A',
      'gaps': ['g'],
      ...src,
    },
    {'name': 'B', 'pricing': '9 \$', 'gaps': <Object?>[], ...src},
  ],
  'complaints': <Object?>[],
  'regulatory': <Object?>[],
  'platformOptions': <Object?>[],
  'risks': <Object?>[],
  'openQuestions': <Object?>[],
  'recommendation': {
    'verdict': 'park',
    'rationale': 'Talep işareti zayıf',
    'confidence': 'low',
  },
  'searchLog': ['invoice reminder alternatives'],
  ...over,
};

List<String> paths(Object? input) => switch (parseBrief(input)) {
  BriefParsed() => [],
  BriefInvalid(:final issues) => [for (final i in issues) i.path],
};

ResearchBrief parsed(Object? input) => switch (parseBrief(input)) {
  BriefParsed(:final brief) => brief,
  BriefInvalid(:final issues) => throw StateError('beklenmedik: $issues'),
};

Map<String, Object?> competitor(String url, [String name = 'A']) => {
  'name': name,
  'gaps': <Object?>[],
  'sourceUrl': url,
  'accessedAt': '2026-12-01',
};

void main() {
  test('geçerli dosya ayrıştırılır', () {
    expect(parseBrief(valid()), isA<BriefParsed>());
  });

  for (final (name, over, path) in <(String, Map<String, Object?>, String)>[
    ('boş özet', {'summary': '  '}, 'summary'),
    (
      'javascript: linki',
      {
        'competitors': [competitor('javascript:alert(1)')],
      },
      'competitors.0.sourceUrl',
    ),
    (
      'data: linki',
      {
        'demandSignals': [
          {
            'claim': 'c',
            'strength': 'weak',
            'sourceUrl': 'data:text/html,x',
            'accessedAt': '2026-12-01',
          },
        ],
      },
      'demandSignals.0.sourceUrl',
    ),
    (
      'yanlış tarih biçimi',
      {
        'demandSignals': [
          {
            'claim': 'c',
            'strength': 'weak',
            'sourceUrl': 'https://e.com',
            'accessedAt': '01.12.2026',
          },
        ],
      },
      'demandSignals.0.accessedAt',
    ),
    (
      'bilinmeyen karar',
      {
        'recommendation': {
          'verdict': 'evet',
          'rationale': 'r',
          'confidence': 'low',
        },
      },
      'recommendation.verdict',
    ),
    (
      'boş öneri gerekçesi',
      {
        'recommendation': {
          'verdict': 'go',
          'rationale': ' ',
          'confidence': 'low',
        },
      },
      'recommendation.rationale',
    ),
  ]) {
    test('şema reddeder: $name', () {
      expect(paths(valid(over)), contains(path));
    });
  }

  test('nesne olmayan girdi reddedilir', () {
    expect(parseBrief('merhaba'), isA<BriefInvalid>());
    expect(parseBrief(null), isA<BriefInvalid>());
    expect(
      parseBrief(null),
      const BriefInvalid([BriefIssue('', 'Nesne olmalı')]),
    );
  });

  test('validateBrief: fikir araştırmada olmalı', () {
    final brief = parsed(valid());
    expect(validateBrief(brief, ['i1']), isEmpty);
    expect(validateBrief(brief, ['baska']), const [
      BriefIssue('ideaId', 'Bu fikir araştırmada değil'),
    ]);
  });

  test('validateBrief: en az 2 rakip ya da en az 3 sorgu', () {
    final one = [competitor('https://example.com/a')];
    final few = parsed(
      valid({
        'competitors': one,
        'searchLog': ['q1', 'q2'],
      }),
    );
    expect(validateBrief(few, ['i1']), const [
      BriefIssue(
        'competitors',
        'En az 2 rakip ya da en az 3 arama sorgusu gerekli',
      ),
    ]);
    final enough = parsed(
      valid({
        'competitors': one,
        'searchLog': ['q1', 'q2', 'q3'],
      }),
    );
    expect(validateBrief(enough, ['i1']), isEmpty);
  });

  test('validateBrief: iki kural birlikte, web sırasıyla', () {
    final few = parsed(
      valid({'competitors': <Object?>[], 'searchLog': <Object?>[]}),
    );
    expect(validateBrief(few, const <String>[]), const [
      BriefIssue('ideaId', 'Bu fikir araştırmada değil'),
      BriefIssue(
        'competitors',
        'En az 2 rakip ya da en az 3 arama sorgusu gerekli',
      ),
    ]);
  });

  for (final (name, url) in [
    ('yalnız şema', 'https://'),
    ('noktasız alan adı', 'https://ornek'),
    ('boşluklu adres', 'https://ornek .com/a'),
    ('şemasız', 'ornek.com/a'),
  ]) {
    test('kaynak linki tam adres olmalı: $name', () {
      expect(
        paths(
          valid({
            'competitors': [competitor(url)],
          }),
        ),
        contains('competitors.0.sourceUrl'),
      );
    });
  }

  test('tam adres kabul edilir', () {
    final ok = [
      competitor('http://sub.ornek.com.tr/yol?x=1#b'),
      competitor('https://news.ycombinator.com/item?id=1', 'B'),
    ];
    expect(parseBrief(valid({'competitors': ok})), isA<BriefParsed>());
  });

  test('özel mesajlar web ile birebir', () {
    final r = parseBrief(
      valid({
        'summary': ' ',
        'competitors': [
          {
            'name': 'A',
            'gaps': <Object?>[],
            'sourceUrl': 'ornek.com',
            'accessedAt': '1.12.2026',
          },
        ],
        'recommendation': {
          'verdict': 'go',
          'rationale': '',
          'confidence': 'low',
        },
      }),
    );
    expect((r as BriefInvalid).issues, const [
      BriefIssue('summary', 'Özet boş olamaz'),
      BriefIssue(
        'competitors.0.sourceUrl',
        'Kaynak linki http(s) ile başlayan tam bir adres olmalı',
      ),
      BriefIssue(
        'competitors.0.accessedAt',
        'Erişim tarihi YYYY-AA-GG biçiminde olmalı',
      ),
      BriefIssue('recommendation.rationale', 'Öneri gerekçesi boş olamaz'),
    ]);
  });

  test('tür hataları Türkçe ve yolları web ile aynı', () {
    final r = parseBrief({
      ...valid(),
      'competitors': [
        {
          'name': 3,
          'gaps': 'x',
          'sourceUrl': 'https://e.com',
          'accessedAt': '2026-12-01',
        },
      ],
      'trends': null,
    });
    expect(
      (r as BriefInvalid).issues,
      containsAll(const [
        BriefIssue('competitors.0.name', 'Metin olmalı'),
        BriefIssue('competitors.0.gaps', 'Liste olmalı'),
        BriefIssue('trends', 'Liste olmalı'),
      ]),
    );
  });

  test('eksik alan ve geçersiz seçenek', () {
    final input = valid({
      'demandSignals': [
        {'claim': 'c', 'strength': 'çok', ...src},
      ],
      'problem': 'x',
      'risks': [1],
    })..remove('summary');
    final r = parseBrief(input) as BriefInvalid;
    expect(r.issues, const [
      BriefIssue('summary', 'Alan eksik'),
      BriefIssue('problem', 'Nesne olmalı'),
      BriefIssue(
        'demandSignals.0.strength',
        'Şunlardan biri olmalı: weak, medium, strong',
      ),
      BriefIssue('risks.0', 'Metin olmalı'),
    ]);
  });

  test('pricing isteğe bağlı; varsa metin olmalı', () {
    final withNull = valid({
      'competitors': [
        {...competitor('https://e.com'), 'pricing': null},
        competitor('https://e.com', 'B'),
      ],
    });
    expect(
      parseBrief(withNull),
      const BriefInvalid([BriefIssue('competitors.0.pricing', 'Metin olmalı')]),
    );
    final brief = parsed(valid());
    expect(brief.competitors[0].pricing, isNull);
    expect(brief.competitors[1].pricing, '9 \$');
    expect(brief.competitors[0].toJson().containsKey('pricing'), isFalse);
  });

  test('bilinmeyen alanlar yok sayılır, toJson onları içermez', () {
    final input = valid({
      'extra': 1,
      'problem': {
        'who': 'w',
        'pain': 'p',
        'currentAlternatives': <Object?>[],
        'fazla': true,
      },
    });
    final brief = parsed(input);
    final json = brief.toJson();
    expect(json.keys.toSet(), {
      'ideaId',
      'summary',
      'problem',
      'demandSignals',
      'trends',
      'competitors',
      'complaints',
      'regulatory',
      'platformOptions',
      'risks',
      'openQuestions',
      'recommendation',
      'searchLog',
    });
    expect((json['problem']! as Map).keys.toSet(), {
      'who',
      'pain',
      'currentAlternatives',
    });
  });

  test('toJson ile parseBrief gidiş dönüşü aynı dosyayı verir', () {
    final full = valid({
      'trends': [
        {'term': 't', 'direction': 'up', ...src},
      ],
      'complaints': [
        {'theme': 'th', 'paraphrase': 'pa', ...src},
      ],
      'regulatory': [
        {'topic': 'KVKK', 'risk': 'r', 'mitigation': 'm', ...src},
      ],
      'platformOptions': [
        {'platform': 'web', 'why': 'w', 'tradeoff': 't'},
      ],
      'risks': ['r1'],
      'openQuestions': ['q1'],
      'recommendation': {
        'verdict': 'no_go',
        'rationale': 'r',
        'confidence': 'high',
      },
    });
    final brief = parsed(full);
    expect(brief.recommendation.verdict, BriefVerdict.noGo);
    final again = parsed(jsonDecode(jsonEncode(brief.toJson())));
    expect(again, brief);
    expect(again.hashCode, brief.hashCode);
    expect(again.toJson(), full);
  });
}
