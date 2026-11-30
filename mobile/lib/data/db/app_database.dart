import 'package:drift/drift.dart';
import 'package:founder_os/data/db/app_database.steps.dart';
import 'package:founder_os/data/db/converters.dart';
import 'package:founder_os/domain/common/clock.dart';

part 'app_database.g.dart';

/// Yerel SQLite veritabanı. Şema `schema.drift` içinde, web Drizzle şemasının aynısıdır.
@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e, {required this.clock});

  static const localUserId = 'local';

  final Clock clock;

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Telefondaki veri v1'de. drift user_version'ı geçişten ve beforeOpen'dan
    // sonra, işlem dışında yazar; adımlar yarıda kalırsa yeniden çalışabilmeli.
    // createTable zaten IF NOT EXISTS; indeks de öyle yazılır.
    onUpgrade: stepByStep(
      from1To2: (m, schema) => transaction(() async {
        await m.createTable(schema.suggestions);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS suggestions_owner_idea_status_idx '
          'ON suggestions (owner_id, idea_id, status)',
        );
      }),
      from2To3: (m, schema) => transaction(() async {
        await m.createTable(schema.ideaEvidence);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idea_evidence_owner_idea_idx '
          'ON idea_evidence (owner_id, idea_id)',
        );
      }),
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement(
        'INSERT OR IGNORE INTO users (id, name, created_at) VALUES (?, ?, ?)',
        [localUserId, '', const UtcMillisConverter().toSql(clock.now())],
      );
    },
  );
}
