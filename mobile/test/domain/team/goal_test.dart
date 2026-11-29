import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/goal.dart';

Map<String, Object?> _json({
  Object? id = 'g1',
  Object? title = 'İlk müşteriyle konuş',
  Object? horizon = 'week',
  Object? createdAt = 1764460800000,
  Object? archivedAt,
}) => {
  'id': id,
  'title': title,
  'horizon': horizon,
  'createdAt': createdAt,
  'archivedAt': archivedAt,
};

Goal _goal(String id, GoalHorizon h, int minute, {bool archived = false}) =>
    Goal(
      id: id,
      title: id,
      horizon: h,
      createdAt: DateTime.utc(2026, 11, 30, 9, minute),
      archivedAt: archived ? DateTime.utc(2026, 11, 30, 10) : null,
    );

void main() {
  group('decodeGoal', () {
    test('alanlar; createdAt Unix ms UTC, archivedAt null', () {
      final g = decodeGoal(_json());
      expect(g.id, 'g1');
      expect(g.title, 'İlk müşteriyle konuş');
      expect(g.horizon, GoalHorizon.week);
      expect(g.createdAt, DateTime.utc(2025, 11, 30));
      expect(g.createdAt.isUtc, isTrue);
      expect(g.archivedAt, isNull);
    });

    test('archivedAt dolu', () {
      final g = decodeGoal(_json(archivedAt: 1764460860000));
      expect(g.archivedAt, DateTime.utc(2025, 11, 30, 0, 1));
    });

    test('dört ufuk adı', () {
      for (final h in goalHorizons) {
        expect(decodeGoal(_json(horizon: h.name)).horizon, h);
      }
    });

    test('bilinmeyen ya da eksik ufuk unknown olur', () {
      expect(decodeGoal(_json(horizon: 'year')).horizon, GoalHorizon.unknown);
      expect(
        decodeGoal(_json(horizon: 'unknown')).horizon,
        GoalHorizon.unknown,
      );
      expect(decodeGoal(_json(horizon: null)).horizon, GoalHorizon.unknown);
    });

    test('eksik ya da yanlış türde zorunlu alan FormatException', () {
      expect(() => decodeGoal(_json(id: null)), throwsFormatException);
      expect(() => decodeGoal(_json(title: null)), throwsFormatException);
      expect(() => decodeGoal(_json(title: '')), throwsFormatException);
      expect(() => decodeGoal(_json(createdAt: null)), throwsFormatException);
      expect(
        () => decodeGoal(_json(createdAt: '2026-11-30')),
        throwsFormatException,
      );
      expect(() => decodeGoal(_json(archivedAt: 'dün')), throwsFormatException);
    });
  });

  group('decodeGoalList', () {
    test('{"goals": [...]}', () {
      final list = decodeGoalList({
        'goals': [_json(), _json(id: 'g2', horizon: 'day')],
      });
      expect(list.map((g) => g.id), ['g1', 'g2']);
    });

    test('boş liste', () {
      expect(decodeGoalList({'goals': <Object?>[]}), isEmpty);
    });

    test('nesne değil, goals yok ya da öğe nesne değil: FormatException', () {
      expect(() => decodeGoalList(<Object?>[]), throwsFormatException);
      expect(() => decodeGoalList(<String, Object?>{}), throwsFormatException);
      expect(
        () => decodeGoalList({
          'goals': ['x'],
        }),
        throwsFormatException,
      );
    });
  });

  group('groupGoals', () {
    test('ufuk sırası, grup içinde createdAt artan, boş grup yok', () {
      final groups = groupGoals([
        _goal('q1', GoalHorizon.quarter, 1),
        _goal('w2', GoalHorizon.week, 5),
        _goal('d1', GoalHorizon.day, 9),
        _goal('w1', GoalHorizon.week, 2),
      ]);
      expect(groups.map((g) => g.$1), [
        GoalHorizon.day,
        GoalHorizon.week,
        GoalHorizon.quarter,
      ]);
      expect(groups[1].$2.map((g) => g.id), ['w1', 'w2']);
    });

    test('arşivli ve ufku bilinmeyen hedef düşer', () {
      final groups = groupGoals([
        _goal('a', GoalHorizon.day, 1, archived: true),
        _goal('u', GoalHorizon.unknown, 2),
        _goal('m', GoalHorizon.month, 3),
      ]);
      expect(groups.single.$1, GoalHorizon.month);
      expect(groups.single.$2.single.id, 'm');
    });
  });
}
