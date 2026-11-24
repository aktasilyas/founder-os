import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_extraction.dart';

const bom = '﻿';

void main() {
  for (final (name, raw, expected) in <(String, String, Extraction)>[
    ('düz JSON', '{"a": 1}', const Extracted({'a': 1})),
    ('baştaki boşlukla düz JSON', '\n  {"a": 1}\n', const Extracted({'a': 1})),
    ('BOM\'lu JSON', '$bom{"a": 1}', const Extracted({'a': 1})),
    (
      'açıklama + ```json bloğu + sonrası',
      'İşte dosya:\n\n```json\n{"a": 1}\n```\n\nKararı sen ver.',
      const Extracted({'a': 1}),
    ),
    (
      'iki blok: ilki alınır',
      'Önce:\n```json\n{"a": 1}\n```\nSonra:\n```json\n{"a": 2}\n```\n',
      const Extracted({'a': 1}),
    ),
    (
      '```JSON büyük harf',
      'Dosya:\r\n```JSON\r\n{"a": [1, 2]}\r\n```',
      const Extracted({
        'a': [1, 2],
      }),
    ),
    ('blok yok', 'Araştırmayı yaptım, dosya ekte.', const NoJsonBlock()),
    ('dil etiketsiz blok', '```\n{"a": 1}\n```', const NoJsonBlock()),
    ('bozuk JSON', '{"a": 1,}', const InvalidJson()),
    ('bloğun içi bozuk', 'x\n```json\n{"a": \n```', const InvalidJson()),
    ('boşluk', ' \n\t ', const EmptyInput()),
    ('boş', '', const EmptyInput()),
    ('yalnız BOM', bom, const EmptyInput()),
  ]) {
    test(name, () => expect(extractBriefJson(raw), expected));
  }

  group('1 MB sınırı', () {
    // {"s":"<dolgu>"} çerçevesi 8 bayt.
    String doc(String filler) => '{"s":"$filler"}';

    test('tam sınırda alınır', () {
      final raw = doc('a' * (maxBriefBytes - 8));
      expect(utf8.encode(raw).length, maxBriefBytes);
      expect(extractBriefJson(raw), isA<Extracted>());
    });

    test('1 MB + 1 bayt → TooLarge', () {
      final raw = doc('a' * (maxBriefBytes - 7));
      expect(utf8.encode(raw).length, maxBriefBytes + 1);
      expect(extractBriefJson(raw), const TooLarge());
    });

    test('çok baytlı karakterle sınır bayt olarak sayılır', () {
      // 'ş' UTF-8'de 2 bayt: karakter sayısı sınırın çok altında, bayt sayısı 1 fazla.
      final raw = '${doc('ş' * ((maxBriefBytes - 8) ~/ 2))}a';
      expect(raw.length, lessThan(maxBriefBytes));
      expect(utf8.encode(raw).length, maxBriefBytes + 1);
      expect(extractBriefJson(raw), const TooLarge());
    });

    test('BOM sınıra sayılmaz', () {
      final raw = '$bom${doc('a' * (maxBriefBytes - 8))}';
      expect(extractBriefJson(raw), isA<Extracted>());
    });
  });
}
