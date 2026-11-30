import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/violation.dart';

import '../../support/evidence_fixture.dart';
import '../../support/fixed_clock.dart';
import '../../support/test_database.dart';

// Web `src/services/briefs.test.ts` ile aynı durumlar (`latestForIdea` yerine
// `current`; `since` yerine tur kuralı), artı mobile özgü durumlar.
void main() {
  const h = Duration(hours: 1);
  const day = Duration(hours: 24);
  late FixedClock clock;
  late AppDatabase db;
  late DriftIdeaRepository ideas;
  late DriftBriefRepository briefs;
  late String ideaId;

  const src = {
    'sourceUrl': 'https://example.com/a',
    'accessedAt': '2026-12-01',
  };
  Map<String, Object?> brief({
    String? id,
    Map<String, Object?> over = const {},
  }) => {
    'ideaId': id ?? ideaId,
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
    ...over,
  };
  Future<GateOutcome> go() => ideas.decide(
    ideaId,
    verdict: Verdict.go,
    rationale: 'Kendi gerekçem',
    rejectedAlternative: 'Önce web',
  );
  Future<EventRow> lastEvent() async => (await db.select(db.events).get()).last;
  Future<String> submitted(Map<String, Object?> json) async {
    final r = await briefs.submit(json, via: ImportVia.clipboard);
    return (r as Submitted).suggestionId;
  }

  setUp(() async {
    clock = FixedClock(DateTime.utc(2026, 12, 1, 12));
    db = memoryDatabase(clock);
    ideas = DriftIdeaRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
    );
    briefs = DriftBriefRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
    );
    ideaId = (await ideas.capture(
      title: 'Fatura hatırlatıcı',
      importance: Importance.high,
    )).id;
    clock.advance(day);
    await ideas.startResearch(ideaId);
    // ALPHA-A4: go'yu KANIT kuralından geçiren destekleyen kanıt.
    await addEvidence(db, clock, ideaId);
    clock.advance(h);
  });
  tearDown(() => db.close());

  test(
    'gönderim: bekleyen öneri olarak kaydedilir, ajan olayı yazılır',
    () async {
      final r = await briefs.submit(brief(), via: ImportVia.clipboard);
      expect(r, isA<Submitted>());
      final c = (await briefs.current(ideaId))!;
      expect(c.status, BriefStatus.pending);
      expect(c.source, 'agent:unknown via clipboard');
      expect(c.resolvedAt, isNull);
      expect(c.brief.summary, 'Özet');
      final e = await lastEvent();
      expect(e.type, 'brief.submitted');
      expect(e.actor, 'agent');
      expect(jsonDecode(e.payload), {
        'suggestionId': (r as Submitted).suggestionId,
        'source': 'agent:unknown via clipboard',
      });
    },
  );

  test(
    'geçersiz girdi ve araştırmada olmayan fikir reddedilir, kayıt oluşmaz',
    () async {
      expect(
        await briefs.submit('bozuk', via: ImportVia.clipboard),
        isA<SubmitRejected>(),
      );
      final pool = (await ideas.capture(
        title: 'Havuzdaki',
        importance: Importance.low,
      )).id;
      final r = await briefs.submit(brief(id: pool), via: ImportVia.file);
      expect((r as SubmitRejected).issues, const [
        BriefIssue('ideaId', 'Bu fikir araştırmada değil'),
      ]);
      expect(
        await briefs.submit(brief(id: 'yok'), via: ImportVia.file),
        isA<SubmitRejected>(),
      );
      expect(await briefs.current(ideaId), isNull);
      expect(await db.select(db.suggestions).get(), isEmpty);
    },
  );

  test('ikinci gönderim ilkinin süresini doldurur', () async {
    final first = await submitted(brief());
    clock.advance(h);
    await submitted(brief(over: {'summary': 'İkinci'}));
    final c = (await briefs.current(ideaId))!;
    expect(c.status, BriefStatus.pending);
    expect(c.brief.summary, 'İkinci');
    await expectLater(
      briefs.accept(first),
      throwsA(
        isA<BriefStateError>().having(
          (e) => e.status,
          'status',
          BriefStatus.expired,
        ),
      ),
    );
  });

  test("kabul K3'ü karşılar: go kararı istisnasız verilir", () async {
    expect(await go(), const Blocked([K3Violation()]));
    final s = await submitted(brief());
    expect(await go(), const Blocked([K3Violation()]));
    final accepted = await briefs.accept(s);
    expect(accepted.status, BriefStatus.accepted);
    expect(accepted.resolvedAt, clock.now());
    final r = await go();
    expect((r as Applied).overridden, isEmpty);
  });

  test("ret gerekçe ister ve K3'ü karşılamaz", () async {
    final s = await submitted(brief());
    await expectLater(
      briefs.reject(s, reason: '  '),
      throwsA(
        isA<ValidationError>().having(
          (e) => e.field,
          'field',
          IdeaField.reason,
        ),
      ),
    );
    expect(
      (await briefs.reject(s, reason: ' Rakipler eksik ')).status,
      BriefStatus.rejected,
    );
    final e = await lastEvent();
    expect(e.type, 'brief.rejected');
    expect(e.actor, 'user');
    expect(jsonDecode(e.payload), {
      'suggestionId': s,
      'reason': 'Rakipler eksik',
    });
    expect(await go(), const Blocked([K3Violation()]));
  });

  test('yeniden açılan fikirde eski kabul edilmiş dosya sayılmaz', () async {
    await briefs.accept(await submitted(brief()));
    await ideas.decide(
      ideaId,
      verdict: Verdict.parked,
      rationale: 'Şimdi değil',
    );
    clock.advance(h);
    await ideas.reopen(ideaId, reason: 'Yeniden bakıyorum');
    clock.advance(day);
    await ideas.startResearch(ideaId);
    expect(await go(), const Blocked([K3Violation()]));
  });

  test('karar bekleyen dosyanın süresini doldurur', () async {
    await submitted(brief());
    await ideas.decide(ideaId, verdict: Verdict.noGo, rationale: 'Pazar küçük');
    final c = (await briefs.current(ideaId))!;
    expect(c.status, BriefStatus.expired);
    expect(c.resolvedAt, clock.now());
  });

  test('sahiplik: başka kullanıcı ne gönderebilir ne kabul edebilir', () async {
    final s = await submitted(brief());
    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            id: 'other',
            name: 'Other',
            createdAt: clock.now(),
          ),
        );
    final other = DriftBriefRepository(db, userId: 'other', clock: clock);
    expect(
      await other.submit(brief(), via: ImportVia.clipboard),
      isA<SubmitRejected>(),
    );
    await expectLater(other.accept(s), throwsA(isA<NotFoundError>()));
    expect(await other.current(ideaId), isNull);
  });

  test('yeni araştırma turunda önceki turun dosyası güncel sayılmaz', () async {
    await briefs.accept(await submitted(brief()));
    await ideas.decide(ideaId, verdict: Verdict.noGo, rationale: 'Şimdi değil');
    clock.advance(h);
    await ideas.reopen(ideaId, reason: 'Yeniden');
    // Araştırmada değil: son turun en yeni dosyası.
    expect((await briefs.current(ideaId))!.status, BriefStatus.accepted);
    clock.advance(day);
    expect(await ideas.startResearch(ideaId), isA<Applied>());
    expect(await briefs.current(ideaId), isNull);
    clock.advance(h);
    await submitted(brief(over: {'summary': 'Yeni tur'}));
    final c = (await briefs.current(ideaId))!;
    expect(c.status, BriefStatus.pending);
    expect(c.brief.summary, 'Yeni tur');
  });

  test('başka fikrin dosyası kendi fikrine yazılır', () async {
    final b = (await ideas.capture(
      title: 'B',
      importance: Importance.medium,
    )).id;
    clock.advance(day);
    expect(
      await ideas.startResearch(
        b,
        overrideReason: 'İkisine birlikte bakılmalı',
      ),
      isA<Applied>(),
    );
    clock.advance(h);
    final r = await briefs.submit(brief(id: b), via: ImportVia.share);
    expect(r, isA<Submitted>());
    expect((r as Submitted).ideaId, b);
    expect(await briefs.current(ideaId), isNull);
    expect((await briefs.current(b))!.ideaId, b);
  });

  test('kaynak içe alma yolunu taşır', () async {
    await briefs.submit(brief(), via: ImportVia.share);
    final c = (await briefs.current(ideaId))!;
    expect(c.source, 'agent:unknown via share');
    expect(c.via, ImportVia.share);
  });

  test('reddedilen dosyada gerekçe kayıtla birlikte gelir', () async {
    final s = await submitted(brief());
    expect((await briefs.current(ideaId))!.rejectReason, isNull);
    final rejected = await briefs.reject(s, reason: 'Rakipler eksik');
    expect(rejected.rejectReason, 'Rakipler eksik');
    expect((await briefs.current(ideaId))!.rejectReason, 'Rakipler eksik');
    await expectLater(
      briefs.accept(s),
      throwsA(
        isA<BriefStateError>().having(
          (e) => e.status,
          'status',
          BriefStatus.rejected,
        ),
      ),
    );
  });

  test('watchCurrent: gönderim akışa düşer', () async {
    final pending = expectLater(
      briefs.watchCurrent(ideaId),
      emitsThrough(
        predicate<BriefRecord?>((r) => r?.status == BriefStatus.pending),
      ),
    );
    await briefs.submit(brief(), via: ImportVia.clipboard);
    await pending;
  });

  test('saklanmış dosya yeniden doğrulanmaz: güncel kuralların reddettiği kayıt da açılır', () async {
    final stored = brief(
      over: {
        'summary': '  ',
        'demandSignals': [
          {
            'sourceUrl': 'https://ornek',
            'accessedAt': 'dün',
            'claim': 'c',
            'strength': 'çok',
          },
        ],
        'recommendation': {'verdict': 'belki', 'rationale': ''},
      },
    );
    await db
        .into(db.suggestions)
        .insert(
          SuggestionsCompanion.insert(
            id: 'eski',
            ownerId: AppDatabase.localUserId,
            ideaId: Value(ideaId),
            kind: 'research_brief',
            payload: jsonEncode(stored),
            status: const Value('accepted'),
            source: 'agent:unknown via file',
            createdAt: clock.now(),
            resolvedAt: Value(clock.now()),
          ),
        );
    final c = (await briefs.current(ideaId))!;
    expect(c.id, 'eski');
    expect(c.status, BriefStatus.accepted);
    expect(c.brief.summary, '  ');
    expect(c.brief.demandSignals.single.sourceUrl, 'https://ornek');
    expect(c.brief.demandSignals.single.strength, Strength.weak);
    expect(c.brief.recommendation.verdict, BriefVerdict.park);
    expect(c.brief.recommendation.confidence, Confidence.low);
    expect(
      await briefs.watchCurrent(ideaId).first,
      isA<BriefRecord>().having((r) => r.id, 'id', 'eski'),
    );
    // K3'ü hâlâ karşılar.
    expect((await go() as Applied).overridden, isEmpty);
  });

  test('karardan sonra bekleyen dosya kabul edilemez', () async {
    final s = await submitted(brief());
    await ideas.decide(ideaId, verdict: Verdict.noGo, rationale: 'Pazar küçük');
    await expectLater(
      briefs.accept(s),
      throwsA(
        isA<BriefStateError>().having(
          (e) => e.status,
          'status',
          BriefStatus.expired,
        ),
      ),
    );
  });

  test('watchCurrent: ret akışa gerekçeyle düşer', () async {
    final s = await submitted(brief());
    final rejected = expectLater(
      briefs.watchCurrent(ideaId),
      emitsThrough(
        predicate<BriefRecord?>(
          (r) =>
              r?.status == BriefStatus.rejected &&
              r?.rejectReason == 'Rakipler eksik',
        ),
      ),
    );
    await briefs.reject(s, reason: 'Rakipler eksik');
    await rejected;
  });
}
