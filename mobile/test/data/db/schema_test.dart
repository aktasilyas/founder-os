import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';

import '../../support/fixed_clock.dart';
import '../../support/test_database.dart';

final t0 = DateTime.utc(2026, 12, 1, 12);

Matcher throwsContaining(String part) =>
    throwsA(predicate<Object>((e) => '$e'.contains(part)));

IdeasCompanion idea({
  String id = 'i1',
  String ownerId = AppDatabase.localUserId,
  String title = 'Fikir',
  int importance = 2,
  String? status,
  DateTime? pooledAt,
}) => IdeasCompanion.insert(
  id: id,
  ownerId: ownerId,
  title: title,
  importance: importance,
  createdAt: t0,
  pooledAt: pooledAt ?? t0,
  status: status == null ? const Value.absent() : Value(status),
);

void main() {
  // Dosya testleri aynı dosyayı art arda açar; uyarı gürültüdür.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  setUp(() => db = memoryDatabase(FixedClock(t0)));
  tearDown(() => db.close());

  test('ilk açılış: yerel kullanıcıyı bir kez ekler', () async {
    final dir = Directory.systemTemp.createTempSync('fos-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/founder-os.db');
    for (var i = 0; i < 2; i++) {
      final d = AppDatabase(NativeDatabase(file), clock: FixedClock(t0));
      await d.select(d.users).get();
      await d.close();
    }
    final d = AppDatabase(NativeDatabase(file), clock: FixedClock(t0));
    addTearDown(d.close);
    final rows = await d.select(d.users).get();
    expect(rows.map((u) => (u.id, u.name)), [('local', '')]);
  });

  test('yeniden açılış: fikir ve olay kaydı korunur', () async {
    final dir = Directory.systemTemp.createTempSync('fos-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/founder-os.db');
    final first = AppDatabase(NativeDatabase(file), clock: FixedClock(t0));
    await first.into(first.ideas).insert(idea());
    await first
        .into(first.events)
        .insert(
          EventsCompanion.insert(
            ownerId: AppDatabase.localUserId,
            actor: 'user',
            type: 'idea.captured',
            createdAt: t0,
          ),
        );
    await first.close();
    final second = AppDatabase(NativeDatabase(file), clock: FixedClock(t0));
    addTearDown(second.close);
    expect((await second.select(second.ideas).get()).single.id, 'i1');
    expect(
      (await second.select(second.events).get()).single.type,
      'idea.captured',
    );
  });

  final rejected = <(String, IdeasCompanion, String)>[
    ('önem 4', idea(importance: 4), 'CHECK'),
    ('yalnız boşluk başlık', idea(title: '   '), 'CHECK'),
    ('121 karakter başlık', idea(title: 'a' * 121), 'CHECK'),
    ('karar tarihi olmadan go', idea(status: 'go'), 'CHECK'),
    (
      'başlangıç tarihi olmadan araştırma',
      idea(status: 'researching'),
      'CHECK',
    ),
    ('bilinmeyen sahip', idea(ownerId: 'yok'), 'FOREIGN KEY'),
  ];
  for (final (name, row, expected) in rejected) {
    test('ideas reddeder: $name', () async {
      await expectLater(
        db.into(db.ideas).insert(row),
        throwsContaining(expected),
      );
    });
  }

  test('decisions: hedefsiz, boş gerekçeli ve halefsiz "superseded" kayıt reddedilir', () async {
    await db.into(db.ideas).insert(idea());
    var n = 0;
    DecisionsCompanion d({
      String? ideaId = 'i1',
      String rationale = 'r',
      String? status,
    }) => DecisionsCompanion.insert(
      id: 'd-${n++}',
      ownerId: AppDatabase.localUserId,
      ideaId: Value(ideaId),
      category: 'idea',
      question: 'q',
      choice: 'go',
      rationale: rationale,
      decidedAt: t0,
      status: status == null ? const Value.absent() : Value(status),
    );
    await expectLater(
      db.into(db.decisions).insert(d(ideaId: null)),
      throwsContaining('CHECK'),
    );
    await expectLater(
      db.into(db.decisions).insert(d(rationale: '  ')),
      throwsContaining('CHECK'),
    );
    await expectLater(
      db.into(db.decisions).insert(d(status: 'superseded')),
      throwsContaining('CHECK'),
    );
    await db.into(db.decisions).insert(d());
    expect(await db.select(db.decisions).get(), hasLength(1));
  });

  group('suggestions', () {
    var n = 0;
    SuggestionsCompanion s({
      String? ideaId = 'i1',
      String? projectId,
      DateTime? resolvedAt,
      String kind = 'research_brief',
      String? status,
      String source = 'agent:x',
    }) => SuggestionsCompanion.insert(
      id: 's-${n++}',
      ownerId: AppDatabase.localUserId,
      ideaId: Value(ideaId),
      projectId: Value(projectId),
      kind: kind,
      payload: '{}',
      source: source,
      createdAt: t0,
      resolvedAt: Value(resolvedAt),
      status: status == null ? const Value.absent() : Value(status),
    );

    setUp(() => db.into(db.ideas).insert(idea()));

    final rejectedSuggestions = <(String, SuggestionsCompanion Function())>[
      ('bilinmeyen tür', () => s(kind: 'note')),
      ('bilinmeyen durum', () => s(status: 'done', resolvedAt: t0)),
      ('yalnız boşluk kaynak', () => s(source: '   ')),
    ];
    for (final (name, row) in rejectedSuggestions) {
      test('suggestions reddeder: $name', () async {
        await expectLater(
          db.into(db.suggestions).insert(row()),
          throwsContaining('CHECK'),
        );
        expect(await db.select(db.suggestions).get(), isEmpty);
      });
    }

    test(
      'suggestions: hedefsiz ve "pending" iken çözülmüş kayıt reddedilir',
      () async {
        await expectLater(
          db.into(db.suggestions).insert(s(ideaId: null)),
          throwsContaining('CHECK'),
        );
        await expectLater(
          db.into(db.suggestions).insert(s(resolvedAt: t0)),
          throwsContaining('CHECK'),
        );
        await db.into(db.suggestions).insert(s());
        final row = await db.select(db.suggestions).getSingle();
        expect(row.status, 'pending');
        expect(row.resolvedAt, null);
        expect(row.createdAt, t0);
      },
    );

    test('suggestions: hem fikir hem proje hedefli kayıt reddedilir', () async {
      await expectLater(
        db.into(db.suggestions).insert(s(projectId: 'p1')),
        throwsContaining('CHECK'),
      );
      expect(await db.select(db.suggestions).get(), isEmpty);
    });
  });

  group('idea_evidence', () {
    var n = 0;
    IdeaEvidenceCompanion e({
      String ownerId = AppDatabase.localUserId,
      String ideaId = 'i1',
      String kind = 'manual',
      String polarity = 'supports',
      String strength = 'medium',
      String claim = 'Ekipler açık fiyat istiyor',
      String sourceRef = 'https://example.com/a',
      String? briefSuggestionId,
      String? dedupeKey,
    }) => IdeaEvidenceCompanion.insert(
      id: 'e-${n++}',
      ownerId: ownerId,
      ideaId: ideaId,
      kind: kind,
      polarity: polarity,
      strength: strength,
      claim: claim,
      sourceRef: sourceRef,
      observedAt: t0,
      briefSuggestionId: Value(briefSuggestionId),
      dedupeKey: dedupeKey ?? 'k-$n',
      createdAt: t0,
    );

    setUp(() async {
      await db.into(db.ideas).insert(idea());
      await db
          .into(db.suggestions)
          .insert(
            SuggestionsCompanion.insert(
              id: 's1',
              ownerId: AppDatabase.localUserId,
              ideaId: const Value('i1'),
              kind: 'research_brief',
              payload: '{}',
              source: 'agent:x',
              createdAt: t0,
            ),
          );
    });

    test('geçerli elle ve dosyadan kayıt eklenir', () async {
      await db.into(db.ideaEvidence).insert(e());
      await db
          .into(db.ideaEvidence)
          .insert(e(kind: 'brief', briefSuggestionId: 's1'));
      final rows = await db.select(db.ideaEvidence).get();
      expect(rows.map((r) => r.kind), ['manual', 'brief']);
      expect(rows.first.observedAt, t0);
      expect(rows.first.observedAt.isUtc, isTrue);
    });

    final rejected = <(String, IdeaEvidenceCompanion Function(), String)>[
      ('bilinmeyen tür', () => e(kind: 'note'), 'CHECK'),
      ('bilinmeyen yön', () => e(polarity: 'neutral'), 'CHECK'),
      ('bilinmeyen güç', () => e(strength: 'huge'), 'CHECK'),
      ('boş iddia', () => e(claim: '   '), 'CHECK'),
      ('281 karakter iddia', () => e(claim: 'a' * 281), 'CHECK'),
      ('kırpılmamış iddia', () => e(claim: ' a '), 'CHECK'),
      ('boş kaynak', () => e(sourceRef: ''), 'CHECK'),
      ('501 karakter kaynak', () => e(sourceRef: 'k' * 501), 'CHECK'),
      ('kırpılmamış kaynak', () => e(sourceRef: 'k '), 'CHECK'),
      ('brief türü öneri kimliksiz', () => e(kind: 'brief'), 'CHECK'),
      ('manual türü öneri kimlikli', () => e(briefSuggestionId: 's1'), 'CHECK'),
      ('bilinmeyen sahip', () => e(ownerId: 'yok'), 'FOREIGN KEY'),
      ('bilinmeyen fikir', () => e(ideaId: 'yok'), 'FOREIGN KEY'),
      (
        'bilinmeyen öneri',
        () => e(kind: 'brief', briefSuggestionId: 'yok'),
        'FOREIGN KEY',
      ),
    ];
    for (final (name, row, part) in rejected) {
      test('idea_evidence reddeder: $name', () async {
        await expectLater(
          db.into(db.ideaEvidence).insert(row()),
          throwsContaining(part),
        );
        expect(await db.select(db.ideaEvidence).get(), isEmpty);
      });
    }

    test('sınırlar: 280 karakter iddia ve 500 karakter kaynak geçer', () async {
      await db
          .into(db.ideaEvidence)
          .insert(e(claim: 'a' * 280, sourceRef: 'k' * 500));
      expect(await db.select(db.ideaEvidence).get(), hasLength(1));
    });

    test(
      'aynı sahip, fikir ve anahtar reddedilir; başka fikir geçer',
      () async {
        await db.into(db.ideas).insert(idea(id: 'i2'));
        await db.into(db.ideaEvidence).insert(e(dedupeKey: 'k'));
        await expectLater(
          db.into(db.ideaEvidence).insert(e(dedupeKey: 'k')),
          throwsContaining('UNIQUE'),
        );
        await db.into(db.ideaEvidence).insert(e(ideaId: 'i2', dedupeKey: 'k'));
        expect(await db.select(db.ideaEvidence).get(), hasLength(2));
      },
    );

    test('başka sahip aynı anahtarı kullanabilir', () async {
      await db
          .into(db.users)
          .insert(UsersCompanion.insert(id: 'other', name: '', createdAt: t0));
      await db.into(db.ideaEvidence).insert(e(dedupeKey: 'k'));
      await db
          .into(db.ideaEvidence)
          .insert(e(ownerId: 'other', dedupeKey: 'k'));
      expect(await db.select(db.ideaEvidence).get(), hasLength(2));
    });

    // R2: Dart doğrulaması ile CHECK kısıtının kararı karşılaştırılır.
    // Dart'ın kabul ettiği her metni veritabanı da kabul eder. NUL'u ikisi
    // de reddeder (SQLite `length()` ilk NUL'da durur). Öteki C0 denetim
    // karakterlerini CHECK geçirir, Dart reddeder: Dart bilerek daha katıdır.
    final samples = <(String, String, bool, bool)>[
      ('NUL yalnız', '\u0000', false, false),
      ('NUL başta', '\u0000abc', false, false),
      ('NUL ortada', 'ab\u0000cd', false, true),
      ('NUL sonda', 'abc\u0000', false, true),
      ('U+0001 ortada', 'a\u0001b', false, true),
      ('U+001F yalnız', '\u001F', false, true),
      ('U+001B başta', '\u001Babc', false, true),
      ('iç sekme', 'a\tb', true, true),
      ('iç satır sonu', 'a\nb', true, true),
      ('iç satır başı ve sonu', 'a\r\nb', true, true),
      ('kenarda boşluk, sekme ve satır sonu', ' \t a \n ', true, true),
    ];
    bool dartAccepts(String claim, String sourceRef) {
      try {
        EvidenceDraft(
          kind: EvidenceKind.manual,
          polarity: Polarity.supports,
          strength: Strength.medium,
          claim: claim,
          sourceRef: sourceRef,
          observedAt: t0,
        ).validated();
        return true;
      } on ValidationError {
        return false;
      }
    }

    Future<bool> dbAccepts(IdeaEvidenceCompanion row) async {
      try {
        await db.into(db.ideaEvidence).insert(row);
        return true;
      } on Object catch (e) {
        expect('$e', contains('CHECK'));
        return false;
      }
    }

    for (final (name, text, dartOk, dbOk) in samples) {
      test('Dart ve CHECK aynı kararda: iddia, $name', () async {
        expect(dartAccepts(text, 'k'), dartOk);
        expect(await dbAccepts(e(claim: text.trim())), dbOk);
      });
      test('Dart ve CHECK aynı kararda: kaynak, $name', () async {
        expect(dartAccepts('iddia', text), dartOk);
        expect(await dbAccepts(e(sourceRef: text.trim())), dbOk);
      });
    }

    test('sahip ve fikir indeksi var', () async {
      final rows = await db
          .customSelect("PRAGMA index_list('idea_evidence')")
          .get();
      expect(
        rows.map((r) => r.read<String>('name')),
        contains('idea_evidence_owner_idea_idx'),
      );
    });
  });

  test('events yalnız eklenir', () async {
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            ownerId: AppDatabase.localUserId,
            actor: 'user',
            type: 'idea.captured',
            createdAt: t0,
          ),
        );
    await expectLater(
      db.customStatement("UPDATE events SET type = 'x'"),
      throwsContaining('append-only'),
    );
    await expectLater(
      db.customStatement('DELETE FROM events'),
      throwsContaining('append-only'),
    );
  });

  test('zaman UTC milisaniye olarak saklanır', () async {
    final t = DateTime.utc(2026, 12, 1, 12, 0, 0, 123);
    await db.into(db.ideas).insert(idea(pooledAt: t));
    final raw = await db
        .customSelect('SELECT pooled_at FROM ideas')
        .getSingle();
    expect(raw.read<int>('pooled_at'), t.millisecondsSinceEpoch);
    final row = await db.select(db.ideas).getSingle();
    expect(row.pooledAt, t);
    expect(row.pooledAt.isUtc, isTrue);
  });
}
