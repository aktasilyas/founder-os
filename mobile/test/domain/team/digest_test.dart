import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/digest.dart';

import '../../support/digest_fixture.dart';

void main() {
  group('decodeDigest', () {
    test('alanlar; zamanlar Unix ms UTC, satırlar sırasıyla', () {
      final d = decodeDigest(digestJson());
      expect(d.since, DateTime.utc(2025, 11, 29));
      expect(d.until, DateTime.utc(2025, 11, 30));
      expect(d.until.isUtc, isTrue);
      expect(d.done, 3);
      expect(d.waitingGate, 1);
      expect(d.failed, 0);
      expect(d.activeProjects, 2);
      expect(
        [d.goals.day, d.goals.week, d.goals.month, d.goals.quarter],
        [1, 2, 0, 1],
      );
      expect(d.lines, ['3 iş bitti.', '1 iş kararını bekliyor.']);
    });

    test('tam 5 satır kabul edilir', () {
      final d = decodeDigest(digestJson(lines: List.filled(5, 'satır')));
      expect(d.lines, hasLength(5));
    });

    test('nesne olmayan gövde hata', () {
      expect(() => decodeDigest([]), throwsFormatException);
      expect(() => decodeDigest(null), throwsFormatException);
    });

    final invalid = <String, Map<String, Object?>>{
      'since eksik': digestJson(since: null),
      'until metin': digestJson(until: '1'),
      'done eksik': digestJson(done: null),
      'waitingGate negatif': digestJson(waitingGate: -1),
      'failed ondalık': digestJson(failed: 1.5),
      'activeProjects negatif': digestJson(activeProjects: -2),
      'goals eksik': digestJson(goals: null),
      'goals.week eksik': digestJson(
        goals: const {'day': 1, 'month': 0, 'quarter': 1},
      ),
      'goals.day negatif': digestJson(
        goals: const {'day': -1, 'week': 0, 'month': 0, 'quarter': 0},
      ),
      'lines eksik': digestJson(lines: null),
      'lines 6 satır': digestJson(lines: List.filled(6, 'satır')),
      'lines metin olmayan öğe': digestJson(lines: const ['a', 1]),
      'lines boş satır': digestJson(lines: const ['a', '  ']),
    };
    for (final MapEntry(:key, :value) in invalid.entries) {
      test('hata: $key', () {
        expect(() => decodeDigest(value), throwsFormatException);
      });
    }
  });
}
