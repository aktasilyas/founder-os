// YEDEK-T1 Görev 2: şema parmak izi ve kabul kümesinin koruma testi (Y14).
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/backup/schema_fingerprint.dart';
import 'package:founder_os/data/backup/sha256.dart';
import 'package:founder_os/data/db/app_database.dart';

import '../../drift/founder_os/generated/schema.dart';
import '../../support/fixed_clock.dart';
import 'backup_fixture.dart';

const _master = 'SELECT type, name, tbl_name, sql FROM sqlite_master';

Future<String> _fingerprintOf(GeneratedDatabase db) async {
  final rows = await db.customSelect(_master).get();
  return schemaFingerprint(rows.map((r) => r.data));
}

/// Kabul kümesini gerçek şemalardan yeniden üretir: her sürüm için üretilmiş
/// şemayla temiz kurulum, uygulamanın kendi temiz kurulumu (v5) ve her eski
/// sürümden o sürüme gerçek geçiş adımları.
Future<Map<int, Set<String>>> regenerateAccepted() async {
  final verifier = newVerifier();
  final out = <int, Set<String>>{};
  for (final v in GeneratedHelper.versions) {
    final clean = await verifier.schemaAt(v);
    out
        .putIfAbsent(v, () => {})
        .add(schemaFingerprint(clean.rawDatabase.select(_master)));
    clean.rawDatabase.close();
    for (final from in GeneratedHelper.versions.where((f) => f < v)) {
      final schema = await verifier.schemaAt(from);
      final db = AppAt(schema.newConnection(), v);
      out[v]!.add(await _fingerprintOf(db));
      final uv = await db.customSelect('PRAGMA user_version').getSingle();
      expect(uv.data.values.single, v, reason: 'geçiş $from→$v');
      await db.close();
    }
  }
  final fresh = AppDatabase(NativeDatabase.memory(), clock: FixedClock(t0));
  out[5]!.add(await _fingerprintOf(fresh));
  await fresh.close();
  return out;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('sha256', () {
    for (final (input, hex) in [
      ('', 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'),
      (
        'abc',
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      ),
      (
        'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      ),
    ]) {
      test('"$input"', () => expect(sha256Hex(utf8.encode(input)), hex));
    }

    test('bir milyon "a"', () {
      expect(
        sha256Hex(List.filled(1000000, 0x61)),
        'cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0',
      );
    });
  });

  group('parmak izi', () {
    const a = {
      'type': 'table',
      'name': 't',
      'tbl_name': 't',
      'sql': 'CREATE TABLE t(x)',
    };
    const b = {
      'type': 'trigger',
      'name': 'g',
      'tbl_name': 't',
      'sql': 'CREATE TRIGGER g ...',
    };
    test('satır sırasından bağımsız', () {
      expect(schemaFingerprint([a, b]), schemaFingerprint([b, a]));
    });
    test('fazla, eksik ve değişmiş nesne parmak izini değiştirir', () {
      final base = schemaFingerprint([a]);
      expect(schemaFingerprint([a, b]), isNot(base));
      expect(schemaFingerprint([]), isNot(base));
      expect(
        schemaFingerprint([
          {...a, 'sql': 'CREATE TABLE t(x CHECK (x > 0))'},
        ]),
        isNot(base),
      );
    });
    test('iç nesneler dışarıda; sqlite_ adlı başka nesne içeride', () {
      final base = schemaFingerprint([a]);
      expect(
        schemaFingerprint([
          a,
          {
            'type': 'table',
            'name': 'sqlite_sequence',
            'tbl_name': 'sqlite_sequence',
            'sql': 'CREATE TABLE sqlite_sequence(name,seq)',
          },
          {
            'type': 'index',
            'name': 'sqlite_autoindex_t_1',
            'tbl_name': 't',
            'sql': null,
          },
        ]),
        base,
      );
      expect(
        schemaFingerprint([
          a,
          {
            'type': 'trigger',
            'name': 'sqlite_x',
            'tbl_name': 't',
            'sql': 'CREATE TRIGGER sqlite_x ...',
          },
        ]),
        isNot(base),
      );
    });
  });

  test('Y14: kabul kümesi üretilmiş şemalar ve gerçek geçiş adımlarından '
      'yeniden üretilenle aynı', () async {
    final regenerated = await regenerateAccepted();
    final literal = StringBuffer('{\n');
    for (final v in regenerated.keys.toList()..sort()) {
      literal.writeln('  $v: {');
      for (final f in regenerated[v]!.toList()..sort()) {
        literal.writeln("    '$f',");
      }
      literal.writeln('  },');
    }
    literal.write('}');
    expect(
      acceptedSchemaFingerprints,
      regenerated,
      reason: 'Tablo güncel değil; yeni değer:\n$literal',
    );
  });
}
