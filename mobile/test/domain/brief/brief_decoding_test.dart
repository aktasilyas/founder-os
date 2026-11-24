import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_decoding.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/domain/brief/research_brief.dart';

const _src = {'sourceUrl': 'https://example.com/a', 'accessedAt': '2026-12-01'};

final Map<String, Object?> _full = {
  'ideaId': 'i1',
  'summary': 'Özet',
  'problem': {
    'who': 'w',
    'pain': 'p',
    'currentAlternatives': ['Excel'],
  },
  'demandSignals': [
    {'claim': 'c', 'strength': 'strong', ..._src},
  ],
  'trends': [
    {'term': 't', 'direction': 'up', ..._src},
  ],
  'competitors': [
    {
      'name': 'A',
      'pricing': '9 \$',
      'gaps': ['g'],
      ..._src,
    },
    {'name': 'B', 'gaps': <Object?>[], ..._src},
  ],
  'complaints': [
    {'theme': 'th', 'paraphrase': 'pa', ..._src},
  ],
  'regulatory': [
    {'topic': 'KVKK', 'risk': 'r', 'mitigation': 'm', ..._src},
  ],
  'platformOptions': [
    {'platform': 'mobil', 'why': 'y', 'tradeoff': 'to'},
  ],
  'risks': ['r1'],
  'openQuestions': ['q1'],
  'recommendation': {
    'verdict': 'no_go',
    'rationale': 'r',
    'confidence': 'high',
  },
  'searchLog': ['s1'],
};

void main() {
  test('geçerli dosyada parseBrief ile aynı modeli verir', () {
    final strict = (parseBrief(_full) as BriefParsed).brief;
    final stored = decodeStoredBrief(jsonDecode(jsonEncode(strict.toJson())));
    expect(stored, strict);
  });

  test('kuralların reddettiği değerler olduğu gibi okunur, hata atılmaz', () {
    final b = decodeStoredBrief({
      ..._full,
      'summary': '  ',
      'demandSignals': [
        {
          'sourceUrl': 'https://ornek',
          'accessedAt': 'dün',
          'claim': '',
          'strength': 'çok',
        },
      ],
      'trends': [
        {'term': 't', 'direction': 'yukarı'},
      ],
      'recommendation': {'verdict': 'belki', 'confidence': 5},
    });
    expect(b.summary, '  ');
    expect(b.demandSignals.single.sourceUrl, 'https://ornek');
    expect(b.demandSignals.single.accessedAt, 'dün');
    expect(b.demandSignals.single.strength, Strength.weak);
    expect(b.trends.single.direction, TrendDirection.unknown);
    expect(b.trends.single.sourceUrl, '');
    expect(b.recommendation.verdict, BriefVerdict.park);
    expect(b.recommendation.rationale, '');
    expect(b.recommendation.confidence, Confidence.low);
  });

  test('yanlış türler boş değere düşer', () {
    for (final input in <Object?>[null, 'metin', 3, <Object?>[]]) {
      final b = decodeStoredBrief(input);
      expect(b.ideaId, '');
      expect(b.competitors, isEmpty);
      expect(b.recommendation.verdict, BriefVerdict.park);
    }
    final b = decodeStoredBrief({
      ..._full,
      'competitors': [
        'yanlış',
        {'name': 7, 'pricing': 9, 'gaps': 'g'},
      ],
      'risks': ['r', 3, null],
      'searchLog': 'tek',
    });
    expect(b.competitors.single.name, '');
    expect(b.competitors.single.pricing, isNull);
    expect(b.competitors.single.gaps, isEmpty);
    expect(b.risks, ['r']);
    expect(b.searchLog, isEmpty);
  });
}
