import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_decoding.dart';

import '../../support/team_fixture.dart';

/// RADAR-2b sözleşme 1: `sourceIdeaId` gevşek çözülür; öteki alanlar değişmez.
void main() {
  Map<String, Object?> withSource(Object? value) =>
      projectSummaryJson()..['sourceIdeaId'] = value;

  test('alan varsa okunur (liste ve ayrıntı)', () {
    expect(decodeProject(withSource('fikir-1')).sourceIdeaId, 'fikir-1');
    final list = decodeProjectList([withSource('fikir-2')]);
    expect(list.single.sourceIdeaId, 'fikir-2');
  });

  test('alan yoksa (eski köprü) null; öteki alanlar aynı', () {
    final p = decodeProject(projectDetailJson());
    expect(p.sourceIdeaId, isNull);
    expect(p.id, 'not-defteri');
    expect(p.jobs, hasLength(2));
  });

  test('null ya da dize olmayan değer null olur, istisna atmaz', () {
    expect(decodeProject(withSource(null)).sourceIdeaId, isNull);
    expect(decodeProject(withSource(42)).sourceIdeaId, isNull);
    expect(decodeProject(withSource({'id': 'x'})).sourceIdeaId, isNull);
  });
}
