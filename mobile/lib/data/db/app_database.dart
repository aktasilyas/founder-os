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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Telefondaki veri v1'de; her adım yalnızca bir kez, sürüm artarken çalışır.
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.createTable(schema.suggestions);
        await m.createIndex(schema.suggestionsOwnerIdeaStatusIdx);
      },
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
