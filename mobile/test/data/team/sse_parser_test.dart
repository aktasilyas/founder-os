import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/team/sse_parser.dart';

void main() {
  test('tek kayıt', () {
    final out = SseParser().add('id: 7\nevent: status\ndata: {"a":1}\n\n');
    expect(out, hasLength(1));
    expect(out.single.id, '7');
    expect(out.single.event, 'status');
    expect(out.single.data, '{"a":1}');
  });

  test('iki parçaya bölünmüş kayıt', () {
    final p = SseParser();
    expect(p.add('id: 7\nev'), isEmpty);
    expect(p.add('ent: gate\ndata: x'), isEmpty);
    final out = p.add('yz\n\n').toList();
    expect(out.single.event, 'gate');
    expect(out.single.data, 'xyz');
  });

  test(r'\r\n satır sonu, \r\n çifti parça sınırında bölünse de', () {
    final p = SseParser();
    final out = [
      ...p.add('id: 1\r\nevent: a\r'),
      ...p.add('\ndata: d\r\n\r'),
      ...p.add('\n'),
    ];
    expect(out, hasLength(1));
    expect(out.single.id, '1');
    expect(out.single.data, 'd');
  });

  test('ping yorumu atılır', () {
    final p = SseParser();
    expect(p.add(': ping\n\n'), isEmpty);
    final out = p.add(': ping\n\nid: 2\ndata: z\n\n');
    expect(out.single.id, '2');
    expect(out.single.event, 'message');
  });

  test('çok satırlı data', () {
    final out = SseParser().add('data: bir\ndata: iki\ndata:\ndata: üç\n\n');
    expect(out.single.data, 'bir\niki\n\nüç');
  });

  test('id sonraki kayda sızmaz', () {
    final out = SseParser().add('id: 1\ndata: a\n\ndata: b\n\n').toList();
    expect(out[0].id, '1');
    expect(out[1].id, isNull);
  });

  test('Türkçe karakter: çok baytlı karakter bayt sınırında bölünür', () async {
    final bytes = utf8.encode('id: 1\ndata: Çiğ Köfte şişmiş ğüzel İ\n\n');
    // Her baytı ayrı parça olarak ver: bütün çok baytlı karakterler bölünür.
    final stream = Stream<List<int>>.fromIterable([
      for (final b in bytes) [b],
    ]);
    final messages = await parseSse(stream).toList();
    expect(messages.single.data, 'Çiğ Köfte şişmiş ğüzel İ');
  });
}
