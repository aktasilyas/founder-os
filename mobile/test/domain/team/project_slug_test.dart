import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/project_slug.dart';

void main() {
  final cases = <String, String>{
    'Çiğ Köfte Sipariş!': 'cig-kofte-siparis',
    '!!! ???': 'proje',
    '': 'proje',
    '   ': 'proje',
    '  İş  Takip 2 ': 'is-takip-2',
    'ÇĞİÖŞÜ çğıöşü': 'cgiosu-cgiosu',
    'Not Defteri': 'not-defteri',
    'IĞDIR': 'igdir',
    '---a---': 'a',
    'a_b.c': 'a-b-c',
  };
  cases.forEach((input, expected) {
    test('"$input" → $expected', () {
      expect(projectSlug(input), expected);
    });
  });

  test('60 karakterlik ad 40 karakterde, tire ile bitmeden kesilir', () {
    final slug = projectSlug('${'a' * 39} bbbbbbbbbbbbbbbbbbbb');
    expect(slug, 'a' * 39);
    expect(slug.endsWith('-'), isFalse);
    final plain = projectSlug('a' * 60);
    expect(plain.length, 40);
  });

  test('kesilen kimlik harfle ya da rakamla biter ve başlar', () {
    final slug = projectSlug('x' * 38 + ' ! y');
    expect(slug, matches(RegExp(r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?$')));
    expect(slug.length, lessThanOrEqualTo(40));
  });
}
