// YEDEK-T1 test yardımcıları: sürüm başına sentetik veritabanı dosyası.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:founder_os/data/db/app_database.dart';

import '../../drift/founder_os/generated/schema.dart';
import '../../support/fixed_clock.dart';

final t0 = DateTime.utc(2026, 12, 2, 12);
final ms0 = t0.millisecondsSinceEpoch;
const dayMs = 24 * 60 * 60 * 1000;

SchemaVerifier newVerifier() => SchemaVerifier(GeneratedHelper());

/// Uygulamanın veritabanı sınıfı, hedef sürümü [version] olacak biçimde:
/// geçiş adımları yalnız o sürüme kadar koşar.
class AppAt extends AppDatabase {
  AppAt(super.e, this.version) : super(clock: FixedClock(t0));

  final int version;

  @override
  int get schemaVersion => version;
}

/// [v] sürümünün tablolarına sentetik satırlar (sahiplik zinciri tam; v5'te
/// GO kapısından geçen bir deney kararı).
List<String> seedStatements(int v) {
  final deadline = (ms0 - ms0 % dayMs) + 8 * dayMs;
  return [
    "INSERT INTO users (id, name, created_at) VALUES ('local', '', $ms0)",
    'INSERT INTO ideas (id, owner_id, title, pitch, importance, status, '
        "created_at, pooled_at, decided_at) VALUES ('i1', 'local', 'Fikir', "
        "'kısa', 2, 'go', $ms0, $ms0, ${ms0 + 1})",
    'INSERT INTO ideas (id, owner_id, title, importance, created_at, '
        "pooled_at) VALUES ('i2', 'local', 'Havuzda', 1, $ms0, $ms0)",
    'INSERT INTO decisions (id, owner_id, idea_id, category, question, '
        "choice, rationale, decided_at) VALUES ('d1', 'local', 'i1', 'idea', "
        "'q', 'go', 'gerekçe', ${ms0 + 1})",
    'INSERT INTO events (owner_id, idea_id, actor, type, payload, '
        "created_at) VALUES ('local', 'i1', 'user', 'idea.captured', '{}', "
        '$ms0)',
    'INSERT INTO events (owner_id, idea_id, actor, type, payload, '
        "created_at) VALUES ('local', 'i2', 'user', 'idea.captured', "
        "'{\"t\":1}', $ms0)",
    if (v >= 2)
      'INSERT INTO suggestions (id, owner_id, idea_id, kind, payload, '
          "status, source, created_at) VALUES ('s1', 'local', 'i1', "
          "'research_brief', '{}', 'pending', 'agent:test', $ms0)",
    if (v >= 3)
      'INSERT INTO idea_evidence (id, owner_id, idea_id, kind, polarity, '
          'strength, claim, source_ref, observed_at, dedupe_key, created_at) '
          "VALUES ('ev1', 'local', 'i1', 'manual', 'supports', 'strong', "
          "'iddia', 'kaynak', $ms0, 'k1', $ms0)",
    if (v >= 4) ...[
      'INSERT INTO hypotheses (id, owner_id, idea_id, kind, statement, '
          "created_at) VALUES ('h1', 'local', 'i1', 'problem', 'sorun var', "
          '$ms0)',
      'INSERT INTO experiments (id, owner_id, hypothesis_id, method, metric, '
          'unit, direction, success_value, stop_value, deadline, created_at) '
          "VALUES ('x1', 'local', 'h1', 'görüşme', 'oran', '%', "
          "'higher_is_better', 10.0, 1.0, $deadline, $ms0)",
      "UPDATE experiments SET result_value = 12.0, result_source = 'real', "
          "result_ref = 'kayıt', result_recorded_at = ${ms0 + 1000} "
          "WHERE id = 'x1'",
    ],
    if (v >= 5)
      'INSERT INTO experiment_decisions (id, owner_id, experiment_id, '
          'decision, rationale, evidence_id, decided_at) VALUES (\'ed1\', '
          "'local', 'x1', 'go', 'gerekçe', 'ev1', ${ms0 + 2000})",
  ];
}

/// [v] sürümünde temiz kurulmuş (üretilmiş şema) ve [statements] ile
/// doldurulmuş veritabanını [target]'a yazar.
Future<File> writeVersionFile(
  SchemaVerifier verifier,
  int v,
  File target, {
  List<String>? statements,
}) async {
  final schema = await verifier.schemaAt(v);
  final raw = schema.rawDatabase;
  try {
    for (final s in statements ?? seedStatements(v)) {
      raw.execute(s);
    }
    raw.execute('VACUUM INTO ?', [target.path]);
  } finally {
    raw.close();
  }
  return target;
}

/// Ham SQL ile dosyaya yazmak için (testte tahrif): geçiş yok.
Future<void> rawEdit(File file, List<String> statements) async {
  final db = NativeDatabase(file, enableMigrations: false);
  try {
    await db.ensureOpen(const _RawUser());
    for (final s in statements) {
      await db.runCustom(s);
    }
  } finally {
    await db.close();
  }
}

/// Ham okuma: geçiş yok.
Future<List<Map<String, Object?>>> rawSelect(File file, String sql) async {
  final db = NativeDatabase(file, enableMigrations: false);
  try {
    await db.ensureOpen(const _RawUser());
    return await db.runSelect(sql, const []);
  } finally {
    await db.close();
  }
}

class _RawUser implements QueryExecutorUser {
  const _RawUser();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      Future.value();
}

/// Bir dosyanın bayt içeriği; "aynı" karşılaştırması için.
List<int> bytesOf(String path) => File(path).readAsBytesSync();

/// Kökteki her dosyanın baytları (göreli yol → bayt).
Map<String, List<int>> snapshotTree(Directory root) => {
  for (final e in root.listSync(recursive: true, followLinks: false))
    if (e is File) e.path.substring(root.path.length): e.readAsBytesSync(),
};

/// Düzeltme turu 1'den önceki ayraçlı kodlama (alanlar U+0000, kayıtlar
/// U+0001). Yalnız gömme denemesinin eski kodlamada gerçekten çakıştığını
/// göstermek için; üretim kodu uzunluk önekli kodlamayı kullanır.
List<String> legacyFingerprintEntries(Iterable<Map<String, Object?>> rows) {
  final entries = <String>[];
  for (final r in rows) {
    final type = '${r['type']}';
    final name = '${r['name']}';
    final sql = r['sql'];
    if (type == 'table' &&
        const {
          'sqlite_sequence',
          'sqlite_stat1',
          'sqlite_stat2',
          'sqlite_stat3',
          'sqlite_stat4',
        }.contains(name)) {
      continue;
    }
    if (type == 'index' &&
        sql == null &&
        name.startsWith('sqlite_autoindex_')) {
      continue;
    }
    entries.add(
      [
        type,
        name,
        '${r['tbl_name']}',
        sql == null ? '\u0002' : '$sql',
      ].join('\u0000'),
    );
  }
  return entries..sort();
}

String legacyJoined(Iterable<Map<String, Object?>> rows) =>
    legacyFingerprintEntries(rows).join('\u0001');
