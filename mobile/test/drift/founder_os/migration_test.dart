// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixed_clock.dart';
import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

final t0 = DateTime.utc(2026, 12, 1, 12);
final ms0 = t0.millisecondsSinceEpoch;
const day = 24 * 60 * 60 * 1000;

AppDatabase openApp(QueryExecutor e) => AppDatabase(e, clock: FixedClock(t0));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = openApp(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test('migration from v1 to v2 does not corrupt data', () async {
    final oldUsersData = <v1.UsersData>[
      v1.UsersData(id: AppDatabase.localUserId, name: '', createdAt: ms0),
    ];
    final expectedNewUsersData = <v2.UsersData>[
      v2.UsersData(id: AppDatabase.localUserId, name: '', createdAt: ms0),
    ];

    final oldIdeasData = <v1.IdeasData>[
      v1.IdeasData(
        id: 'i1',
        ownerId: AppDatabase.localUserId,
        title: 'Park edilen',
        pitch: 'kısa',
        importance: 3,
        status: 'parked',
        revisitAt: ms0 + 30 * day,
        createdAt: ms0,
        pooledAt: ms0,
        researchStartedAt: ms0 + day,
        decidedAt: ms0 + 2 * day,
      ),
    ];
    final expectedNewIdeasData = <v2.IdeasData>[
      v2.IdeasData(
        id: 'i1',
        ownerId: AppDatabase.localUserId,
        title: 'Park edilen',
        pitch: 'kısa',
        importance: 3,
        status: 'parked',
        revisitAt: ms0 + 30 * day,
        createdAt: ms0,
        pooledAt: ms0,
        researchStartedAt: ms0 + day,
        decidedAt: ms0 + 2 * day,
      ),
    ];

    final oldDecisionsData = <v1.DecisionsData>[
      v1.DecisionsData(
        id: 'd1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        category: 'idea',
        question: 'q',
        choice: 'parked',
        rationale: 'r',
        alternatives: '[]',
        status: 'accepted',
        decidedAt: ms0 + 2 * day,
      ),
    ];
    final expectedNewDecisionsData = <v2.DecisionsData>[
      v2.DecisionsData(
        id: 'd1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        category: 'idea',
        question: 'q',
        choice: 'parked',
        rationale: 'r',
        alternatives: '[]',
        status: 'accepted',
        decidedAt: ms0 + 2 * day,
      ),
    ];

    final oldEventsData = <v1.EventsData>[
      v1.EventsData(
        id: 1,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'idea.captured',
        payload: '{}',
        createdAt: ms0,
      ),
    ];
    final expectedNewEventsData = <v2.EventsData>[
      v2.EventsData(
        id: 1,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'idea.captured',
        payload: '{}',
        createdAt: ms0,
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: openApp,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.users, oldUsersData);
        batch.insertAll(oldDb.ideas, oldIdeasData);
        batch.insertAll(oldDb.decisions, oldDecisionsData);
        batch.insertAll(oldDb.events, oldEventsData);
      },
      validateItems: (newDb) async {
        expect(expectedNewUsersData, await newDb.select(newDb.users).get());
        expect(expectedNewIdeasData, await newDb.select(newDb.ideas).get());
        expect(
          expectedNewDecisionsData,
          await newDb.select(newDb.decisions).get(),
        );
        expect(expectedNewEventsData, await newDb.select(newDb.events).get());
        expect(await newDb.select(newDb.suggestions).get(), isEmpty);
      },
    );
  });

  group('dosya üzerinde v1 → v2', () {
    late File file;

    setUp(() {
      final dir = Directory.systemTemp.createTempSync('fos-mig-');
      addTearDown(() => dir.deleteSync(recursive: true));
      file = File('${dir.path}/founder_os.sqlite');
    });

    /// Üretilen v1 yardımcısıyla telefondakine benzer bir v1 dosyası yazar.
    Future<void> writeV1File() async {
      final old = v1.DatabaseAtV1(NativeDatabase(file));
      await old.batch((b) {
        b.insert(
          old.users,
          v1.UsersData(id: AppDatabase.localUserId, name: '', createdAt: ms0),
        );
        b.insert(
          old.ideas,
          v1.IdeasData(
            id: 'i1',
            ownerId: AppDatabase.localUserId,
            title: 'Park edilen fikir',
            pitch: 'neden',
            importance: 2,
            status: 'parked',
            revisitAt: ms0 + 30 * day,
            createdAt: ms0,
            pooledAt: ms0,
            researchStartedAt: ms0 + day,
            decidedAt: ms0 + 2 * day,
          ),
        );
        b.insert(
          old.decisions,
          v1.DecisionsData(
            id: 'd1',
            ownerId: AppDatabase.localUserId,
            ideaId: 'i1',
            category: 'idea',
            question: 'Bu fikirle ne yapıyoruz?',
            choice: 'parked',
            rationale: 'Şimdi değil',
            alternatives: '["go"]',
            status: 'accepted',
            decidedAt: ms0 + 2 * day,
          ),
        );
        b.insert(
          old.events,
          v1.EventsCompanion.insert(
            ownerId: AppDatabase.localUserId,
            ideaId: const Value('i1'),
            actor: 'user',
            type: 'idea.captured',
            payload: const Value('{"title":"Park edilen fikir"}'),
            createdAt: ms0,
          ),
        );
        b.insert(
          old.events,
          v1.EventsCompanion.insert(
            ownerId: AppDatabase.localUserId,
            ideaId: const Value('i1'),
            actor: 'user',
            type: 'idea.decided',
            payload: const Value('{"decision":"parked"}'),
            createdAt: ms0 + 2 * day,
          ),
        );
      });
      final version = await old.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 1);
      await old.close();
    }

    Future<Map<String, List<Map<String, Object?>>>> rawRows(
      DatabaseConnectionUser db,
    ) async => {
      for (final table in ['users', 'ideas', 'decisions', 'events'])
        table: [
          for (final row
              in await db
                  .customSelect('SELECT * FROM $table ORDER BY rowid')
                  .get())
            row.data,
        ],
    };

    Future<int> userVersion(DatabaseConnectionUser db) async =>
        (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
          'user_version',
        );

    test('v1 → v2: fikir, karar ve olaylar korunur', () async {
      await writeV1File();
      final before = v1.DatabaseAtV1(NativeDatabase(file));
      final rawBefore = await rawRows(before);
      await before.close();

      final db = openApp(NativeDatabase(file));
      addTearDown(db.close);
      expect(db.schemaVersion, 5);
      expect(await userVersion(db), 5);
      expect(await rawRows(db), rawBefore);

      final idea = await db.select(db.ideas).getSingle();
      expect(idea.status, 'parked');
      expect(idea.decidedAt, t0.add(const Duration(days: 2)));
      expect(idea.researchStartedAt, t0.add(const Duration(days: 1)));
      final decision = await db.select(db.decisions).getSingle();
      expect(
        (decision.ideaId, decision.choice, decision.rationale),
        ('i1', 'parked', 'Şimdi değil'),
      );
      final events = await db.select(db.events).get();
      expect(events.map((e) => (e.id, e.type)), [
        (1, 'idea.captured'),
        (2, 'idea.decided'),
      ]);
      // Olay kaydı geçişten sonra da yalnız eklenir.
      await expectLater(
        db.customStatement("UPDATE events SET type = 'x'"),
        throwsA(predicate<Object>((e) => '$e'.contains('append-only'))),
      );

      expect(await db.select(db.suggestions).get(), isEmpty);
      await db
          .into(db.suggestions)
          .insert(
            SuggestionsCompanion.insert(
              id: 's1',
              ownerId: AppDatabase.localUserId,
              ideaId: const Value('i1'),
              kind: 'research_brief',
              payload: '{}',
              source: 'agent:test',
              createdAt: t0,
            ),
          );
      expect((await db.select(db.suggestions).getSingle()).status, 'pending');
    });

    test(
      'yarıda kalmış geçiş: tablo ve indeks var, sürüm 1 iken açılır',
      () async {
        await writeV1File();
        // from1To2 DDL'i yazıldı ama user_version yazılmadan süreç öldü.
        final half = v1.DatabaseAtV1(NativeDatabase(file));
        await half.createMigrator().createTable(v2.Suggestions(half));
        await half.customStatement(
          'CREATE INDEX suggestions_owner_idea_status_idx '
          'ON suggestions (owner_id, idea_id, status)',
        );
        expect(await userVersion(half), 1);
        final rawBefore = await rawRows(half);
        await half.close();

        final db = openApp(NativeDatabase(file));
        addTearDown(db.close);
        expect(await userVersion(db), 5);
        expect(await rawRows(db), rawBefore);
        expect(await db.select(db.suggestions).get(), isEmpty);
      },
    );

    test('v2 açılışı ikinci kez geçiş çalıştırmaz', () async {
      await writeV1File();
      final first = openApp(NativeDatabase(file));
      await first
          .into(first.suggestions)
          .insert(
            SuggestionsCompanion.insert(
              id: 's1',
              ownerId: AppDatabase.localUserId,
              ideaId: const Value('i1'),
              kind: 'research_brief',
              payload: '{}',
              source: 'agent:test',
              createdAt: t0,
            ),
          );
      final rawFirst = await rawRows(first);
      await first.close();

      // Geçiş yeniden çalışsaydı CREATE TABLE "already exists" ile düşerdi
      // ya da öneri satırı kaybolurdu.
      final second = openApp(NativeDatabase(file));
      addTearDown(second.close);
      expect(await userVersion(second), 5);
      expect(await rawRows(second), rawFirst);
      expect((await second.select(second.suggestions).get()).map((s) => s.id), [
        's1',
      ]);
    });
  });

  // --- v2 → v3 (ALPHA-A2: idea_evidence) ------------------------------------

  /// İki sahip; yerel sahipte fikir, kabul edilmiş dosya, karar ve olaylar.
  void insertV2Fixture(Batch b, v2.DatabaseAtV2 old) {
    b.insertAll(old.users, [
      v2.UsersData(id: AppDatabase.localUserId, name: '', createdAt: ms0),
      v2.UsersData(id: 'other', name: 'Öteki', createdAt: ms0),
    ]);
    b.insertAll(old.ideas, [
      v2.IdeasData(
        id: 'i1',
        ownerId: AppDatabase.localUserId,
        title: 'Araştırılan fikir',
        pitch: 'neden',
        importance: 3,
        status: 'go',
        createdAt: ms0,
        pooledAt: ms0,
        researchStartedAt: ms0 + day,
        decidedAt: ms0 + 3 * day,
      ),
      v2.IdeasData(
        id: 'i2',
        ownerId: 'other',
        title: 'Ötekinin fikri',
        pitch: '',
        importance: 1,
        status: 'pool',
        createdAt: ms0,
        pooledAt: ms0,
      ),
    ]);
    b.insert(
      old.suggestions,
      v2.SuggestionsData(
        id: 's1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        kind: 'research_brief',
        payload: '{"ideaId":"i1"}',
        status: 'accepted',
        source: 'agent:test',
        createdAt: ms0 + 2 * day,
        resolvedAt: ms0 + 2 * day,
      ),
    );
    b.insert(
      old.decisions,
      v2.DecisionsData(
        id: 'd1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        category: 'idea',
        question: 'q',
        choice: 'go',
        rationale: 'r',
        alternatives: '[]',
        status: 'accepted',
        decidedAt: ms0 + 3 * day,
      ),
    );
    b.insertAll(old.events, [
      v2.EventsData(
        id: 1,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'idea.captured',
        payload: '{}',
        createdAt: ms0,
      ),
      v2.EventsData(
        id: 2,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'brief.accepted',
        payload: '{"suggestionId":"s1"}',
        createdAt: ms0 + 2 * day,
      ),
      v2.EventsData(
        id: 3,
        ownerId: 'other',
        ideaId: 'i2',
        actor: 'user',
        type: 'idea.captured',
        payload: '{}',
        createdAt: ms0,
      ),
    ]);
  }

  const v3Tables = ['users', 'ideas', 'suggestions', 'decisions', 'events'];

  Future<Map<String, List<Map<String, Object?>>>> rawRowsV3(
    DatabaseConnectionUser db,
  ) async => {
    for (final t in v3Tables)
      t: [
        for (final r
            in await db.customSelect('SELECT * FROM $t ORDER BY rowid').get())
          r.data,
      ],
  };

  test('migration from v2 to v3 does not corrupt data', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: openApp,
      createItems: (batch, oldDb) => insertV2Fixture(batch, oldDb),
      validateItems: (newDb) async {
        final rows = await rawRowsV3(newDb);
        expect(rows['users']!.map((r) => r['id']), [
          AppDatabase.localUserId,
          'other',
        ]);
        expect(rows['ideas']!.map((r) => (r['id'], r['owner_id'])), [
          ('i1', AppDatabase.localUserId),
          ('i2', 'other'),
        ]);
        expect(rows['suggestions']!.single, containsPair('status', 'accepted'));
        expect(rows['decisions']!.single, containsPair('choice', 'go'));
        expect(rows['events']!.map((r) => (r['id'], r['owner_id'])), [
          (1, AppDatabase.localUserId),
          (2, AppDatabase.localUserId),
          (3, 'other'),
        ]);
        expect(await newDb.select(newDb.ideaEvidence).get(), isEmpty);
      },
    );
  });

  group('dosya üzerinde v2 → v3', () {
    late File file;

    setUp(() {
      final dir = Directory.systemTemp.createTempSync('fos-mig3-');
      addTearDown(() => dir.deleteSync(recursive: true));
      file = File('${dir.path}/founder_os.sqlite');
    });

    Future<int> userVersion(DatabaseConnectionUser db) async =>
        (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
          'user_version',
        );

    Future<void> writeV2File() async {
      final old = v2.DatabaseAtV2(NativeDatabase(file));
      await old.batch((b) => insertV2Fixture(b, old));
      expect(await userVersion(old), 2);
      await old.close();
    }

    IdeaEvidenceCompanion evidence(String id) => IdeaEvidenceCompanion.insert(
      id: id,
      ownerId: AppDatabase.localUserId,
      ideaId: 'i1',
      kind: 'brief',
      polarity: 'supports',
      strength: 'strong',
      claim: 'iddia',
      sourceRef: 'https://example.com/a',
      observedAt: t0,
      briefSuggestionId: const Value('s1'),
      dedupeKey: 'k',
      createdAt: t0,
    );

    test('v2 → v3: veri korunur, olaylar yalnız eklenir', () async {
      await writeV2File();
      final before = v2.DatabaseAtV2(NativeDatabase(file));
      final rawBefore = await rawRowsV3(before);
      await before.close();

      final db = openApp(NativeDatabase(file));
      addTearDown(db.close);
      expect(db.schemaVersion, 5);
      expect(await userVersion(db), 5);
      expect(await rawRowsV3(db), rawBefore);
      await expectLater(
        db.customStatement("UPDATE events SET type = 'x'"),
        throwsA(predicate<Object>((e) => '$e'.contains('append-only'))),
      );
      await expectLater(
        db.customStatement('DELETE FROM events'),
        throwsA(predicate<Object>((e) => '$e'.contains('append-only'))),
      );

      expect(await db.select(db.ideaEvidence).get(), isEmpty);
      await db.into(db.ideaEvidence).insert(evidence('e1'));
      expect((await db.select(db.ideaEvidence).getSingle()).ideaId, 'i1');
      // UNIQUE (owner_id, idea_id, dedupe_key) geçişle de kurulmuş.
      await expectLater(
        db.into(db.ideaEvidence).insert(evidence('e2')),
        throwsA(predicate<Object>((e) => '$e'.contains('UNIQUE'))),
      );
    });

    test(
      'yarıda kalmış geçiş: tablo ve indeks var, sürüm 2 iken açılır',
      () async {
        await writeV2File();
        // from2To3 DDL'i yazıldı ama user_version yazılmadan süreç öldü.
        final half = v2.DatabaseAtV2(NativeDatabase(file));
        await half.createMigrator().createTable(v3.IdeaEvidence(half));
        await half.customStatement(
          'CREATE INDEX idea_evidence_owner_idea_idx '
          'ON idea_evidence (owner_id, idea_id)',
        );
        expect(await userVersion(half), 2);
        final rawBefore = await rawRowsV3(half);
        await half.close();

        final db = openApp(NativeDatabase(file));
        addTearDown(db.close);
        expect(await userVersion(db), 5);
        expect(await rawRowsV3(db), rawBefore);
        expect(await db.select(db.ideaEvidence).get(), isEmpty);
      },
    );

    test('v3 açılışı ikinci kez geçiş çalıştırmaz', () async {
      await writeV2File();
      final first = openApp(NativeDatabase(file));
      await first.into(first.ideaEvidence).insert(evidence('e1'));
      final rawFirst = await rawRowsV3(first);
      await first.close();

      // Geçiş yeniden çalışsaydı kanıt satırı kaybolur ya da DDL düşerdi.
      final second = openApp(NativeDatabase(file));
      addTearDown(second.close);
      expect(await userVersion(second), 5);
      expect(await rawRowsV3(second), rawFirst);
      expect(
        (await second.select(second.ideaEvidence).get()).map((e) => e.id),
        ['e1'],
      );
    });
  });

  // --- v3 → v4 (BETA-B1: hypotheses, experiments) ----------------------------

  /// İki sahip; yerel sahipte go fikir, dosya, kanıt, karar ve olaylar.
  void insertV3Fixture(Batch b, v3.DatabaseAtV3 old) {
    b.insertAll(old.users, [
      v3.UsersData(id: AppDatabase.localUserId, name: '', createdAt: ms0),
      v3.UsersData(id: 'other', name: 'Öteki', createdAt: ms0),
    ]);
    b.insertAll(old.ideas, [
      v3.IdeasData(
        id: 'i1',
        ownerId: AppDatabase.localUserId,
        title: 'Doğrulama adayı',
        pitch: 'neden',
        importance: 3,
        status: 'go',
        createdAt: ms0,
        pooledAt: ms0,
        researchStartedAt: ms0 + day,
        decidedAt: ms0 + 3 * day,
      ),
      v3.IdeasData(
        id: 'i2',
        ownerId: 'other',
        title: 'Ötekinin fikri',
        pitch: '',
        importance: 1,
        status: 'go',
        createdAt: ms0,
        pooledAt: ms0,
        researchStartedAt: ms0 + day,
        decidedAt: ms0 + 3 * day,
      ),
    ]);
    b.insert(
      old.suggestions,
      v3.SuggestionsData(
        id: 's1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        kind: 'research_brief',
        payload: '{"ideaId":"i1"}',
        status: 'accepted',
        source: 'agent:test',
        createdAt: ms0 + 2 * day,
        resolvedAt: ms0 + 2 * day,
      ),
    );
    b.insert(
      old.ideaEvidence,
      v3.IdeaEvidenceData(
        id: 'e1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        kind: 'brief',
        polarity: 'supports',
        strength: 'strong',
        claim: 'iddia',
        sourceRef: 'https://example.com/a',
        observedAt: ms0,
        briefSuggestionId: 's1',
        dedupeKey: 'k',
        createdAt: ms0 + 2 * day,
      ),
    );
    b.insert(
      old.decisions,
      v3.DecisionsData(
        id: 'd1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        category: 'idea',
        question: 'q',
        choice: 'go',
        rationale: 'r',
        alternatives: '[]',
        status: 'accepted',
        decidedAt: ms0 + 3 * day,
      ),
    );
    b.insertAll(old.events, [
      v3.EventsData(
        id: 1,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'idea.captured',
        payload: '{}',
        createdAt: ms0,
      ),
      v3.EventsData(
        id: 2,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'idea_evidence.imported',
        payload: '{"suggestionId":"s1","added":1,"skipped":0}',
        createdAt: ms0 + 2 * day,
      ),
      v3.EventsData(
        id: 3,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'idea.decided',
        payload: '{"verdict":"go"}',
        createdAt: ms0 + 3 * day,
      ),
      v3.EventsData(
        id: 4,
        ownerId: 'other',
        ideaId: 'i2',
        actor: 'user',
        type: 'idea.captured',
        payload: '{}',
        createdAt: ms0,
      ),
    ]);
  }

  const v4OldTables = [
    'users',
    'ideas',
    'suggestions',
    'idea_evidence',
    'decisions',
    'events',
  ];

  Future<Map<String, List<Map<String, Object?>>>> rawRowsV4(
    DatabaseConnectionUser db,
  ) async => {
    for (final t in v4OldTables)
      t: [
        for (final r
            in await db.customSelect('SELECT * FROM $t ORDER BY rowid').get())
          r.data,
      ],
  };

  test('migration from v3 to v4 does not corrupt data', () async {
    final before = <String, List<Map<String, Object?>>>{};
    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: openApp,
      createItems: (batch, oldDb) => insertV3Fixture(batch, oldDb),
      validateItems: (newDb) async {
        final rows = await rawRowsV4(newDb);
        expect(rows['users']!.map((r) => r['id']), [
          AppDatabase.localUserId,
          'other',
        ]);
        expect(rows['ideas']!.map((r) => (r['id'], r['owner_id'])), [
          ('i1', AppDatabase.localUserId),
          ('i2', 'other'),
        ]);
        expect(rows['suggestions']!.single, containsPair('status', 'accepted'));
        expect(rows['idea_evidence']!.single, containsPair('id', 'e1'));
        expect(rows['decisions']!.single, containsPair('choice', 'go'));
        expect(rows['events']!.map((r) => (r['id'], r['type'])), [
          (1, 'idea.captured'),
          (2, 'idea_evidence.imported'),
          (3, 'idea.decided'),
          (4, 'idea.captured'),
        ]);
        expect(await newDb.select(newDb.hypotheses).get(), isEmpty);
        expect(await newDb.select(newDb.experiments).get(), isEmpty);
        before.addAll(rows);
      },
    );
    expect(before, isNotEmpty);
  });

  group('dosya üzerinde v3 → v4', () {
    late File file;

    setUp(() {
      final dir = Directory.systemTemp.createTempSync('fos-mig4-');
      addTearDown(() => dir.deleteSync(recursive: true));
      file = File('${dir.path}/founder_os.sqlite');
    });

    Future<int> userVersion(DatabaseConnectionUser db) async =>
        (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
          'user_version',
        );

    Future<void> writeV3File() async {
      final old = v3.DatabaseAtV3(NativeDatabase(file));
      await old.batch((b) => insertV3Fixture(b, old));
      expect(await userVersion(old), 3);
      await old.close();
    }

    const b1Triggers = [
      'hypotheses_no_update',
      'hypotheses_no_delete',
      'hypotheses_no_reinsert',
      'hypotheses_owner_chain',
      'experiments_no_delete',
      'experiments_no_reinsert',
      'experiments_owner_chain',
      'experiments_insert_empty',
      'experiments_result_once',
    ];

    Future<Set<String>> triggerNames(DatabaseConnectionUser db) async => {
      for (final r
          in await db
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'trigger'",
              )
              .get())
        r.read<String>('name'),
    };

    Future<void> writeHypothesisAndExperiment(AppDatabase db) async {
      await db
          .into(db.hypotheses)
          .insert(
            HypothesesCompanion.insert(
              id: 'h1',
              ownerId: AppDatabase.localUserId,
              ideaId: 'i1',
              kind: 'problem',
              statement: 'Kurucular öder',
              createdAt: t0,
            ),
          );
      await db
          .into(db.experiments)
          .insert(
            ExperimentsCompanion.insert(
              id: 'x1',
              ownerId: AppDatabase.localUserId,
              hypothesisId: 'h1',
              method: 'Beş görüşme',
              metric: 'ödeme isteyen',
              unit: 'kişi',
              direction: 'higher_is_better',
              successValue: 3,
              stopValue: 1,
              deadline: DateTime.utc(2026, 12, 8),
              createdAt: t0,
            ),
          );
    }

    test('v3 → v4: veri korunur, olaylar yalnız eklenir', () async {
      await writeV3File();
      final before = v3.DatabaseAtV3(NativeDatabase(file));
      final rawBefore = await rawRowsV4(before);
      await before.close();

      final db = openApp(NativeDatabase(file));
      addTearDown(db.close);
      expect(db.schemaVersion, 5);
      expect(await userVersion(db), 5);
      expect(await rawRowsV4(db), rawBefore);
      expect(await triggerNames(db), containsAll(b1Triggers));
      await expectLater(
        db.customStatement("UPDATE events SET type = 'x'"),
        throwsA(predicate<Object>((e) => '$e'.contains('append-only'))),
      );
      await expectLater(
        db.customStatement('DELETE FROM events'),
        throwsA(predicate<Object>((e) => '$e'.contains('append-only'))),
      );
      expect(await db.select(db.hypotheses).get(), isEmpty);
      // Sahiplik zinciri geçişle de kurulmuş.
      await expectLater(
        db
            .into(db.hypotheses)
            .insert(
              HypothesesCompanion.insert(
                id: 'h9',
                ownerId: AppDatabase.localUserId,
                ideaId: 'i2',
                kind: 'problem',
                statement: 's',
                createdAt: t0,
              ),
            ),
        throwsA(predicate<Object>((e) => '$e'.contains('owner chain'))),
      );
    });

    test(
      'yarıda kalmış geçiş: tablolar, indeksler ve bir kısım tetikleyici var, '
      'sürüm 3 iken açılır',
      () async {
        await writeV3File();
        // from3To4 DDL'inin bir kısmı yazıldı ama user_version yazılmadan
        // süreç öldü.
        final half = v3.DatabaseAtV3(NativeDatabase(file));
        final s4 = v4.DatabaseAtV4(half.executor);
        await half.createMigrator().createTable(v4.Hypotheses(half));
        await half.createMigrator().createTable(v4.Experiments(half));
        await half.customStatement(
          s4.hypothesesOwnerIdeaIdx.createStatementsByDialect[SqlDialect
              .sqlite]!,
        );
        await half.customStatement(
          s4.hypothesesNoUpdate.createStatementsByDialect[SqlDialect.sqlite]!,
        );
        await half.customStatement(
          s4.experimentsResultOnce.createStatementsByDialect[SqlDialect
              .sqlite]!,
        );
        expect(await userVersion(half), 3);
        final rawBefore = await rawRowsV4(half);
        await half.close();

        final db = openApp(NativeDatabase(file));
        addTearDown(db.close);
        expect(await userVersion(db), 5);
        expect(await rawRowsV4(db), rawBefore);
        expect(await triggerNames(db), containsAll(b1Triggers));
        expect(await db.select(db.experiments).get(), isEmpty);
        await db.close();
        // Şema, sıfırdan kurulan güncel sürümle aynı.
        final check = openApp(NativeDatabase(file));
        addTearDown(check.close);
        await verifier.migrateAndValidate(check, 5);
      },
    );

    test(
      'deney yazılmış dosya kapatılıp açılınca aynı satırı ve tetikleyicileri '
      'taşır; geçiş ikinci kez çalışmaz',
      () async {
        await writeV3File();
        final first = openApp(NativeDatabase(file));
        await writeHypothesisAndExperiment(first);
        final rawFirst = await rawRowsV4(first);
        final expFirst = await first
            .customSelect('SELECT * FROM experiments')
            .get();
        await first.close();

        final second = openApp(NativeDatabase(file));
        addTearDown(second.close);
        expect(await userVersion(second), 5);
        expect(await rawRowsV4(second), rawFirst);
        expect(
          (await second.customSelect('SELECT * FROM experiments').get()).map(
            (r) => r.data,
          ),
          expFirst.map((r) => r.data),
        );
        expect(await triggerNames(second), containsAll(b1Triggers));
        // Tetikleyiciler yeniden açılışta da çalışır.
        await expectLater(
          second.customStatement(
            "UPDATE experiments SET success_value = 9 WHERE id = 'x1'",
          ),
          throwsA(predicate<Object>((e) => '$e'.contains('written once'))),
        );
        await expectLater(
          second.customStatement('DELETE FROM hypotheses'),
          throwsA(predicate<Object>((e) => '$e'.contains('immutable'))),
        );
        final row = await second.select(second.experiments).getSingle();
        expect((row.successValue, row.resultRecordedAt), (3.0, null));
      },
    );
  });

  // --- v4 → v5 (BETA-B2: experiment_decisions) -------------------------------

  /// v3 fikstürü ve B1 verisi: hipotez, sonucu yazılmış ve sonuçsuz deney,
  /// elle girilmiş kanıt, B1 olayları.
  void insertV4Fixture(Batch b, v4.DatabaseAtV4 old) {
    b.insertAll(old.users, [
      v4.UsersData(id: AppDatabase.localUserId, name: '', createdAt: ms0),
      v4.UsersData(id: 'other', name: 'Öteki', createdAt: ms0),
    ]);
    b.insert(
      old.ideas,
      v4.IdeasData(
        id: 'i1',
        ownerId: AppDatabase.localUserId,
        title: 'Doğrulama adayı',
        pitch: 'neden',
        importance: 3,
        status: 'go',
        createdAt: ms0,
        pooledAt: ms0,
        researchStartedAt: ms0 + day,
        decidedAt: ms0 + 3 * day,
      ),
    );
    b.insert(
      old.ideaEvidence,
      v4.IdeaEvidenceData(
        id: 'e1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        kind: 'manual',
        polarity: 'supports',
        strength: 'strong',
        claim: 'iddia',
        sourceRef: 'görüşme 1',
        observedAt: ms0,
        dedupeKey: 'k',
        createdAt: ms0,
      ),
    );
    b.insertAll(old.hypotheses, [
      v4.HypothesesData(
        id: 'h1',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        kind: 'willingness_to_pay',
        statement: 'Kurucular öder',
        createdAt: ms0 + 3 * day,
      ),
      v4.HypothesesData(
        id: 'h2',
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        kind: 'price',
        statement: 'Aylık 20 dolar',
        createdAt: ms0 + 3 * day,
      ),
    ]);
    b.insertAll(old.experiments, [
      for (final id in ['x1', 'x2'])
        v4.ExperimentsData(
          id: id,
          ownerId: AppDatabase.localUserId,
          hypothesisId: 'h1',
          method: 'Beş görüşme',
          metric: 'ödeme isteyen',
          unit: 'kişi',
          direction: 'higher_is_better',
          successValue: 3,
          stopValue: 1,
          deadline: DateTime.utc(2026, 12, 11).millisecondsSinceEpoch,
          createdAt: ms0 + 3 * day,
        ),
    ]);
    b.customStatement(
      'UPDATE experiments SET result_value = 4.0, result_source = ?, '
      "result_ref = 'görüşme notları', result_recorded_at = ? WHERE id = 'x1'",
      ['real', ms0 + 4 * day],
    );
    b.insertAll(old.events, [
      v4.EventsData(
        id: 1,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'hypothesis.added',
        payload: '{"hypothesisId":"h1","kind":"willingness_to_pay"}',
        createdAt: ms0 + 3 * day,
      ),
      v4.EventsData(
        id: 2,
        ownerId: AppDatabase.localUserId,
        ideaId: 'i1',
        actor: 'user',
        type: 'experiment.result_recorded',
        payload: '{"experimentId":"x1","source":"real"}',
        createdAt: ms0 + 4 * day,
      ),
    ]);
  }

  const v5OldTables = {
    'users': 'rowid',
    'ideas': 'rowid',
    'suggestions': 'rowid',
    'idea_evidence': 'rowid',
    'decisions': 'rowid',
    'events': 'rowid',
    // B1 tabloları WITHOUT ROWID.
    'hypotheses': 'id',
    'experiments': 'id',
  };

  Future<Map<String, List<Map<String, Object?>>>> rawRowsV5(
    DatabaseConnectionUser db,
  ) async => {
    for (final MapEntry(key: t, value: order) in v5OldTables.entries)
      t: [
        for (final r
            in await db.customSelect('SELECT * FROM $t ORDER BY $order').get())
          r.data,
      ],
  };

  test('migration from v4 to v5 does not corrupt data', () async {
    final seen = <String, List<Map<String, Object?>>>{};
    await verifier.testWithDataIntegrity(
      oldVersion: 4,
      newVersion: 5,
      createOld: v4.DatabaseAtV4.new,
      createNew: v5.DatabaseAtV5.new,
      openTestedDatabase: openApp,
      createItems: (batch, oldDb) => insertV4Fixture(batch, oldDb),
      validateItems: (newDb) async {
        final rows = await rawRowsV5(newDb);
        expect(rows['hypotheses']!.map((r) => r['id']), ['h1', 'h2']);
        expect(rows['experiments']!.map((r) => (r['id'], r['result_value'])), [
          ('x1', 4.0),
          ('x2', null),
        ]);
        expect(rows['idea_evidence']!.single, containsPair('id', 'e1'));
        expect(rows['events']!.map((r) => r['type']), [
          'hypothesis.added',
          'experiment.result_recorded',
        ]);
        expect(await newDb.select(newDb.experimentDecisions).get(), isEmpty);
        seen.addAll(rows);
      },
    );
    expect(seen, isNotEmpty);
  });

  group('dosya üzerinde v4 → v5', () {
    late File file;

    setUp(() {
      final dir = Directory.systemTemp.createTempSync('fos-mig5-');
      addTearDown(() => dir.deleteSync(recursive: true));
      file = File('${dir.path}/founder_os.sqlite');
    });

    Future<int> userVersion(DatabaseConnectionUser db) async =>
        (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
          'user_version',
        );

    Future<void> writeV4File() async {
      final old = v4.DatabaseAtV4(NativeDatabase(file));
      await old.batch((b) => insertV4Fixture(b, old));
      expect(await userVersion(old), 4);
      await old.close();
    }

    const b2Triggers = [
      'experiment_decisions_no_update',
      'experiment_decisions_no_delete',
      'experiment_decisions_no_reinsert',
      'experiment_decisions_one_per_experiment',
      'experiment_decisions_owner_chain',
      'experiment_decisions_time_order',
      'experiment_decisions_needs_result',
      'experiment_decisions_go_gate',
      'experiment_decisions_pivot_chain',
    ];

    Future<Set<String>> triggerNames(DatabaseConnectionUser db) async => {
      for (final r
          in await db
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'trigger'",
              )
              .get())
        r.read<String>('name'),
    };

    Future<void> insertDecision(
      AppDatabase db, {
      String id = 'd1',
      String experimentId = 'x1',
      String decision = 'go',
      String? evidenceId = 'e1',
    }) => db.customStatement(
      'INSERT INTO experiment_decisions (id, owner_id, experiment_id, '
      'decision, rationale, evidence_id, decided_at) '
      "VALUES (?, ?, ?, ?, 'Eşik tuttu', ?, ?)",
      [
        id,
        AppDatabase.localUserId,
        experimentId,
        decision,
        evidenceId,
        ms0 + 5 * day,
      ],
    );

    test('v4 → v5: B1 verisi korunur; kapı geçişle kurulur', () async {
      await writeV4File();
      final before = v4.DatabaseAtV4(NativeDatabase(file));
      final rawBefore = await rawRowsV5(before);
      final triggersBefore = await triggerNames(before);
      await before.close();

      final db = openApp(NativeDatabase(file));
      addTearDown(db.close);
      expect(db.schemaVersion, 5);
      expect(await userVersion(db), 5);
      expect(await rawRowsV5(db), rawBefore);
      expect(await triggerNames(db), {...triggersBefore, ...b2Triggers});
      // GO kapısı geçişle de kurulmuş: sonuçsuz deneyde go reddedilir.
      await expectLater(
        insertDecision(db, experimentId: 'x2'),
        throwsA(anything),
      );
      expect(await db.select(db.experimentDecisions).get(), isEmpty);
      // Meşru go geçer; ikinci karar reddedilir.
      await insertDecision(db);
      await expectLater(
        insertDecision(db, id: 'd2', decision: 'stop', evidenceId: null),
        throwsA(
          predicate<Object>(
            (e) => '$e'.contains('one decision per experiment'),
          ),
        ),
      );
      expect(
        (await db.select(db.experimentDecisions).getSingle()).decision,
        'go',
      );
    });

    test('yarıda kalmış geçiş: tablo, indeks ve bir kısım tetikleyici var, '
        'sürüm 4 iken açılır', () async {
      await writeV4File();
      final half = v4.DatabaseAtV4(NativeDatabase(file));
      final s5 = v5.DatabaseAtV5(half.executor);
      await half.createMigrator().createTable(v5.ExperimentDecisions(half));
      await half.customStatement(
        s5
            .experimentDecisionsOwnerExperimentIdx
            .createStatementsByDialect[SqlDialect.sqlite]!,
      );
      await half.customStatement(
        s5.experimentDecisionsGoGate.createStatementsByDialect[SqlDialect
            .sqlite]!,
      );
      expect(await userVersion(half), 4);
      final rawBefore = await rawRowsV5(half);
      await half.close();

      final db = openApp(NativeDatabase(file));
      addTearDown(db.close);
      expect(await userVersion(db), 5);
      expect(await rawRowsV5(db), rawBefore);
      expect(await triggerNames(db), containsAll(b2Triggers));
      await db.close();
      final check = openApp(NativeDatabase(file));
      addTearDown(check.close);
      await verifier.migrateAndValidate(check, 5);
    });

    test(
      'karar yazılmış dosya kapatılıp açılınca aynı satırı ve tetikleyicileri '
      'taşır; geçiş ikinci kez çalışmaz',
      () async {
        await writeV4File();
        final first = openApp(NativeDatabase(file));
        await insertDecision(first);
        final decFirst = await first
            .customSelect('SELECT * FROM experiment_decisions')
            .get();
        final rawFirst = await rawRowsV5(first);
        await first.close();

        final second = openApp(NativeDatabase(file));
        addTearDown(second.close);
        expect(await userVersion(second), 5);
        expect(await rawRowsV5(second), rawFirst);
        expect(
          (await second
                  .customSelect('SELECT * FROM experiment_decisions')
                  .get())
              .map((r) => r.data),
          decFirst.map((r) => r.data),
        );
        expect(await triggerNames(second), containsAll(b2Triggers));
        await expectLater(
          second.customStatement(
            "UPDATE experiment_decisions SET decision = 'stop'",
          ),
          throwsA(predicate<Object>((e) => '$e'.contains('immutable'))),
        );
        await expectLater(
          second.customStatement('DELETE FROM experiment_decisions'),
          throwsA(predicate<Object>((e) => '$e'.contains('immutable'))),
        );
      },
    );
  });
}
