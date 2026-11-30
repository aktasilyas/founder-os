import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/violation.dart';

import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';

import '../../support/evidence_fixture.dart';
import '../../support/fixed_clock.dart';
import '../../support/test_database.dart';

void main() {
  late FixedClock clock;
  late AppDatabase db;
  late DriftIdeaRepository repo;
  Future<List<String>> types() async =>
      (await db.select(db.events).get()).map((e) => e.type).toList();
  Future<List<Map<String, Object?>>> payloads(String type) async =>
      (await (db.select(db.events)..where((e) => e.type.equals(type))).get())
          .map((e) => jsonDecode(e.payload) as Map<String, Object?>)
          .toList();
  const day = Duration(hours: 24);

  setUp(() {
    clock = FixedClock(DateTime.utc(2026, 12, 1, 12));
    db = memoryDatabase(clock);
    repo = DriftIdeaRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
    );
  });
  tearDown(() => db.close());

  test(
    'capture: başlığı kırpar, olay yazar; geçersiz başlıkta satır oluşmaz',
    () async {
      expect(
        (await repo.capture(
          title: '  Fatura hatırlatıcı  ',
          importance: Importance.high,
        )).title,
        'Fatura hatırlatıcı',
      );
      expect(await types(), ['idea.captured']);
      await expectLater(
        repo.capture(title: '   ', importance: Importance.medium),
        throwsA(isA<ValidationError>()),
      );
      await expectLater(
        repo.capture(title: 'a' * 121, importance: Importance.medium),
        throwsA(isA<ValidationError>()),
      );
      expect(await db.select(db.ideas).get(), hasLength(1));
    },
  );

  test('list: havuz önem azalan, sonra eski olan önce', () async {
    await repo.capture(title: 'düşük', importance: Importance.low);
    clock.advance(const Duration(hours: 1));
    await repo.capture(title: 'yüksek-eski', importance: Importance.high);
    clock.advance(const Duration(hours: 1));
    await repo.capture(title: 'yüksek-yeni', importance: Importance.high);
    expect((await repo.lists()).pool.map((i) => i.title), [
      'yüksek-eski',
      'yüksek-yeni',
      'düşük',
    ]);
  });

  test('K4: 24 saat dolmadan araştırma başlamaz, dolunca başlar', () async {
    final a = await repo.capture(title: 'a', importance: Importance.medium);
    expect(await repo.startResearch(a.id), const Blocked([K4Violation(24)]));
    clock.advance(day);
    final r = await repo.startResearch(a.id);
    expect(r, isA<Applied>());
    expect((r as Applied).idea.status, IdeaStatus.researching);
    expect(await types(), ['idea.captured', 'research.started']);
  });

  test('K1: art arda iki başlatmada ikincisi takılır; gerekçeyle aşılır ve kayda geçer', () async {
    final a = await repo.capture(title: 'a', importance: Importance.medium);
    final b = await repo.capture(title: 'b', importance: Importance.medium);
    clock.advance(day);
    await repo.startResearch(a.id);
    expect(await repo.startResearch(b.id), Blocked([K1Violation(a.id)]));
    expect(
      await repo.startResearch(b.id, overrideReason: '   '),
      isA<Blocked>(),
    );
    final r = await repo.startResearch(
      b.id,
      overrideReason: 'İkisi aynı pazarda, birlikte bakılmalı',
    );
    expect((r as Applied).overridden, [K1Violation(a.id)]);
    expect(await payloads('limit.overridden'), [
      {'rule': 'K1', 'reason': 'İkisi aynı pazarda, birlikte bakılmalı'},
    ]);
  });

  test('bayat sekme: zaten araştırmadaki fikir yeniden başlatılamaz', () async {
    final a = await repo.capture(title: 'a', importance: Importance.medium);
    clock.advance(day);
    await repo.startResearch(a.id);
    await expectLater(
      repo.startResearch(a.id),
      throwsA(isA<InvalidTransitionError>()),
    );
  });

  test(
    'bayat sekme: görülen durum değişmişse geçerli geçiş de reddedilir',
    () async {
      final a = await repo.capture(title: 'a', importance: Importance.medium);
      clock.advance(day);
      // B sekmesi araştırmaya aldı.
      await repo.startResearch(a.id, expectedStatus: IdeaStatus.pool);
      // A sekmesi fikri hâlâ havuzda görüyor ve No-go veriyor: researching + no_go geçerli ama bayat.
      await expectLater(
        repo.decide(
          a.id,
          verdict: Verdict.noGo,
          rationale: 'r',
          expectedStatus: IdeaStatus.pool,
        ),
        throwsA(isA<InvalidTransitionError>()),
      );
      await repo.decide(
        a.id,
        verdict: Verdict.parked,
        rationale: 'r',
        expectedStatus: IdeaStatus.researching,
      );
      await expectLater(
        repo.reopen(
          a.id,
          reason: 'neden',
          expectedStatus: IdeaStatus.researching,
        ),
        throwsA(isA<InvalidTransitionError>()),
      );
      await repo.reopen(
        a.id,
        reason: 'neden',
        expectedStatus: IdeaStatus.parked,
      );
      await expectLater(
        repo.startResearch(
          a.id,
          overrideReason: 'acele',
          expectedStatus: IdeaStatus.parked,
        ),
        throwsA(isA<InvalidTransitionError>()),
      );
      expect(await db.select(db.decisions).get(), hasLength(1));
    },
  );

  test(
    'decide go: dosya yoksa K3; gerekçeyle geçer; karar ve olay yazılır',
    () async {
      final a = await repo.capture(title: 'a', importance: Importance.medium);
      clock.advance(day);
      await repo.startResearch(a.id);
      await addEvidence(db, clock, a.id);
      const rationale = 'Üç rakip de mobil değil';
      const alt = 'Önce web sürümü';
      await expectLater(
        repo.decide(
          a.id,
          verdict: Verdict.go,
          rationale: ' ',
          rejectedAlternative: alt,
        ),
        throwsA(isA<ValidationError>()),
      );
      await expectLater(
        repo.decide(a.id, verdict: Verdict.go, rationale: rationale),
        throwsA(isA<ValidationError>()),
      );
      expect(
        await repo.decide(
          a.id,
          verdict: Verdict.go,
          rationale: rationale,
          rejectedAlternative: alt,
        ),
        const Blocked([K3Violation()]),
      );
      final r = await repo.decide(
        a.id,
        verdict: Verdict.go,
        rationale: rationale,
        rejectedAlternative: alt,
        overrideReason: "Araştırma skill'i Dilim 2'de geliyor",
      );
      expect((r as Applied).idea.status, IdeaStatus.go);
      final d = await db.select(db.decisions).get();
      expect(d, hasLength(1));
      expect(d.single.category, 'idea');
      expect(d.single.choice, 'go');
      expect(d.single.status, 'accepted');
      expect(d.single.alternatives, '[{"name":"Önce web sürümü"}]');
      expect((await types()).sublist((await types()).length - 2), [
        'idea.decided',
        'limit.overridden',
      ]);
    },
  );

  test('kabul edilmiş dosya varken go istisnasız geçer', () async {
    final a = await repo.capture(title: 'a', importance: Importance.medium);
    clock.advance(day);
    await repo.startResearch(a.id);
    clock.advance(const Duration(hours: 1));
    final briefs = DriftBriefRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
    );
    final s = await briefs.submit(_brief(a.id), via: ImportVia.clipboard);
    await briefs.accept((s as Submitted).suggestionId);
    await addEvidence(db, clock, a.id);
    final r = await repo.decide(
      a.id,
      verdict: Verdict.go,
      rationale: 'Üç rakip de mobil değil',
      rejectedAlternative: 'Önce web sürümü',
    );
    expect((r as Applied).overridden, isEmpty);
    expect((await types()).last, 'idea.decided');
    expect(await payloads('limit.overridden'), isEmpty);
  });

  group('KANIT (ALPHA-A4)', () {
    late String id;
    late DriftBriefRepository briefs;
    const rationale = 'Üç rakip de mobil değil';
    const alt = 'Önce web sürümü';
    Future<GateOutcome> go({String? overrideReason}) => repo.decide(
      id,
      verdict: Verdict.go,
      rationale: rationale,
      rejectedAlternative: alt,
      overrideReason: overrideReason,
    );
    Future<void> acceptBrief() async {
      final s = await briefs.submit(_brief(id), via: ImportVia.clipboard);
      await briefs.accept((s as Submitted).suggestionId);
    }

    Future<int> eventCount() async => (await db.select(db.events).get()).length;

    setUp(() async {
      briefs = DriftBriefRepository(
        db,
        userId: AppDatabase.localUserId,
        clock: clock,
      );
      id = (await repo.capture(title: 'a', importance: Importance.medium)).id;
      clock.advance(day);
      await repo.startResearch(id);
      clock.advance(const Duration(hours: 1));
    });

    test('kanıtsız go engellenir; durum, karar ve olay yazılmaz', () async {
      await acceptBrief();
      final before = await eventCount();
      expect(await go(), const Blocked([EvidenceViolation()]));
      expect(await eventCount(), before);
      expect(await db.select(db.decisions).get(), isEmpty);
      expect(
        (await repo.lists()).researching.single.status,
        IdeaStatus.researching,
      );
    });

    test('yalnız çelişen kanıtla go engellenir', () async {
      await acceptBrief();
      await addEvidence(db, clock, id, polarity: Polarity.contradicts);
      final before = await eventCount();
      expect(await go(), const Blocked([EvidenceViolation()]));
      expect(await eventCount(), before);
      expect(await db.select(db.decisions).get(), isEmpty);
    });

    test(
      'destekleyen kanıtla go geçer; karar olayı kanıt özetini taşır',
      () async {
        await acceptBrief();
        await addEvidence(db, clock, id, strength: Strength.strong);
        await addEvidence(
          db,
          clock,
          id,
          polarity: Polarity.contradicts,
          strength: Strength.weak,
          claim: 'Bir kullanıcı ödemem dedi',
        );
        final r = await go();
        expect((r as Applied).idea.status, IdeaStatus.go);
        expect(r.overridden, isEmpty);
        final decided = (await payloads('idea.decided')).single;
        expect(decided['verdict'], 'go');
        expect(decided['decisionId'], isA<String>());
        expect(decided['evidence'], {
          'supports': 1,
          'contradicts': 1,
          'score': 2,
        });
        expect(await payloads('limit.overridden'), isEmpty);
      },
    );

    test('gerekçeyle aşma KANIT için limit.overridden yazar', () async {
      await acceptBrief();
      final r = await go(overrideReason: '  Görüşmeler yarın  ');
      expect((r as Applied).overridden, const [EvidenceViolation()]);
      expect(await payloads('limit.overridden'), [
        {'rule': 'KANIT', 'reason': 'Görüşmeler yarın'},
      ]);
      expect((await payloads('idea.decided')).single['evidence'], {
        'supports': 0,
        'contradicts': 0,
        'score': 0,
      });
      final t = await types();
      expect(t.sublist(t.length - 2), ['idea.decided', 'limit.overridden']);
    });

    test(
      'K3 ve KANIT birlikte döner; aşılınca iki ayrı olay yazılır',
      () async {
        expect(await go(), const Blocked([K3Violation(), EvidenceViolation()]));
        expect(await db.select(db.decisions).get(), isEmpty);
        final r = await go(overrideReason: 'İkisini de biliyorum');
        expect((r as Applied).overridden, const [
          K3Violation(),
          EvidenceViolation(),
        ]);
        expect(await payloads('limit.overridden'), [
          {'rule': 'K3', 'reason': 'İkisini de biliyorum'},
          {'rule': 'KANIT', 'reason': 'İkisini de biliyorum'},
        ]);
        expect(await db.select(db.decisions).get(), hasLength(1));
      },
    );

    test('no-go ve park kanıtsız serbesttir', () async {
      final no = await repo.decide(
        id,
        verdict: Verdict.noGo,
        rationale: 'Pazar küçük',
      );
      expect((no as Applied).overridden, isEmpty);
      final b = (await repo.capture(title: 'b', importance: Importance.low)).id;
      final park = await repo.decide(
        b,
        verdict: Verdict.parked,
        rationale: 'Şimdi değil',
      );
      expect((park as Applied).overridden, isEmpty);
      expect(await payloads('limit.overridden'), isEmpty);
      expect(
        (await payloads('idea.decided')).map((p) => p['evidence']),
        everyElement({'supports': 0, 'contradicts': 0, 'score': 0}),
      );
    });

    // R1: yazım kesilirse ya da zorunlu alan eksikse hiçbir şey kalmaz.
    Future<void> expectNothingWritten(int eventsBefore) async {
      final row = await (db.select(
        db.ideas,
      )..where((i) => i.id.equals(id))).getSingle();
      expect(row.status, IdeaStatus.researching.dbValue);
      expect(row.decidedAt, isNull);
      expect(await db.select(db.decisions).get(), isEmpty);
      expect(await db.select(db.events).get(), hasLength(eventsBefore));
      expect(await payloads('idea.decided'), isEmpty);
      expect(await payloads('limit.overridden'), isEmpty);
    }

    Future<void> rejectKanitOverride() => db.customStatement(
      'CREATE TEMP TRIGGER fail_kanit BEFORE INSERT ON events '
      "WHEN NEW.type = 'limit.overridden' AND NEW.payload LIKE '%KANIT%' "
      "BEGIN SELECT RAISE(ABORT, 'test: KANIT olayı yazılamadı'); END",
    );

    final failed = throwsA(
      predicate<Object>((e) => '$e'.contains('KANIT olayı yazılamadı')),
    );

    test(
      'R1-1: KANIT aşma olayı yazılamazsa gerekçeli go tamamen geri alınır',
      () async {
        await acceptBrief();
        await rejectKanitOverride();
        final before = await eventCount();
        await expectLater(go(overrideReason: 'Görüşmeler yarın'), failed);
        await expectNothingWritten(before);
      },
    );

    test('R1-1: K3 ve KANIT birlikteyken ikinci olay reddedilirse K3 olayı da '
        'kalmaz', () async {
      await rejectKanitOverride();
      final before = await eventCount();
      await expectLater(go(overrideReason: 'İkisini de biliyorum'), failed);
      await expectNothingWritten(before);
    });

    test('R1-2: gerekçe boş karar gerekçesini ve reddedilen alternatifi '
        'geçirmez', () async {
      await acceptBrief();
      final before = await eventCount();
      await expectLater(
        repo.decide(
          id,
          verdict: Verdict.go,
          rationale: '  ',
          rejectedAlternative: alt,
          overrideReason: 'Görüşmeler yarın',
        ),
        throwsA(
          isA<ValidationError>().having(
            (e) => e.field,
            'field',
            IdeaField.rationale,
          ),
        ),
      );
      await expectNothingWritten(before);
      await expectLater(
        repo.decide(
          id,
          verdict: Verdict.go,
          rationale: rationale,
          rejectedAlternative: '  ',
          overrideReason: 'Görüşmeler yarın',
        ),
        throwsA(
          isA<ValidationError>().having(
            (e) => e.field,
            'field',
            IdeaField.rejectedAlternative,
          ),
        ),
      );
      await expectNothingWritten(before);
    });
  });

  test('park, yeniden aç: bekleme süresi yeniden başlar; yeni karar eskisinin yerini alır', () async {
    final a = await repo.capture(title: 'a', importance: Importance.medium);
    final revisitAt = DateTime.utc(2027, 1, 12);
    await repo.decide(
      a.id,
      verdict: Verdict.parked,
      rationale: 'Önce eldeki proje',
      revisitAt: revisitAt,
    );
    final parked = (await repo.lists()).decided.first;
    expect(parked.status, IdeaStatus.parked);
    expect(parked.revisitAt, revisitAt);
    await expectLater(
      repo.reopen(a.id, reason: ' '),
      throwsA(isA<ValidationError>()),
    );
    clock.advance(const Duration(hours: 48));
    final reopened = await repo.reopen(a.id, reason: 'Eldeki proje bitti');
    expect(reopened.status, IdeaStatus.pool);
    expect(reopened.pooledAt, clock.now());
    expect(reopened.decidedAt, isNull);
    expect(reopened.revisitAt, isNull);
    expect(await repo.startResearch(a.id), const Blocked([K4Violation(24)]));
    await repo.decide(a.id, verdict: Verdict.noGo, rationale: 'Pazar küçük');
    final ds = await (db.select(
      db.decisions,
    )..orderBy([(d) => OrderingTerm.asc(d.decidedAt)])).get();
    expect(ds, hasLength(2));
    expect(ds.first.status, 'superseded');
    expect(ds.first.supersededBy, ds.last.id);
    expect(ds.last.status, 'accepted');
  });

  test('sahiplik: başka kullanıcı yerel kullanıcının fikrini göremez ve değiştiremez', () async {
    final a = await repo.capture(title: 'a', importance: Importance.medium);
    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            id: 'other',
            name: 'Other',
            createdAt: clock.now(),
          ),
        );
    final other = DriftIdeaRepository(db, userId: 'other', clock: clock);
    expect((await other.lists()).isEmpty, isTrue);
    await expectLater(other.startResearch(a.id), throwsA(isA<NotFoundError>()));
  });

  test('çift dokunma: aynı anda iki başlatmadan yalnızca biri geçer, tek olay yazılır', () async {
    final a = await repo.capture(title: 'a', importance: Importance.medium);
    clock.advance(day);
    Future<Object> attempt() => repo
        .startResearch(a.id, expectedStatus: IdeaStatus.pool)
        .then<Object>((r) => r, onError: (Object e) => e);
    final results = await Future.wait([attempt(), attempt()]);
    expect(results.whereType<Applied>(), hasLength(1));
    expect(results.whereType<InvalidTransitionError>(), hasLength(1));
    expect((await types()).where((t) => t == 'research.started'), hasLength(1));
  });

  test('watchLists: yakalanan fikir havuz akışına düşer', () async {
    final pending = expectLater(
      repo.watchLists().map((l) => l.pool.map((i) => i.title).toList()),
      emitsThrough(['yeni']),
    );
    await repo.capture(title: 'yeni', importance: Importance.medium);
    await pending;
  });

  test('olay payloadları web ile aynı', () async {
    final a = await repo.capture(title: 'a', importance: Importance.high);
    await repo.setImportance(a.id, Importance.low);
    await repo.decide(a.id, verdict: Verdict.parked, rationale: 'p');
    final decisionId = (await db.select(db.decisions).getSingle()).id;
    await repo.reopen(a.id, reason: 'r');
    expect(await payloads('idea.captured'), [
      {'title': 'a', 'importance': 3},
    ]);
    expect(await payloads('idea.importance_set'), [
      {'importance': 1},
    ]);
    expect(await payloads('idea.decided'), [
      {
        'verdict': 'parked',
        'decisionId': decisionId,
        // ALPHA-A4: web'de olmayan ek alan; var olan alanlar aynı.
        'evidence': {'supports': 0, 'contradicts': 0, 'score': 0},
      },
    ]);
    expect(await payloads('idea.reopened'), [
      {'reason': 'r'},
    ]);
    final events = await db.select(db.events).get();
    expect(events.map((e) => e.actor).toSet(), {'user'});
    expect(events.map((e) => e.ideaId).toSet(), {a.id});
  });
}

Map<String, Object?> _brief(String ideaId) {
  const src = {
    'sourceUrl': 'https://example.com/a',
    'accessedAt': '2026-12-01',
  };
  return {
    'ideaId': ideaId,
    'summary': 'Özet',
    'problem': {'who': 'w', 'pain': 'p', 'currentAlternatives': <Object>[]},
    'demandSignals': <Object>[],
    'trends': <Object>[],
    'competitors': [
      {'name': 'A', 'gaps': <Object>[], ...src},
      {'name': 'B', 'gaps': <Object>[], ...src},
    ],
    'complaints': <Object>[],
    'regulatory': <Object>[],
    'platformOptions': <Object>[],
    'risks': <Object>[],
    'openQuestions': <Object>[],
    'recommendation': {
      'verdict': 'go',
      'rationale': 'r',
      'confidence': 'medium',
    },
    'searchLog': <Object>[],
  };
}
