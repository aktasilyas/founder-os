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
      expect(db.schemaVersion, 2);
      expect(await userVersion(db), 2);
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
        expect(await userVersion(db), 2);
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
      expect(await userVersion(second), 2);
      expect(await rawRows(second), rawFirst);
      expect((await second.select(second.suggestions).get()).map((s) => s.id), [
        's1',
      ]);
    });
  });
}
