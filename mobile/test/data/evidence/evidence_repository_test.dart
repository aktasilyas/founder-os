import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/evidence/drift_evidence_repository.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/evidence/evidence_repository.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../../support/brief_fixture.dart';
import '../../support/fixed_clock.dart';
import '../../support/test_database.dart';

const other = 'other';

Map<String, Object?> signal(
  String claim, {
  String url = 'https://forum.example.com/t/1',
  String strength = 'strong',
  String at = '2026-11-24',
}) => {
  'sourceUrl': url,
  'accessedAt': at,
  'claim': claim,
  'strength': strength,
};

/// İki talep sinyali ve bir şikâyet: aktarımda üç kanıt.
Map<String, Object?> briefWithEvidence(
  String ideaId, {
  List<Map<String, Object?>>? signals,
  List<Map<String, Object?>>? complaints,
}) => briefJson(
  ideaId,
  over: {
    'demandSignals':
        signals ??
        [
          signal('Ekipler açık fiyat istiyor'),
          signal(
            'Forumda haftada on soru',
            url: 'https://forum.example.com/t/2',
            strength: 'medium',
          ),
        ],
    'complaints':
        complaints ??
        [
          {
            'sourceUrl': 'https://reviews.example.com/r',
            'accessedAt': '2026-11-25',
            'theme': 'Fiyat',
            'paraphrase': 'Teklif almak zor',
          },
        ],
  },
);

void main() {
  const day = Duration(hours: 24);
  late FixedClock clock;
  late AppDatabase db;
  late DriftIdeaRepository ideas;
  late DriftBriefRepository briefs;
  late DriftEvidenceRepository repo;
  late String ideaId;

  Future<List<EventRow>> events() => db.select(db.events).get();
  Future<List<IdeaEvidenceRow>> rows() => db.select(db.ideaEvidence).get();

  Future<String> researchingIdea(DriftIdeaRepository r, String title) async {
    final id = (await r.capture(title: title, importance: Importance.high)).id;
    clock.advance(day);
    await r.startResearch(id);
    return id;
  }

  Future<String> submit(
    DriftBriefRepository b,
    Map<String, Object?> json,
  ) async {
    final r = await b.submit(json, via: ImportVia.clipboard);
    return (r as Submitted).suggestionId;
  }

  Future<String> acceptedBrief(String id, {Map<String, Object?>? json}) async {
    final s = await submit(briefs, json ?? briefWithEvidence(id));
    await briefs.accept(s);
    return s;
  }

  Future<EvidenceImport> importOnce() => repo.importFromBrief(ideaId);

  Future<Evidence> add({
    String claim = 'Kurucu görüşmesinde fiyat soruldu',
    String sourceRef = 'Görüşme notu 3',
    Polarity polarity = Polarity.supports,
    Strength strength = Strength.medium,
    String? idea,
  }) => repo.addManual(
    ideaId: idea ?? ideaId,
    polarity: polarity,
    strength: strength,
    claim: claim,
    sourceRef: sourceRef,
    observedAt: DateTime.utc(2026, 11, 20),
  );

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
    var n = 0;
    repo = DriftEvidenceRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
      newId: () => 'e${n++}',
    );
    ideaId = await researchingIdea(ideas, 'Fatura hatırlatıcı');
    clock.advance(const Duration(hours: 1));
  });
  tearDown(() => db.close());

  group('elle ekleme', () {
    test('geçerli ekleme kanıtı ve olayı yazar', () async {
      final e = await add(
        claim: '  Fiyat soruldu  ',
        strength: Strength.strong,
      );
      expect(
        (
          e.id,
          e.ideaId,
          e.kind,
          e.polarity,
          e.strength,
          e.claim,
          e.sourceRef,
          e.observedAt,
          e.briefSuggestionId,
          e.createdAt,
        ),
        (
          'e0',
          ideaId,
          EvidenceKind.manual,
          Polarity.supports,
          Strength.strong,
          'Fiyat soruldu',
          'Görüşme notu 3',
          DateTime.utc(2026, 11, 20),
          null,
          clock.now(),
        ),
      );
      final row = (await rows()).single;
      expect(
        row.dedupeKey,
        evidenceDedupeKey(row.sourceRef, row.claim, Polarity.supports),
      );
      final ev = (await events()).last;
      expect(
        (ev.type, ev.actor, ev.ownerId, ev.ideaId, ev.createdAt),
        (
          'idea_evidence.added',
          'user',
          AppDatabase.localUserId,
          ideaId,
          clock.now(),
        ),
      );
      expect(jsonDecode(ev.payload), {
        'evidenceId': 'e0',
        'kind': 'manual',
        'polarity': 'supports',
      });
    });

    test(
      'tekrar: ilk kayıt kalır, hata türü ve gücü taşır, yazım yok',
      () async {
        await add(strength: Strength.strong);
        final before = (await events()).length;
        await expectLater(
          add(
            claim: 'KURUCU   görüşmesinde fiyat soruldu',
            sourceRef: ' Görüşme  notu 3 ',
            strength: Strength.weak,
          ),
          throwsA(
            isA<DuplicateEvidenceError>()
                .having((e) => e.existingId, 'existingId', 'e0')
                .having((e) => e.kind, 'kind', EvidenceKind.manual)
                .having((e) => e.strength, 'strength', Strength.strong),
          ),
        );
        expect((await rows()).map((r) => (r.id, r.strength)), [
          ('e0', 'strong'),
        ]);
        expect(await events(), hasLength(before));
      },
    );

    test('zıt yön ayrı kayıttır; iki sırada da puan aynı', () async {
      await add(strength: Strength.strong);
      await add(polarity: Polarity.contradicts, strength: Strength.weak);
      final s1 = (await repo.watchSummaries().first)[ideaId];

      final other = await researchingIdeaSecond(db, ideas, clock);
      await add(
        idea: other,
        polarity: Polarity.contradicts,
        strength: Strength.weak,
      );
      await add(idea: other, strength: Strength.strong);
      final s2 = (await repo.watchSummaries().first)[other];
      expect(s1, const EvidenceSummary(supports: 1, contradicts: 1, score: 2));
      expect(s2, s1);
    });

    final invalid = <(String, String, String, IdeaField)>[
      ('boş iddia', '   ', 'k', IdeaField.claim),
      ('281 karakter iddia', 'a' * 281, 'k', IdeaField.claim),
      ('boş kaynak', 'iddia', '', IdeaField.sourceRef),
      ('501 karakter kaynak', 'iddia', 'k' * 501, IdeaField.sourceRef),
      ('NUL iddia', '\u0000', 'k', IdeaField.claim),
      ('NUL içeren iddia', 'Ekipler\u0000istiyor', 'k', IdeaField.claim),
      ('denetim karakterli iddia', 'a\u0001b', 'k', IdeaField.claim),
      ('NUL kaynak', 'iddia', '\u0000', IdeaField.sourceRef),
      ('denetim karakterli kaynak', 'iddia', 'k\u001F', IdeaField.sourceRef),
    ];
    for (final (name, claim, source, field) in invalid) {
      test('geçersiz alan: $name', () async {
        final before = (await events()).length;
        await expectLater(
          add(claim: claim, sourceRef: source),
          throwsA(
            isA<ValidationError>().having((e) => e.field, 'field', field),
          ),
        );
        expect(await rows(), isEmpty);
        expect(await events(), hasLength(before));
      });
    }

    test('var olmayan ya da başka sahibin fikri: NotFoundError', () async {
      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(id: other, name: '', createdAt: clock.now()),
          );
      final foreign = await DriftIdeaRepository(
        db,
        userId: other,
        clock: clock,
      ).capture(title: 'Ötekinin fikri', importance: Importance.low);
      await expectLater(add(idea: 'yok'), throwsA(isA<NotFoundError>()));
      await expectLater(add(idea: foreign.id), throwsA(isA<NotFoundError>()));
      expect(await rows(), isEmpty);
    });
  });

  group('sahiplik', () {
    test('başka sahibin kaydı akışlarda görünmez', () async {
      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(id: other, name: '', createdAt: clock.now()),
          );
      final otherIdeas = DriftIdeaRepository(db, userId: other, clock: clock);
      final otherRepo = DriftEvidenceRepository(
        db,
        userId: other,
        clock: clock,
        newId: () => 'x1',
      );
      final foreign = await otherIdeas.capture(
        title: 'Ötekinin fikri',
        importance: Importance.low,
      );
      await otherRepo.addManual(
        ideaId: foreign.id,
        polarity: Polarity.supports,
        strength: Strength.strong,
        claim: 'iddia',
        sourceRef: 'kaynak',
        observedAt: clock.now(),
      );
      await add();

      expect(await repo.watchForIdea(foreign.id).first, isEmpty);
      expect((await repo.watchForIdea(ideaId).first).map((e) => e.id), ['e0']);
      expect((await repo.watchSummaries().first).keys, [ideaId]);
      expect((await otherRepo.watchSummaries().first).keys, [foreign.id]);
    });
  });

  group('akışlar', () {
    test('watchSummaries her yazımda yeni değer verir', () async {
      final stream = repo.watchSummaries();
      final expectation = expectLater(
        stream,
        emitsInOrder([
          <String, EvidenceSummary>{},
          {
            ideaId: const EvidenceSummary(
              supports: 1,
              contradicts: 0,
              score: 2,
            ),
          },
          {
            ideaId: const EvidenceSummary(
              supports: 1,
              contradicts: 1,
              score: 1,
            ),
          },
        ]),
      );
      await pumpEventQueue();
      await add();
      await pumpEventQueue();
      await add(polarity: Polarity.contradicts, strength: Strength.weak);
      await expectation;
    });

    test('watchForIdea kayıt sırasıyla verir', () async {
      await add(claim: 'bir');
      clock.advance(const Duration(minutes: 1));
      await add(claim: 'iki');
      expect((await repo.watchForIdea(ideaId).first).map((e) => e.claim), [
        'bir',
        'iki',
      ]);
    });
  });

  group('düzeltme turu R1: uçtan uca (submit → accept → import)', () {
    Future<List<EventRow>> importEvents() async => [
      for (final e in await events())
        if (e.type == 'idea_evidence.imported') e,
    ];

    test('geçersiz takvim günü atlanır; geçerli kardeşler UTC gün başıyla '
        'aktarılır', () async {
      final s = await acceptedBrief(
        ideaId,
        json: briefWithEvidence(
          ideaId,
          signals: [
            signal('Ekipler açık fiyat istiyor'),
            signal('Şubat otuz bir', at: '2026-02-31'),
          ],
        ),
      );
      expect(await importOnce(), (added: 2, skipped: 1));
      final saved = await repo.watchForIdea(ideaId).first;
      expect(saved.map((e) => (e.claim, e.observedAt)), [
        ('Ekipler açık fiyat istiyor', DateTime.utc(2026, 11, 24)),
        ('Fiyat: Teklif almak zor', DateTime.utc(2026, 11, 25)),
      ]);
      expect(saved.every((e) => e.observedAt.isUtc), isTrue);
      expect(jsonDecode((await importEvents()).single.payload), {
        'suggestionId': s,
        'added': 2,
        'skipped': 1,
      });

      final before = (await events()).length;
      expect(await importOnce(), (added: 0, skipped: 3));
      expect(await events(), hasLength(before));
      expect(await rows(), hasLength(2));
    });

    test(
      'boş şikâyet kanıt olmaz; teması boş şikâyet yalnız açıklama',
      () async {
        final s = await acceptedBrief(
          ideaId,
          json: briefWithEvidence(
            ideaId,
            signals: [],
            complaints: [
              {
                'sourceUrl': 'https://reviews.example.com/r',
                'accessedAt': '2026-11-25',
                'theme': 'Fiyat',
                'paraphrase': '   ',
              },
              {
                'sourceUrl': 'https://reviews.example.com/s',
                'accessedAt': '2026-11-25',
                'theme': '',
                'paraphrase': 'Destek yavaş',
              },
            ],
          ),
        );
        expect(await importOnce(), (added: 1, skipped: 1));
        expect((await rows()).single.claim, 'Destek yavaş');
        expect(jsonDecode((await importEvents()).single.payload), {
          'suggestionId': s,
          'added': 1,
          'skipped': 1,
        });
        expect(await importOnce(), (added: 0, skipped: 2));
        expect(await importEvents(), hasLength(1));
      },
    );

    test('saklanmış eski dosyada eksik ve bozuk tarih: hata yok, kardeş '
        'aktarılır', () async {
      final at = clock.now().millisecondsSinceEpoch;
      await db.customStatement(
        'INSERT INTO suggestions (id, owner_id, idea_id, kind, payload, status, '
        'source, created_at, resolved_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'legacy',
          AppDatabase.localUserId,
          ideaId,
          'research_brief',
          jsonEncode(
            briefWithEvidence(
              ideaId,
              signals: [
                {
                  'sourceUrl': 'https://forum.example.com/t/9',
                  'claim': 'Tarihsiz',
                  'strength': 'strong',
                },
                signal('Bozuk tarih', at: 'dün'),
                signal('Geçerli kardeş', at: '2026-11-20'),
              ],
              complaints: [],
            ),
          ),
          'accepted',
          'agent:eski',
          at,
          at,
        ],
      );
      expect(await repo.watchImportable(ideaId).first, isTrue);
      expect(await importOnce(), (added: 1, skipped: 2));
      final row = (await repo.watchForIdea(ideaId).first).single;
      expect(
        (row.claim, row.observedAt, row.briefSuggestionId),
        ('Geçerli kardeş', DateTime.utc(2026, 11, 20), 'legacy'),
      );
      expect(jsonDecode((await importEvents()).single.payload), {
        'suggestionId': 'legacy',
        'added': 1,
        'skipped': 2,
      });
      expect(await importOnce(), (added: 0, skipped: 3));
      expect(await importEvents(), hasLength(1));
    });

    test('hiçbir satır geçerli değilse ne kanıt ne olay yazılır', () async {
      await acceptedBrief(
        ideaId,
        json: briefWithEvidence(
          ideaId,
          signals: [signal('Olmayan gün', at: '2026-04-31')],
          complaints: [],
        ),
      );
      final before = (await events()).length;
      expect(await importOnce(), (added: 0, skipped: 1));
      expect(await rows(), isEmpty);
      expect(await events(), hasLength(before));
    });
  });

  group('düzeltme turu R2: denetim karakterli satır', () {
    Future<List<EventRow>> importEvents() async => [
      for (final e in await events())
        if (e.type == 'idea_evidence.imported') e,
    ];

    Future<void> expectOneAddedOneSkipped(String s, String keptClaim) async {
      expect(await importOnce(), (added: 1, skipped: 1));
      expect((await rows()).single.claim, keptClaim);
      expect(jsonDecode((await importEvents()).single.payload), {
        'suggestionId': s,
        'added': 1,
        'skipped': 1,
      });
      final before = (await events()).length;
      expect(await importOnce(), (added: 0, skipped: 2));
      expect(await events(), hasLength(before));
      expect(await rows(), hasLength(1));
    }

    test(
      'NUL iddialı talep sinyali atlanır; geçerli kardeş aktarılır',
      () async {
        final s = await acceptedBrief(
          ideaId,
          json: briefWithEvidence(
            ideaId,
            signals: [signal('Ekipler açık fiyat istiyor'), signal('\u0000')],
            complaints: [],
          ),
        );
        await expectOneAddedOneSkipped(s, 'Ekipler açık fiyat istiyor');
      },
    );

    test(
      'NUL ile başlayan açıklama ve boş tema atlanır; kardeş aktarılır',
      () async {
        final s = await acceptedBrief(
          ideaId,
          json: briefWithEvidence(
            ideaId,
            signals: [signal('Ekipler açık fiyat istiyor')],
            complaints: [
              {
                'sourceUrl': 'https://reviews.example.com/r',
                'accessedAt': '2026-11-25',
                'theme': '',
                'paraphrase': '\u0000Destek yavaş',
              },
            ],
          ),
        );
        await expectOneAddedOneSkipped(s, 'Ekipler açık fiyat istiyor');
      },
    );
  });

  group('içe aktarma', () {
    test('geçerli kabul edilmiş dosya aktarılır', () async {
      final s = await acceptedBrief(ideaId);
      expect(await repo.watchImportable(ideaId).first, isTrue);
      final result = await importOnce();
      expect(result, (added: 3, skipped: 0));

      final saved = await repo.watchForIdea(ideaId).first;
      expect(
        saved.map((e) => (e.kind, e.polarity, e.strength, e.briefSuggestionId)),
        [
          (EvidenceKind.brief, Polarity.supports, Strength.strong, s),
          (EvidenceKind.brief, Polarity.supports, Strength.medium, s),
          (EvidenceKind.brief, Polarity.supports, Strength.weak, s),
        ],
      );
      final ev = (await events()).last;
      expect(
        (ev.type, ev.actor, ev.ownerId, ev.ideaId),
        ('idea_evidence.imported', 'user', AppDatabase.localUserId, ideaId),
      );
      expect(jsonDecode(ev.payload), {
        'suggestionId': s,
        'added': 3,
        'skipped': 0,
      });
      expect(
        (await events()).where((e) => e.type.startsWith('idea_evidence')),
        hasLength(1),
      );
    });

    test('art arda ikinci çağrı added = 0 döner, olay yazmaz', () async {
      await acceptedBrief(ideaId);
      await importOnce();
      final before = (await events()).length;
      expect(await importOnce(), (added: 0, skipped: 3));
      expect(await rows(), hasLength(3));
      expect(await events(), hasLength(before));
    });

    test('örtüşen iki çağrı toplamda bir kez aktarır', () async {
      await acceptedBrief(ideaId);
      final results = await Future.wait([importOnce(), importOnce()]);
      expect(results.map((r) => r.added).toList()..sort(), [0, 3]);
      expect(await rows(), hasLength(3));
      expect(
        (await events()).where((e) => e.type == 'idea_evidence.imported'),
        hasLength(1),
      );
    });

    test('dosya içindeki tekrar ve geçersiz satır atlanır', () async {
      await acceptedBrief(
        ideaId,
        json: briefWithEvidence(
          ideaId,
          signals: [
            signal('Aynı iddia'),
            signal('  aynı   iddia '),
            signal('a' * 281),
          ],
        ),
      );
      expect(await importOnce(), (added: 2, skipped: 2));
    });

    test(
      'aktarılmış kanıtı elle yeniden eklemek: türü brief olan tekrar',
      () async {
        await acceptedBrief(ideaId);
        await importOnce();
        await expectLater(
          add(
            claim: 'ekipler açık fiyat istiyor',
            sourceRef: 'https://FORUM.example.com/t/1/#x',
            strength: Strength.weak,
          ),
          throwsA(
            isA<DuplicateEvidenceError>()
                .having((e) => e.kind, 'kind', EvidenceKind.brief)
                .having((e) => e.strength, 'strength', Strength.strong),
          ),
        );
      },
    );

    test('bekleyen dosya: hata, aktarılabilir değil', () async {
      final s = await submit(briefs, briefWithEvidence(ideaId));
      expect(await repo.watchImportable(ideaId).first, isFalse);
      await expectLater(
        importOnce(),
        throwsA(
          isA<BriefStateError>()
              .having((e) => e.suggestionId, 'id', s)
              .having((e) => e.status, 'status', BriefStatus.pending),
        ),
      );
      expect(await rows(), isEmpty);
    });

    test('reddedilmiş dosya: hata', () async {
      final s = await submit(briefs, briefWithEvidence(ideaId));
      await briefs.reject(s, reason: 'Kaynak zayıf');
      expect(await repo.watchImportable(ideaId).first, isFalse);
      await expectLater(
        importOnce(),
        throwsA(
          isA<BriefStateError>().having(
            (e) => e.status,
            'status',
            BriefStatus.rejected,
          ),
        ),
      );
    });

    test('önceki araştırma turunda kabul edilmiş dosya: hata', () async {
      await acceptedBrief(ideaId);
      clock.advance(day);
      // Yeni tur: araştırma başlangıcı dosyadan sonraya taşınır.
      await db.customStatement(
        'UPDATE ideas SET research_started_at = ? WHERE id = ?',
        [clock.now().millisecondsSinceEpoch, ideaId],
      );
      expect(await repo.watchImportable(ideaId).first, isFalse);
      await expectLater(importOnce(), throwsA(isA<BriefStateError>()));
      expect(await rows(), isEmpty);
    });

    test('hiç dosya yok: hata', () async {
      expect(await repo.watchImportable(ideaId).first, isFalse);
      await expectLater(
        importOnce(),
        throwsA(isA<BriefStateError>().having((e) => e.suggestionId, 'id', '')),
      );
    });

    test(
      'eski kabul edilmiş dosya ile yeni bekleyen dosya: iki yöntem aynı seçim',
      () async {
        final accepted = await acceptedBrief(ideaId);
        clock.advance(const Duration(hours: 1));
        final pending = await submit(
          briefs,
          briefWithEvidence(ideaId, signals: [signal('Yeni turdan iddia')]),
        );
        expect(
          (await briefs.current(ideaId))!.id,
          pending,
          reason: 'güncel dosya bekleyen dosyadır',
        );
        expect(await repo.watchImportable(ideaId).first, isTrue);
        expect(await importOnce(), (added: 3, skipped: 0));
        final saved = await repo.watchForIdea(ideaId).first;
        expect(saved.map((e) => e.briefSuggestionId).toSet(), {accepted});
        expect(saved.map((e) => e.claim), isNot(contains('Yeni turdan iddia')));
      },
    );

    test('aynı turda iki kabul: en yeni dosya seçilir', () async {
      await acceptedBrief(ideaId);
      clock.advance(const Duration(hours: 1));
      final newer = await acceptedBrief(
        ideaId,
        json: briefWithEvidence(ideaId, signals: [signal('Yeni dosya')]),
      );
      final r = await importOnce();
      expect(r.added, 2);
      expect(
        (await repo.watchForIdea(ideaId).first).map((e) => e.briefSuggestionId),
        everyElement(newer),
      );
    });

    test('başka fikrin ya da başka sahibin dosyası alınmaz', () async {
      final second = await researchingIdeaSecond(db, ideas, clock);
      await acceptedBrief(second);

      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(id: other, name: '', createdAt: clock.now()),
          );
      // Başka sahibin aynı fikre bağlı kabul edilmiş dosyası (doğrudan satır).
      await db.customStatement(
        'INSERT INTO suggestions (id, owner_id, idea_id, kind, payload, status, '
        'source, created_at, resolved_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'foreign',
          other,
          ideaId,
          'research_brief',
          jsonEncode(briefWithEvidence(ideaId)),
          'accepted',
          'agent:x',
          clock.now().millisecondsSinceEpoch,
          clock.now().millisecondsSinceEpoch,
        ],
      );
      expect(await repo.watchImportable(ideaId).first, isFalse);
      await expectLater(importOnce(), throwsA(isA<BriefStateError>()));
      expect(await rows(), isEmpty);
      expect(await repo.importFromBrief(second), (added: 3, skipped: 0));
      expect((await rows()).map((r) => r.ideaId).toSet(), {second});
    });

    test('var olmayan fikir: NotFoundError', () async {
      await expectLater(
        repo.importFromBrief('yok'),
        throwsA(isA<NotFoundError>()),
      );
    });

    test('olay yazımı başarısızsa hiçbir kanıt kalmaz', () async {
      await acceptedBrief(ideaId);
      await db.customStatement(
        'CREATE TEMP TRIGGER fail_import BEFORE INSERT ON events '
        "WHEN NEW.type = 'idea_evidence.imported' "
        "BEGIN SELECT RAISE(ABORT, 'test: olay yazılamadı'); END",
      );
      final before = (await events()).length;
      await expectLater(
        importOnce(),
        throwsA(predicate<Object>((e) => '$e'.contains('olay yazılamadı'))),
      );
      expect(await rows(), isEmpty);
      expect(await events(), hasLength(before));
      expect(
        (await db
                .customSelect(
                  'SELECT count(*) AS c FROM idea_evidence WHERE idea_id = ?',
                  variables: [Variable.withString(ideaId)],
                )
                .getSingle())
            .read<int>('c'),
        0,
      );
    });
  });
}

/// İkinci araştırmadaki fikir. Araştırma sınırı 1 olduğu için kural yolu
/// kullanılamaz; fikir doğrudan veritabanında araştırmaya alınır (fikstür).
Future<String> researchingIdeaSecond(
  AppDatabase db,
  DriftIdeaRepository ideas,
  FixedClock clock,
) async {
  final idea = await ideas.capture(
    title: 'İkinci fikir',
    importance: Importance.medium,
  );
  await db.customStatement(
    "UPDATE ideas SET status = 'researching', research_started_at = ? "
    'WHERE id = ?',
    [clock.now().millisecondsSinceEpoch, idea.id],
  );
  return idea.id;
}
