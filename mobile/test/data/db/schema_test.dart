import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../../support/decision_cases.dart';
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

  group('deney kararı (BETA-B2)', () {
    const dayMs = 24 * 60 * 60 * 1000;
    final ms0 = goT0.millisecondsSinceEpoch;
    final day0 = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
    const local = AppDatabase.localUserId;
    final resultMs = ms0 + dayMs;
    final decideMs = ms0 + 2 * dayMs;

    Future<void> raw(String sql, [List<Object?> args = const []]) =>
        db.customStatement(sql, args);

    Future<void> insertGoIdea(String id, String owner) => raw(
      'INSERT INTO ideas (id, owner_id, title, importance, status, '
      'created_at, pooled_at, research_started_at, decided_at) '
      "VALUES (?, ?, 'Fikir', 2, 'go', ?, ?, ?, ?)",
      [id, owner, ms0, ms0, ms0, ms0],
    );

    Future<void> insertHyp(String id, String owner, String ideaId) => raw(
      'INSERT INTO hypotheses (id, owner_id, idea_id, kind, statement, '
      "created_at) VALUES (?, ?, ?, 'problem', 'Kurucular öder', ?)",
      [id, owner, ideaId, ms0],
    );

    Future<void> insertExp(
      String id, {
      String owner = local,
      String hypothesisId = 'h1',
      String direction = 'higher_is_better',
    }) => raw(
      'INSERT INTO experiments (id, owner_id, hypothesis_id, method, metric, '
      'unit, direction, success_value, stop_value, deadline, created_at) '
      "VALUES (?, ?, ?, 'Beş görüşme', 'ödeme isteyen', 'kişi', ?, 3.0, ?, "
      '?, ?)',
      [
        id,
        owner,
        hypothesisId,
        direction,
        direction == 'higher_is_better' ? 1.0 : 5.0,
        day0 + 7 * dayMs,
        ms0,
      ],
    );

    Future<void> setResult(
      String id, {
      double value = 3,
      String source = 'real',
      String? ref = 'görüşme notu 3',
      int? at,
    }) => raw(
      'UPDATE experiments SET result_value = ?, result_source = ?, '
      'result_ref = ?, result_recorded_at = ? WHERE id = ?',
      [value, source, ref, at ?? resultMs, id],
    );

    Future<void> insertEvidence(
      String id, {
      String owner = local,
      String ideaId = 'i1',
      String kind = 'manual',
      String polarity = 'supports',
      String strength = 'medium',
      int? observedAt,
    }) => raw(
      'INSERT INTO idea_evidence (id, owner_id, idea_id, kind, polarity, '
      'strength, claim, source_ref, observed_at, brief_suggestion_id, '
      "dedupe_key, created_at) VALUES (?, ?, ?, ?, ?, ?, 'iddia', 'kaynak', "
      '?, ?, ?, ?)',
      [
        id,
        owner,
        ideaId,
        kind,
        polarity,
        strength,
        observedAt ?? ms0,
        kind == 'brief' ? 's-$ideaId' : null,
        id,
        ms0,
      ],
    );

    Map<String, Object?> decRow([Map<String, Object?> over = const {}]) => {
      'id': 'd1',
      'owner_id': local,
      'experiment_id': 'x1',
      'decision': 'stop',
      'rationale': 'Eşik tutmadı',
      'evidence_id': null,
      'pivot_hypothesis_id': null,
      'decided_at': decideMs,
      ...over,
    };

    Future<void> insertDec([
      Map<String, Object?> over = const {},
      String verb = 'INSERT',
    ]) {
      final row = decRow(over);
      return raw(
        '$verb INTO experiment_decisions (${row.keys.join(', ')}) '
        'VALUES (${List.filled(row.length, '?').join(', ')})',
        row.values.toList(),
      );
    }

    Map<String, Object?> goRow([Map<String, Object?> over = const {}]) => {
      'decision': 'go',
      'evidence_id': 'ev',
      ...over,
    };

    Future<Map<String, List<Map<String, Object?>>>> snapshot() async => {
      for (final (t, order) in [
        ('ideas', 'rowid'),
        ('hypotheses', 'id'),
        ('experiments', 'id'),
        ('idea_evidence', 'rowid'),
        ('experiment_decisions', 'id'),
        ('events', 'rowid'),
      ])
        t: [
          for (final r
              in await db
                  .customSelect('SELECT * FROM $t ORDER BY $order')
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

    Future<List<Map<String, Object?>>> decisions() async => [
      for (final r
          in await db
              .customSelect('SELECT * FROM experiment_decisions ORDER BY id')
              .get())
        r.data,
    ];

    setUp(() async {
      await raw('INSERT INTO users (id, name, created_at) VALUES (?, ?, ?)', [
        'other',
        '',
        ms0,
      ]);
      await insertGoIdea('i1', local);
      await insertGoIdea('i2', 'other');
      await insertGoIdea('i3', local);
      for (final idea in ['i1', 'i2', 'i3']) {
        await raw(
          'INSERT INTO suggestions (id, owner_id, idea_id, kind, payload, '
          'status, source, created_at, resolved_at) VALUES (?, ?, ?, '
          "'research_brief', '{}', 'accepted', 'agent:test', ?, ?)",
          ['s-$idea', idea == 'i2' ? 'other' : local, idea, ms0, ms0],
        );
      }
      await insertHyp('h1', local, 'i1');
      await insertHyp('h2', 'other', 'i2');
      await insertHyp('h3', local, 'i1');
      await insertHyp('h4', local, 'i3');
      await insertExp('x1');
      await insertExp('x2', owner: 'other', hypothesisId: 'h2');
      await raw(
        'INSERT INTO events (owner_id, actor, type, created_at) '
        "VALUES (?, 'user', 'experiment.added', ?)",
        [local, ms0],
      );
    });

    test('indeks var', () async {
      final rows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' AND name = "
            "'experiment_decisions_owner_experiment_idx'",
          )
          .get();
      expect(rows, hasLength(1));
    });

    group('ortak GO vakaları (alanla aynı girdi)', () {
      for (final c in goCases) {
        test('${c.name} → go ${c.go ? 'geçer' : 'reddedilir'}', () async {
          await insertExp('xg', direction: c.direction.json);
          final value = c.value;
          if (value != null) {
            await setResult(
              'xg',
              value: value,
              source: c.source.json,
              ref: c.ref,
              at: c.resultAt.millisecondsSinceEpoch,
            );
          }
          if (c.ideaStatus != IdeaStatus.go) {
            await raw(
              'UPDATE ideas SET status = ?, decided_at = ? WHERE id = ?',
              [
                c.ideaStatus.dbValue,
                c.ideaStatus == IdeaStatus.pool ? null : ms0,
                'i1',
              ],
            );
          }
          await insertEvidence(
            'ev',
            owner: c.evidenceIdea == EvidenceIdea.otherOwner ? 'other' : local,
            ideaId: switch (c.evidenceIdea) {
              EvidenceIdea.same => 'i1',
              EvidenceIdea.otherIdea => 'i3',
              EvidenceIdea.otherOwner => 'i2',
            },
            kind: c.kind.json,
            polarity: c.polarity.json,
            strength: c.strength.json,
            observedAt: c.observedAt.millisecondsSinceEpoch,
          );
          Future<void> run() => insertDec(
            goRow({
              'experiment_id': 'xg',
              'decided_at': c.decidedAt.millisecondsSinceEpoch,
            }),
          );
          if (c.go) {
            await run();
            expect((await decisions()).single['decision'], 'go');
          } else {
            await rejects(run);
          }
        });
      }
    });

    group('CHECK, FK ve sahiplik', () {
      setUp(() async {
        await setResult('x1');
        await insertEvidence('ev');
      });

      final cases = <(String, Map<String, Object?>, String?)>[
        ('bilinmeyen karar', {'decision': 'GO'}, 'CHECK'),
        ('boş gerekçe', {'rationale': ''}, 'CHECK'),
        ('yalnız boşluk gerekçe', {'rationale': '   '}, 'CHECK'),
        ('kırpılmamış gerekçe', {'rationale': ' a'}, 'CHECK'),
        ('501 karakter gerekçe', {'rationale': 'a' * 501}, 'CHECK'),
        ('NUL ile başlayan gerekçe', {'rationale': '\u0000ab'}, 'CHECK'),
        ('gerekçe NULL', {'rationale': null}, 'NOT NULL'),
        ('stop ile kanıt', {'evidence_id': 'ev'}, 'CHECK'),
        (
          'risk_proceed ile kanıt',
          {'decision': 'risk_proceed', 'evidence_id': 'ev'},
          'CHECK',
        ),
        ('go kanıtsız', {'decision': 'go'}, null),
        ('pivot hipotezsiz', {'decision': 'pivot'}, null),
        ('stop ile pivot hipotezi', {'pivot_hypothesis_id': 'h3'}, 'CHECK'),
        ('go ile pivot hipotezi', goRow({'pivot_hypothesis_id': 'h3'}), null),
        ('karar anı ondalık', {'decided_at': decideMs + 0.5}, 'CHECK'),
        ('karar anı metin', {'decided_at': 'dün'}, 'CHECK'),
        ('karar anı NULL', {'decided_at': null}, 'NOT NULL'),
        ('sahip NULL', {'owner_id': null}, 'owner chain'),
        ('bilinmeyen sahip (FK)', {'owner_id': 'yok'}, 'owner chain'),
        ('başka sahibin deneyi', {'experiment_id': 'x2'}, 'owner chain'),
        ('başka sahip adına', {'owner_id': 'other'}, 'owner chain'),
        ('olmayan deney (FK)', {'experiment_id': 'yok'}, 'owner chain'),
        ('olmayan kanıt (FK)', goRow({'evidence_id': 'yok'}), 'go gate'),
        (
          'olmayan pivot hipotezi (FK)',
          {'decision': 'pivot', 'pivot_hypothesis_id': 'yok'},
          'pivot chain',
        ),
      ];
      for (final (name, over, part) in cases) {
        test('reddeder: $name', () async {
          await rejects(() => insertDec(over), part);
        });
      }

      test('500 karakter gerekçe geçer', () async {
        await insertDec({'rationale': 'ğ' * 500});
        expect((await decisions()).single['rationale'], 'ğ' * 500);
      });
    });

    group('deney başına tek karar ve değişmezlik', () {
      setUp(() async {
        await setResult('x1');
        await insertDec();
      });

      for (final verb in ['INSERT', 'INSERT OR REPLACE', 'INSERT OR IGNORE']) {
        test('farklı kimlikle ikinci karar: $verb reddedilir', () async {
          await rejects(
            () => insertDec({
              'id': 'd2',
              'decision': 'risk_proceed',
              'rationale': 'başka',
            }, verb),
            'one decision per experiment',
          );
          expect((await decisions()).single['id'], 'd1');
        });

        test('aynı kimlik, başka deney: $verb reddedilir', () async {
          await insertExp('x3');
          await rejects(
            () => insertDec({
              'experiment_id': 'x3',
              'decision': 'risk_proceed',
            }, verb),
            'immutable',
          );
          expect((await decisions()).single['experiment_id'], 'x1');
        });

        test('aynı kimlik, aynı deney: $verb reddedilir', () async {
          // İki tetikleyici de reddeder; hangisinin önce koştuğu sabit değil.
          await rejects(() => insertDec({'decision': 'risk_proceed'}, verb));
          expect((await decisions()).single['decision'], 'stop');
        });
      }

      test('UPDATE ve DELETE reddedilir', () async {
        for (final sql in [
          "UPDATE experiment_decisions SET decision = 'risk_proceed'",
          "UPDATE experiment_decisions SET rationale = 'yeni'",
          "UPDATE experiment_decisions SET id = 'd9'",
          "UPDATE experiment_decisions SET experiment_id = 'x2'",
          'UPDATE OR REPLACE experiment_decisions SET decided_at = 1',
          'DELETE FROM experiment_decisions',
        ]) {
          await rejects(() => raw(sql), 'immutable');
        }
      });
    });

    group('zaman sırası ve sonuç', () {
      test('stop: deneyden eski karar reddedilir, aynı an geçer', () async {
        await rejects(() => insertDec({'decided_at': ms0 - 1}), 'time order');
        await insertDec({'decided_at': ms0});
        expect(await decisions(), hasLength(1));
      });

      test('risk_proceed: deneyden eski karar reddedilir', () async {
        await rejects(
          () => insertDec({'decision': 'risk_proceed', 'decided_at': ms0 - 1}),
          'time order',
        );
      });

      test('go ve pivot: sonuç kaydından eski karar reddedilir', () async {
        await setResult('x1');
        await insertEvidence('ev');
        await rejects(
          () => insertDec(goRow({'decided_at': resultMs - 1})),
          'time order',
        );
        await rejects(
          () => insertDec({
            'decision': 'pivot',
            'pivot_hypothesis_id': 'h3',
            'decided_at': resultMs - 1,
          }),
          'time order',
        );
      });

      test('stop: sonuçtan eski ama deneyden yeni karar geçer', () async {
        await setResult('x1');
        await insertDec({'decided_at': resultMs - 1});
        expect(await decisions(), hasLength(1));
      });

      test('pivot sonuçsuz reddedilir', () async {
        await rejects(
          () => insertDec({'decision': 'pivot', 'pivot_hypothesis_id': 'h3'}),
          'needs result',
        );
      });

      test('go sonuçsuz reddedilir', () async {
        await insertEvidence('ev');
        await rejects(() => insertDec(goRow()));
      });

      test('stop ve risk_proceed sonuçsuz geçer', () async {
        await insertDec();
        await insertExp('x3');
        await insertDec({
          'id': 'd2',
          'experiment_id': 'x3',
          'decision': 'risk_proceed',
        });
        expect((await decisions()).map((d) => d['decision']), [
          'stop',
          'risk_proceed',
        ]);
      });
    });

    group('pivot zinciri', () {
      setUp(() => setResult('x1'));

      for (final (name, h) in [
        ('deneyin kendi hipotezi', 'h1'),
        ('başka fikrin hipotezi', 'h4'),
        ('başka sahibin hipotezi', 'h2'),
      ]) {
        test('reddeder: $name', () async {
          await rejects(
            () => insertDec({'decision': 'pivot', 'pivot_hypothesis_id': h}),
            'pivot chain',
          );
        });
      }

      test('meşru pivot geçer', () async {
        await insertDec({'decision': 'pivot', 'pivot_hypothesis_id': 'h3'});
        expect((await decisions()).single['pivot_hypothesis_id'], 'h3');
      });
    });

    test('meşru go, pivot, stop ve risk_proceed geçer', () async {
      for (final x in ['xa', 'xb', 'xc', 'xd']) {
        await insertExp(x);
      }
      await setResult('xa');
      await setResult('xb', value: 2, source: 'synthetic', ref: null);
      await insertEvidence('ev');
      await insertDec(goRow({'id': 'da', 'experiment_id': 'xa'}));
      await insertDec({
        'id': 'db',
        'experiment_id': 'xb',
        'decision': 'pivot',
        'pivot_hypothesis_id': 'h3',
      });
      await insertDec({'id': 'dc', 'experiment_id': 'xc'});
      await insertDec({
        'id': 'dd',
        'experiment_id': 'xd',
        'decision': 'risk_proceed',
      });
      expect((await decisions()).map((d) => (d['id'], d['decision'])), [
        ('da', 'go'),
        ('db', 'pivot'),
        ('dc', 'stop'),
        ('dd', 'risk_proceed'),
      ]);
    });
  });
}
