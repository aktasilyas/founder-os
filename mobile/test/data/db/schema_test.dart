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

  group('hipotez ve deney (BETA-B1)', () {
    const dayMs = 24 * 60 * 60 * 1000;
    final ms0 = t0.millisecondsSinceEpoch;
    final day0 = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
    const local = AppDatabase.localUserId;

    Future<void> insertHyp({
      String id = 'h1',
      String? owner = local,
      String ideaId = 'i1',
      String kind = 'problem',
      String statement = 'Kurucular ödeme yapar',
      String verb = 'INSERT',
    }) => db.customStatement(
      '$verb INTO hypotheses (id, owner_id, idea_id, kind, statement, '
      'created_at) VALUES (?, ?, ?, ?, ?, ?)',
      [id, owner, ideaId, kind, statement, ms0],
    );

    Map<String, Object?> expRow([Map<String, Object?> over = const {}]) => {
      'id': 'x1',
      'owner_id': local,
      'hypothesis_id': 'h1',
      'method': 'Beş görüşme',
      'metric': 'ödeme isteyen görüşme',
      'unit': 'kişi',
      'direction': 'higher_is_better',
      'success_value': 3.0,
      'stop_value': 1.0,
      'deadline': day0 + 7 * dayMs,
      'created_at': ms0,
      ...over,
    };

    Future<void> insertExp([
      Map<String, Object?> over = const {},
      String verb = 'INSERT',
    ]) {
      final row = expRow(over);
      final cols = row.keys.join(', ');
      final marks = List.filled(row.length, '?').join(', ');
      return db.customStatement(
        '$verb INTO experiments ($cols) VALUES ($marks)',
        row.values.toList(),
      );
    }

    Future<void> setResult(Map<String, Object?> set, {String id = 'x1'}) =>
        db.customStatement(
          'UPDATE experiments SET '
          '${set.keys.map((k) => '$k = ?').join(', ')} WHERE id = ?',
          [...set.values, id],
        );

    Map<String, Object?> validResult([Map<String, Object?> over = const {}]) =>
        {
          'result_value': 2.0,
          'result_source': 'real',
          'result_ref': 'görüşme notu 3',
          'result_recorded_at': ms0 + dayMs,
          ...over,
        };

    Future<Map<String, List<Map<String, Object?>>>> snapshot() async => {
      for (final t in ['hypotheses', 'experiments', 'events'])
        t: [
          for (final r
              in await db
                  .customSelect(
                    // B1 tabloları WITHOUT ROWID (R1): kimliğe göre sıra.
                    'SELECT * FROM $t ORDER BY ${t == 'events' ? 'rowid' : 'id'}',
                  )
                  .get())
            r.data,
        ],
    };

    /// İşlem reddedilir; tablolar (satır sayısı ve değerler) aynı kalır.
    Future<void> rejects(Future<void> Function() run, [String? part]) async {
      final before = await snapshot();
      await expectLater(
        run(),
        part == null ? throwsA(anything) : throwsContaining(part),
      );
      expect(await snapshot(), before);
    }

    setUp(() async {
      await db.customStatement(
        'INSERT INTO users (id, name, created_at) VALUES (?, ?, ?)',
        ['other', '', ms0],
      );
      await db.into(db.ideas).insert(idea());
      await db.into(db.ideas).insert(idea(id: 'i2', ownerId: 'other'));
      await insertHyp();
      await insertHyp(id: 'h2', owner: 'other', ideaId: 'i2');
    });

    test('indeksler var', () async {
      final rows = await db
          .customSelect(
            'SELECT name FROM sqlite_master WHERE type = ?1 AND name IN '
            '(?2, ?3)',
            variables: [
              Variable.withString('index'),
              Variable.withString('hypotheses_owner_idea_idx'),
              Variable.withString('experiments_owner_hypothesis_idx'),
            ],
          )
          .get();
      expect(rows, hasLength(2));
    });

    group('hypotheses CHECK ve sahiplik', () {
      final cases = <(String, Map<String, Object?>, String)>[
        ('bilinmeyen tür', {'kind': 'x'}, 'CHECK'),
        ('boş cümle', {'statement': ''}, 'CHECK'),
        ('yalnız boşluk cümle', {'statement': '   '}, 'CHECK'),
        ('kırpılmamış cümle', {'statement': ' a'}, 'CHECK'),
        ('281 karakter cümle', {'statement': 'a' * 281}, 'CHECK'),
        // SQLite length() ilk NUL'da durur: baştaki NUL CHECK'e takılır.
        // Ortadaki NUL'u yalnız Dart reddeder (Dart ⊇ CHECK).
        ('NUL ile başlayan cümle', {'statement': '\u0000ab'}, 'CHECK'),
        ('başka sahibin fikri', {'ideaId': 'i2'}, 'owner chain'),
        ('sahip NULL', {'owner': null}, 'owner chain'),
        ('olmayan fikir', {'ideaId': 'yok'}, 'owner chain'),
        ('bilinmeyen sahip', {'owner': 'yok'}, 'owner chain'),
      ];
      for (final (name, over, part) in cases) {
        test('reddeder: $name', () async {
          await rejects(
            () => insertHyp(
              id: 'h9',
              kind: (over['kind'] ?? 'problem') as String,
              statement: (over['statement'] ?? 'cümle') as String,
              ideaId: (over['ideaId'] ?? 'i1') as String,
              owner: over.containsKey('owner')
                  ? over['owner'] as String?
                  : local,
            ),
            part,
          );
        });
      }

      test('280 karakter ve beş tür geçer', () async {
        await insertHyp(id: 'h3', statement: 'ğ' * 280);
        for (final k in [
          'icp',
          'problem',
          'channel',
          'price',
          'willingness_to_pay',
        ]) {
          await insertHyp(id: 'k-$k', kind: k);
        }
        expect(await db.select(db.hypotheses).get(), hasLength(8));
      });

      test('UPDATE ve DELETE reddedilir', () async {
        for (final sql in [
          "UPDATE hypotheses SET statement = 'yeni' WHERE id = 'h1'",
          "UPDATE hypotheses SET id = 'h7' WHERE id = 'h1'",
          "UPDATE hypotheses SET owner_id = 'other' WHERE id = 'h1'",
          "DELETE FROM hypotheses WHERE id = 'h1'",
        ]) {
          await rejects(() => db.customStatement(sql), 'immutable');
        }
      });

      test('aynı kimlikle INSERT ve INSERT OR REPLACE reddedilir', () async {
        await rejects(() => insertHyp(statement: 'başka'), 'immutable');
        await rejects(
          () => insertHyp(statement: 'başka', verb: 'INSERT OR REPLACE'),
          'immutable',
        );
        expect(
          (await db.select(db.hypotheses).get()).first.statement,
          'Kurucular ödeme yapar',
        );
      });

      // R1: rowid tablosunda yeni kimlik + var olan rowid ile REPLACE,
      // DELETE tetikleyicisi çalışmadan var olan satırı siliyordu.
      test('yeni kimlik ve var olan rowid ile INSERT OR REPLACE reddedilir', () async {
        await rejects(
          () => db.customStatement(
            'INSERT OR REPLACE INTO hypotheses (rowid, id, owner_id, idea_id, '
            'kind, statement, created_at) VALUES (1, ?, ?, ?, ?, ?, ?)',
            ['h9', local, 'i1', 'problem', 'başka', ms0],
          ),
        );
        expect((await db.select(db.hypotheses).get()).map((h) => h.id), [
          'h1',
          'h2',
        ]);
      });
    });

    group('experiments CHECK', () {
      final cases = <(String, Map<String, Object?>, String)>[
        ('boş yöntem', {'method': ''}, 'CHECK'),
        ('kırpılmamış yöntem', {'method': 'a '}, 'CHECK'),
        ('281 karakter yöntem', {'method': 'a' * 281}, 'CHECK'),
        ('121 karakter ölçüt', {'metric': 'a' * 121}, 'CHECK'),
        ('boş ölçüt', {'metric': ' '}, 'CHECK'),
        ('41 karakter birim', {'unit': 'a' * 41}, 'CHECK'),
        ('NUL içeren birim', {'unit': '\u0000'}, 'CHECK'),
        ('bilinmeyen yön', {'direction': 'up'}, 'CHECK'),
        ('yüksek iyi: eşit eşik', {'stop_value': 3.0}, 'CHECK'),
        ('yüksek iyi: ters eşik', {'stop_value': 4.0}, 'CHECK'),
        (
          'düşük iyi: eşit eşik',
          {'direction': 'lower_is_better', 'stop_value': 3.0},
          'CHECK',
        ),
        ('düşük iyi: ters eşik', {'direction': 'lower_is_better'}, 'CHECK'),
        ('başarı 1e15 üstü', {'success_value': 2e15}, 'CHECK'),
        ('durdurma -1e15 altı', {'stop_value': -2e15}, 'CHECK'),
        ('başarı +sonsuz', {'success_value': double.infinity}, 'CHECK'),
        ('durdurma -sonsuz', {'stop_value': double.negativeInfinity}, 'CHECK'),
        ('başarı metin', {'success_value': 'abc'}, 'CHECK'),
        ('başarı NaN (NULL olur)', {'success_value': double.nan}, 'NOT NULL'),
        ('durdurma NaN (NULL olur)', {'stop_value': double.nan}, 'NOT NULL'),
        ('son gün dün', {'deadline': day0 - dayMs}, 'CHECK'),
        ('son gün gün başı değil', {'deadline': day0 + 1}, 'CHECK'),
        ('başka sahibin hipotezi', {'hypothesis_id': 'h2'}, 'owner chain'),
        ('sahip NULL', {'owner_id': null}, 'owner chain'),
        ('olmayan hipotez', {'hypothesis_id': 'yok'}, 'owner chain'),
      ];
      for (final (name, over, part) in cases) {
        test('reddeder: $name', () async {
          await rejects(() => insertExp(over), part);
        });
      }

      test('sınırlar ve iki yön geçer; son gün bugün olabilir', () async {
        await insertExp({
          'id': 'a',
          'method': 'ğ' * 280,
          'metric': 'a' * 120,
          'unit': 'a' * 40,
          'success_value': 1e15,
          'stop_value': -1e15,
          'deadline': day0,
        });
        await insertExp({
          'id': 'b',
          'direction': 'lower_is_better',
          'success_value': 1.0,
          'stop_value': 3,
        });
        final rows = await db.select(db.experiments).get();
        expect(rows.map((r) => (r.id, r.stopValue)), [
          ('a', -1e15),
          ('b', 3.0),
        ]);
        expect(rows.every((r) => r.resultRecordedAt == null), isTrue);
      });

      group('yeni deney sonuçsuz yazılır', () {
        final singles = <String, Object?>{
          'result_value': 2.0,
          'result_source': 'synthetic',
          'result_ref': 'not',
          'result_recorded_at': ms0 + dayMs,
        };
        for (final MapEntry(:key, :value) in singles.entries) {
          test('yalnız $key dolu: reddedilir', () async {
            await rejects(() => insertExp({key: value}), 'written once');
          });
        }
        test('dördü birlikte geçerli dolu: reddedilir', () async {
          await rejects(() => insertExp(validResult()), 'written once');
        });
      });
    });

    group('sonuç yazımı', () {
      setUp(() => insertExp());

      test(
        'boş INSERT → tek geçerli UPDATE geçer, ikincisi reddedilir',
        () async {
          await setResult(validResult());
          final row = await db.select(db.experiments).getSingle();
          expect(
            (row.resultValue, row.resultSource, row.resultRef),
            (2.0, 'real', 'görüşme notu 3'),
          );
          expect(row.resultRecordedAt, t0.add(const Duration(days: 1)));
          await rejects(
            () => setResult(validResult({'result_value': 9.0})),
            'written once',
          );
          await rejects(
            () => setResult({
              'result_value': null,
              'result_source': null,
              'result_ref': null,
              'result_recorded_at': null,
            }),
            'written once',
          );
          await rejects(
            () => setResult({'result_ref': 'başka'}),
            'written once',
          );
        },
      );

      test('synthetic ve unknown kaynaksız geçer', () async {
        await insertExp({'id': 'x2'});
        await setResult(
          validResult({'result_source': 'synthetic', 'result_ref': null}),
        );
        await setResult(
          validResult({'result_source': 'unknown', 'result_ref': null}),
          id: 'x2',
        );
        expect(
          (await db.select(db.experiments).get()).map((r) => r.resultSource),
          ['synthetic', 'unknown'],
        );
      });

      final bad = <(String, Map<String, Object?>)>[
        ('yalnız değer', {'result_value': 2.0}),
        (
          'değer ve kaynak, zamansız',
          {'result_value': 2.0, 'result_source': 'synthetic'},
        ),
        (
          'kaynak ve zaman, değersiz',
          {'result_source': 'synthetic', 'result_recorded_at': ms0},
        ),
        ('yalnız result_ref', {'result_ref': 'not'}),
        ('real ile boş result_ref', validResult({'result_ref': null})),
        ('boş result_ref', validResult({'result_ref': ''})),
        ('kırpılmamış result_ref', validResult({'result_ref': ' a'})),
        ('501 karakter result_ref', validResult({'result_ref': 'a' * 501})),
        ('bilinmeyen kaynak', validResult({'result_source': 'x'})),
        (
          'kayıt anı oluşturmadan önce',
          validResult({'result_recorded_at': ms0 - 1}),
        ),
        ('değer NaN (NULL olur)', validResult({'result_value': double.nan})),
        ('değer +sonsuz', validResult({'result_value': double.infinity})),
        ('değer 1e15 üstü', validResult({'result_value': 2e15})),
        ('değer metin', validResult({'result_value': 'abc'})),
      ];
      for (final (name, set) in bad) {
        test('reddeder: $name', () async {
          await rejects(() => setResult(set));
        });
      }

      final locked = <String, Object?>{
        'id': 'x9',
        'owner_id': 'other',
        'hypothesis_id': 'h2',
        'method': 'başka',
        'metric': 'başka',
        'unit': 'başka',
        'direction': 'lower_is_better',
        'success_value': 4.0,
        'stop_value': 0.0,
        'deadline': day0 + 8 * dayMs,
        'created_at': ms0 - 1,
      };
      for (final MapEntry(:key, :value) in locked.entries) {
        test('kilitli $key değişmez (sonuçla birlikte de)', () async {
          await rejects(() => setResult({key: value}), 'written once');
          await rejects(
            () => setResult({...validResult(), key: value}),
            'written once',
          );
        });
      }

      test('DELETE reddedilir', () async {
        await rejects(
          () => db.customStatement('DELETE FROM experiments'),
          'immutable',
        );
        await setResult(validResult());
        await rejects(
          () => db.customStatement('DELETE FROM experiments'),
          'immutable',
        );
      });

      test('aynı kimlikle INSERT ve INSERT OR REPLACE reddedilir', () async {
        await rejects(() => insertExp({'success_value': 9.0}), 'immutable');
        await rejects(
          () => insertExp({'success_value': 9.0}, 'INSERT OR REPLACE'),
          'immutable',
        );
        await setResult(validResult());
        await rejects(
          () => insertExp({'success_value': 9.0}, 'INSERT OR REPLACE'),
          'immutable',
        );
        final row = await db.select(db.experiments).getSingle();
        expect((row.successValue, row.resultValue), (3.0, 2.0));
      });

      // R1: rowid yolu.
      test(
        'yeni kimlik ve var olan rowid ile INSERT OR REPLACE reddedilir',
        () async {
          await rejects(
            () => insertExp({'id': 'x9', 'rowid': 1}, 'INSERT OR REPLACE'),
          );
          await setResult(validResult());
          await rejects(
            () => insertExp({'id': 'x9', 'rowid': 1}, 'INSERT OR REPLACE'),
          );
          final row = await db.select(db.experiments).getSingle();
          expect((row.id, row.successValue, row.resultValue), ('x1', 3.0, 2.0));
        },
      );

      test("UPDATE OR REPLACE ile öteki deneyin rowid'si alınamaz", () async {
        await insertExp({'id': 'x2'});
        await rejects(
          () => db.customStatement(
            'UPDATE OR REPLACE experiments SET rowid = 1, result_value = ?, '
            'result_source = ?, result_ref = ?, result_recorded_at = ? '
            'WHERE id = ?',
            [...validResult().values, 'x2'],
          ),
        );
        final rows = await db.select(db.experiments).get();
        expect(rows.map((r) => (r.id, r.resultRecordedAt)), [
          ('x1', null),
          ('x2', null),
        ]);
      });

      test("meşru yol: boş INSERT ve tek sonuç UPDATE'i geçer", () async {
        await insertExp({'id': 'x2'});
        await setResult(validResult(), id: 'x2');
        final rows = await db.select(db.experiments).get();
        expect(rows.map((r) => (r.id, r.resultValue)), [
          ('x1', null),
          ('x2', 2.0),
        ]);
      });
    });
  });
}
