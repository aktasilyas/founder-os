import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/ideas/gate.dart';
import 'package:founder_os/domain/ideas/idea_rules.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/violation.dart';

const h = Duration(hours: 1);
const d = Duration(days: 1);
final now = DateTime.utc(2026, 12, 1, 12);
DateTime ago(Duration x) => now.subtract(x);
IdeaFact idea(
  String id, {
  IdeaStatus status = IdeaStatus.pool,
  Duration age = const Duration(days: 2),
}) => IdeaFact(id: id, status: status, pooledAt: ago(age));
ActiveProjectFact project({
  String id = 'p1',
  Duration active = const Duration(days: 8),
  Duration? sinceEvidence = const Duration(days: 1),
}) => ActiveProjectFact(
  id: id,
  activatedAt: ago(active),
  lastEvidencedCloseAt: sinceEvidence == null ? null : ago(sinceEvidence),
);

void main() {
  group('canStartResearch', () {
    test('kural ihlali yoksa geçer', () {
      expect(
        canStartResearch(idea('a'), [idea('a')], [project()], now),
        const GatePassed([]),
      );
    });
    test('K1: başka fikir araştırmada', () {
      expect(
        canStartResearch(
          idea('a'),
          [idea('a'), idea('b', status: IdeaStatus.researching)],
          [],
          now,
        ),
        const GateBlocked([K1Violation('b')]),
      );
    });
    test('K4: 23 saat önce havuza girdi, 1 saat kaldı', () {
      expect(
        canStartResearch(idea('a', age: h * 23), [], [], now),
        const GateBlocked([K4Violation(1)]),
      );
    });
    test('K4: tam 24 saatte geçer', () {
      expect(
        canStartResearch(idea('a', age: h * 24), [], [], now),
        isA<GatePassed>(),
      );
    });
    for (final (name, p, expected) in [
      (
        '8 günlük proje, son kanıt 8 gün önce',
        project(sinceEvidence: d * 8),
        [const K5Violation('p1', 8)],
      ),
      (
        '8 günlük proje, hiç kanıt yok',
        project(sinceEvidence: null),
        [const K5Violation('p1', null)],
      ),
      (
        '8 günlük proje, son kanıt 6 gün önce',
        project(sinceEvidence: d * 6),
        <Violation>[],
      ),
      (
        '6 günlük proje, hiç kanıt yok',
        project(active: d * 6, sinceEvidence: null),
        <Violation>[],
      ),
    ]) {
      test('K5: $name', () {
        final r = canStartResearch(idea('a'), [], [p], now);
        expect(r is GateBlocked ? r.violations : <Violation>[], expected);
      });
    }
    test('ihlaller kural sırasıyla birlikte döner', () {
      final r = canStartResearch(
        idea('a', age: h),
        [idea('b', status: IdeaStatus.researching)],
        [project(sinceEvidence: null)],
        now,
      );
      expect((r as GateBlocked).violations.map((v) => v.rule), [
        'K1',
        'K4',
        'K5',
      ]);
    });
    test('gerekçe ihlali istisnaya çevirir; yalnız boşluk çevirmez', () {
      expect(
        canStartResearch(idea('a', age: h), [], [], now, overrideReason: '   '),
        isA<GateBlocked>(),
      );
      expect(
        canStartResearch(
          idea('a', age: h),
          [],
          [],
          now,
          overrideReason: 'Rakip dün çıktı, beklenemez',
        ),
        const GatePassed([K4Violation(23)]),
      );
    });
  });

  test('canDecideGo: dosya yoksa K3, gerekçeyle aşılır', () {
    expect(
      canDecideGo(true, hasSupportingEvidence: true),
      const GatePassed([]),
    );
    expect(
      canDecideGo(false, hasSupportingEvidence: true),
      const GateBlocked([K3Violation()]),
    );
    expect(
      canDecideGo(
        false,
        hasSupportingEvidence: true,
        overrideReason: "Araştırma skill'i henüz yok",
      ),
      const GatePassed([K3Violation()]),
    );
  });

  test('canDecideGo: destekleyen kanıt yoksa KANIT, gerekçeyle aşılır', () {
    expect(
      canDecideGo(true, hasSupportingEvidence: false),
      const GateBlocked([EvidenceViolation()]),
    );
    expect(
      canDecideGo(true, hasSupportingEvidence: false, overrideReason: '  '),
      const GateBlocked([EvidenceViolation()]),
    );
    expect(
      canDecideGo(
        true,
        hasSupportingEvidence: false,
        overrideReason: 'Görüşmeler yarın',
      ),
      const GatePassed([EvidenceViolation()]),
    );
    expect(const EvidenceViolation().rule, 'KANIT');
  });

  test('canDecideGo: K3 ve KANIT birlikte, bu sırayla döner', () {
    expect(
      canDecideGo(false, hasSupportingEvidence: false),
      const GateBlocked([K3Violation(), EvidenceViolation()]),
    );
    expect(
      canDecideGo(
        false,
        hasSupportingEvidence: false,
        overrideReason: 'İkisini de biliyorum',
      ),
      const GatePassed([K3Violation(), EvidenceViolation()]),
    );
  });

  test('canActivateProject: iki aktif projede K2', () {
    expect(canActivateProject([project()]), isA<GatePassed>());
    expect(
      canActivateProject([project(), project(id: 'p2')]),
      const GateBlocked([K2Violation(2)]),
    );
  });

  for (final (s, a, e) in [
    (IdeaStatus.pool, IdeaAction.startResearch, IdeaStatus.researching),
    (IdeaStatus.pool, IdeaAction.decideNoGo, IdeaStatus.noGo),
    (IdeaStatus.pool, IdeaAction.decidePark, IdeaStatus.parked),
    (IdeaStatus.pool, IdeaAction.decideGo, null),
    (IdeaStatus.pool, IdeaAction.reopen, null),
    (IdeaStatus.researching, IdeaAction.decideGo, IdeaStatus.go),
    (IdeaStatus.researching, IdeaAction.decideNoGo, IdeaStatus.noGo),
    (IdeaStatus.researching, IdeaAction.decidePark, IdeaStatus.parked),
    (IdeaStatus.researching, IdeaAction.startResearch, null),
    (IdeaStatus.noGo, IdeaAction.reopen, IdeaStatus.pool),
    (IdeaStatus.parked, IdeaAction.reopen, IdeaStatus.pool),
    (IdeaStatus.go, IdeaAction.reopen, null),
    (IdeaStatus.go, IdeaAction.startResearch, null),
  ]) {
    test(
      'geçiş: ${s.name} + ${a.name} -> ${e?.name}',
      () => expect(nextIdeaStatus(s, a), e),
    );
  }

  for (final (age, left) in [
    (Duration.zero, 24),
    (h, 23),
    (h * 23 + const Duration(minutes: 59), 1),
    (h * 24, 0),
    (h * 30, 0),
  ]) {
    test(
      'cooldownHoursLeft: $age -> $left',
      () => expect(cooldownHoursLeft(ago(age), now), left),
    );
  }
}
