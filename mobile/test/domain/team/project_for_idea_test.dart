import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_projects.dart';

void main() {
  test('eşleşme yoksa null', () {
    expect(projectForIdea([summary('a'), summary('b')], 'f1'), isNull);
    expect(projectForIdea(const [], 'f1'), isNull);
  });

  test('arşivli proje sayılmaz', () {
    final archived = summary(
      'a',
      sourceIdeaId: 'f1',
      archivedAt: DateTime.utc(2026, 11, 29),
    );
    expect(projectForIdea([archived], 'f1'), isNull);
  });

  test('birden çoksa en yenisi; başka fikrinki karışmaz', () {
    final old = summary(
      'eski',
      sourceIdeaId: 'f1',
      createdAt: DateTime.utc(2026, 11, 20),
    );
    final fresh = summary(
      'yeni',
      sourceIdeaId: 'f1',
      createdAt: DateTime.utc(2026, 11, 28),
    );
    final other = summary(
      'baska',
      sourceIdeaId: 'f2',
      createdAt: DateTime.utc(2026, 11, 30),
    );
    expect(projectForIdea([old, other, fresh], 'f1')?.id, 'yeni');
  });
}
