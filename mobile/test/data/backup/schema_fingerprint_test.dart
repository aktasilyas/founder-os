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

    // Beklenen değerler Python hashlib ile bağımsız üretildi.
    test('55 bayt "a" (blok sınırı)', () {
      expect(
        sha256Hex(List.filled(55, 0x61)),
        '9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318',
      );
    });
    test('56 bayt "a" (blok sınırı)', () {
      expect(
        sha256Hex(List.filled(56, 0x61)),
        'b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a',
      );
    });
    test('63 bayt "a" (blok sınırı)', () {
      expect(
        sha256Hex(List.filled(63, 0x61)),
        '7d3e74a05d7db15bce4ad9ec0658ea98e3f06eeecf16b4c6fff2da457ddc2f34',
      );
    });
    test('64 bayt "a" (blok sınırı)', () {
      expect(
        sha256Hex(List.filled(64, 0x61)),
        'ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb',
      );
    });
    test('65 bayt "a" (blok sınırı)', () {
      expect(
        sha256Hex(List.filled(65, 0x61)),
        '635361c48bb9eab14198e76ea8ab7f1a41685d6ad62aa9146d301d4f17eb0ae0',
      );
    });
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
    test('Y7 gömme: eksik nesnenin kaydı başka nesnenin SQL metnine '
        'gömülse de parmak izi değişir', () {
      final forged = {
        ...a,
        'sql':
            '${a['sql']}\u0001'
            '${[b['type'], b['name'], b['tbl_name'], b['sql']].join('\u0000')}',
      };
      // Eski ayraçlı kodlamada iki küme aynı dizgeye iner (açık buydu).
      expect(legacyJoined([forged]), legacyJoined([a, b]));
      expect(schemaFingerprint([forged]), isNot(schemaFingerprint([a, b])));
      // Alan sınırı kaydırma: ad ile tablo adı arasındaki ayraç gömülü.
      expect(
        schemaFingerprint([
          {...a, 'name': 't\u0000t', 'tbl_name': ''},
        ]),
        isNot(
          schemaFingerprint([
            {...a, 'name': 't', 'tbl_name': 't\u0000'},
          ]),
        ),
      );
    });
    test("SQL'siz nesne ile boş SQL ayrı", () {
      final c = {'type': 'index', 'name': 'i', 'tbl_name': 't'};
      expect(
        schemaFingerprint([
          {...c, 'sql': null},
        ]),
        isNot(
          schemaFingerprint([
            {...c, 'sql': ''},
          ]),
        ),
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
