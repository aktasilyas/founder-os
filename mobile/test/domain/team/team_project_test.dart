import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_fixture.dart';

TeamProjectSummary p(String id, String phase, int day) => decodeProjectList([
  projectSummaryJson(
    id: id,
    phase: phase,
    createdAt: '2026-11-${day.toString().padLeft(2, '0')}T10:00:00+00:00',
  ),
]).single;

void main() {
  group('sortForList', () {
    test('beş evre karışık girdide P1 sırasına girer', () {
      final sorted = sortForList([
        p('merged-1', 'merged', 20),
        p('working-old', 'working', 10),
        p('stopped-1', 'stopped', 21),
        p('failed-1', 'failed', 15),
        p('wait-old', 'awaitingDecision', 11),
        p('working-new', 'working', 12),
        p('wait-new', 'awaitingDecision', 18),
      ]);
      expect(sorted.map((x) => x.id), [
        'wait-new',
        'wait-old',
        'failed-1',
        'working-new',
        'working-old',
        'stopped-1',
        'merged-1',
      ]);
    });

    test('durdurulan ve birleştirilen aynı grupta, yeni → eski', () {
      final sorted = sortForList([
        p('a', 'merged', 5),
        p('b', 'stopped', 9),
        p('c', 'merged', 7),
      ]);
      expect(sorted.map((x) => x.id), ['b', 'c', 'a']);
    });

    test('bilinmeyen evre en sona gider', () {
      final sorted = sortForList([
        p('u', 'weird', 25),
        p('w', 'working', 1),
        p('m', 'merged', 2),
      ]);
      expect(sorted.last.id, 'u');
      expect(sorted.first.id, 'w');
    });

    test('girdi listesini değiştirmez', () {
      final input = [p('a', 'merged', 1), p('b', 'failed', 2)];
      sortForList(input);
      expect(input.first.id, 'a');
    });

    test('boş liste boş döner', () {
      expect(sortForList([]), isEmpty);
    });
  });

  group('activeProjectCount', () {
    test('çalışan, karar bekleyen ve takılan sayılır; kalanlar sayılmaz', () {
      final n = activeProjectCount([
        p('a', 'working', 1),
        p('b', 'awaitingDecision', 2),
        p('c', 'failed', 3),
        p('d', 'merged', 4),
        p('e', 'stopped', 5),
        p('f', 'unknown', 6),
      ]);
      expect(n, 3);
    });

    test('boş liste 0; varsayılan sınır 2', () {
      expect(activeProjectCount(const []), 0);
      expect(defaultActiveProjectLimit, 2);
    });
  });
}
