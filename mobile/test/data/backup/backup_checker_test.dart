// YEDEK-T1 Görev 2: dosya denetimi (Y4–Y8 yol kısmı, Y13).
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/backup/backup_checker.dart';
import 'package:founder_os/domain/backup/backup_repository.dart';

import 'backup_fixture.dart';

late Directory tmp;

/// Ret beklenen türlerden biri olmalı; metin yol, kullanıcı klasörü ve satır
/// içeriği taşımamalı (Y13).
Future<void> expectRejected(
  Future<Object?> call,
  Set<BackupFailure> failures,
) async {
  try {
    await call;
  } on BackupException catch (e) {
    expect(failures, contains(e.failure));
    expectNoLeak(e);
    return;
  }
  fail('ret bekleniyordu');
}

void expectNoLeak(Object e) {
  final text = e.toString();
  final home =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  for (final bad in [
    tmp.path,
    ?home,
    if (home != null) home.split(RegExp(r'[\\/]')).last,
    'Fikir',
    'iddia',
    'gerekçe',
    'founder_os.sqlite',
  ]) {
    expect(text, isNot(contains(bad)));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final verifier = newVerifier();
  late File v5;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('yedek_check_test_');
    v5 = await writeVersionFile(verifier, 5, File('${tmp.path}/v5.sqlite'));
  });
  tearDown(() async {
    try {
      await tmp.delete(recursive: true);
    } on FileSystemException {
      // Windows'ta açık kalan tanıtıcı; geçici dizin.
    }
  });

  test('temiz v1–v5 dosyaları geçer ve sürümünü döner', () async {
    for (var v = 1; v <= 5; v++) {
      final f = await writeVersionFile(
        verifier,
        v,
        File('${tmp.path}/ok$v.sqlite'),
      );
      expect(await checkBackupFile(f), v);
      expect(await checkBackupFile(f, requiredVersion: v), v);
    }
  });

  group('Y4 bozuk kaynak', () {
    Future<void> rejectsUnchanged(File f) async {
      final before = f.readAsBytesSync();
      await expectRejected(checkBackupFile(f), {
        BackupFailure.corrupt,
        BackupFailure.unreadable,
      });
      expect(f.readAsBytesSync(), before);
    }

    test('rastgele baytlar', () async {
      final r = Random(7);
      final f = File('${tmp.path}/rastgele')
        ..writeAsBytesSync(List.generate(8192, (_) => r.nextInt(256)));
      await rejectsUnchanged(f);
    });

    test('kırpılmış dosya', () async {
      final all = v5.readAsBytesSync();
      final f = File('${tmp.path}/kirpik')
        ..writeAsBytesSync(all.sublist(0, all.length ~/ 2));
      await rejectsUnchanged(f);
    });

    test('sayfası bozulmuş geçerli dosya', () async {
      final all = v5.readAsBytesSync();
      final pageSize = (all[16] << 8) | all[17];
      for (var i = pageSize; i < pageSize * 3 && i < all.length; i++) {
        all[i] = 0xA5;
      }
      final f = File('${tmp.path}/sayfa')..writeAsBytesSync(all);
      await rejectsUnchanged(f);
    });

    // Öteki okumalar (yabancı anahtar, sürüm, şema) bu sayfaya uğramaz;
    // yalnız bütünlük denetimi yakalar (mutasyon a).
    test('dizin sayfası bozulmuş, başka okuma etkilenmiyor', () async {
      final root = await rawSelect(
        v5,
        'SELECT rootpage FROM sqlite_master WHERE name = '
        "'events_owner_created_idx'",
      );
      final page = root.single['rootpage']! as int;
      final all = v5.readAsBytesSync();
      final pageSize = (all[16] << 8) | all[17];
      final start = (page - 1) * pageSize;
      for (var i = start + 8; i < start + pageSize; i++) {
        all[i] = 0xA5;
      }
      final f = File('${tmp.path}/dizin')..writeAsBytesSync(all);
      final before = f.readAsBytesSync();
      await expectRejected(checkBackupFile(f), {BackupFailure.corrupt});
      expect(f.readAsBytesSync(), before);
    });

    test('SQLite olmayan dosya', () async {
      final f = File('${tmp.path}/metin.txt')
        ..writeAsStringSync('merhaba dünya\n' * 500);
      await rejectsUnchanged(f);
    });
  });

  test('Y5 yabancı anahtar ihlali (kısıt kapalıyken yetim satır)', () async {
    await rawEdit(v5, [
      'INSERT INTO ideas (id, owner_id, title, importance, created_at, '
          "pooled_at) VALUES ('yetim', 'hayalet', 'Yetim', 1, $ms0, $ms0)",
    ]);
    await expectRejected(checkBackupFile(v5), {BackupFailure.foreignKey});
  });

  group('Y6 bilinmeyen sürüm', () {
    for (final v in [0, 6, 999]) {
      test('user_version $v', () async {
        await rawEdit(v5, ['PRAGMA user_version = $v']);
        await expectRejected(checkBackupFile(v5), {
          BackupFailure.unknownVersion,
        });
      });
    }
  });

  test('istenen sürüm tutmazsa ret', () async {
    final v3 = await writeVersionFile(
      verifier,
      3,
      File('${tmp.path}/v3.sqlite'),
    );
    await expectRejected(checkBackupFile(v3, requiredVersion: 5), {
      BackupFailure.schemaMismatch,
    });
  });

  group('Y7 şema kimliği', () {
    final cases = <String, List<String>>{
      'events_no_update kaldırılmış': ['DROP TRIGGER events_no_update'],
      'deney GO tetikleyicisi kaldırılmış': [
        'DROP TRIGGER experiment_decisions_go_gate',
      ],
      'CHECK kısıtı değiştirilmiş': [
        'PRAGMA writable_schema = ON',
        "UPDATE sqlite_master SET sql = replace(sql, 'importance BETWEEN 1 "
            "AND 3', 'importance BETWEEN 1 AND 9') WHERE name = 'ideas'",
        'PRAGMA writable_schema = OFF',
      ],
      'fazladan tetikleyici (çalışırsa satır yazar)': [
        'CREATE TRIGGER yabanci AFTER INSERT ON users BEGIN '
            'INSERT INTO events (owner_id, actor, type, created_at) '
            "VALUES ('local', 'system', 'yabanci', 0); END",
      ],
      'fazladan görünüm': ['CREATE VIEW yabanci_gorunum AS SELECT 1 AS x'],
      'sqlite_ adlı fazladan nesne': [
        'PRAGMA writable_schema = ON',
        'INSERT INTO sqlite_master (type, name, tbl_name, rootpage, sql) '
            "VALUES ('trigger', 'sqlite_gizli', 'users', 0, 'CREATE TRIGGER "
            "sqlite_gizli AFTER INSERT ON users BEGIN SELECT 1; END')",
        'PRAGMA writable_schema = OFF',
      ],
    };
    cases.forEach((name, edits) {
      test(name, () async {
        await rawEdit(v5, edits);
        await expectRejected(checkBackupFile(v5), {
          BackupFailure.schemaMismatch,
          BackupFailure.corrupt,
        });
      });
    });

    test('CHECK değişikliği bütünlükten geçer, şemada reddedilir', () async {
      await rawEdit(v5, cases['CHECK kısıtı değiştirilmiş']!);
      await expectRejected(checkBackupFile(v5), {BackupFailure.schemaMismatch});
    });

    test('aynı tablo adlarını taşıyan yabancı veritabanı', () async {
      final f = File('${tmp.path}/yabanci.sqlite');
      await rawEdit(f, [
        for (final t in [
          'users',
          'ideas',
          'decisions',
          'events',
          'suggestions',
          'idea_evidence',
          'hypotheses',
          'experiments',
          'experiment_decisions',
        ])
          'CREATE TABLE $t (id TEXT PRIMARY KEY, veri TEXT)',
        'PRAGMA user_version = 5',
      ]);
      await expectRejected(checkBackupFile(f), {BackupFailure.schemaMismatch});
    });

    test('gömme: kaldırılan tetikleyicinin kaydı önceki nesnenin SQL '
        'metnine gömülmüş', () async {
      const master = 'SELECT type, name, tbl_name, sql FROM sqlite_master';
      final rows = await rawSelect(v5, master);
      final entries = legacyFingerprintEntries(rows);
      final hidden = entries.indexWhere(
        (e) => e.startsWith('trigger\u0000events_no_update\u0000'),
      );
      expect(hidden, greaterThan(0));
      final host = rows.firstWhere(
        (r) => entries[hidden - 1].startsWith(
          '${r['type']}\u0000${r['name']}\u0000',
        ),
      );
      final forgedSql = '${host['sql']}\u0001${entries[hidden]}';
      final forgedRows = [
        for (final r in rows)
          if (r['name'] == 'events_no_update')
            null
          else if (r['name'] == host['name'])
            {...r, 'sql': forgedSql}
          else
            r,
      ].nonNulls;
      // Eski kodlamada bu dosya temiz v5 ile aynı dizgeye inerdi.
      expect(legacyJoined(forgedRows), legacyJoined(rows));
      String lit(String v) =>
          "'${v.replaceAll("'", "''").replaceAll('\u0000', "' || char(0) || '").replaceAll('\u0001', "' || char(1) || '")}'";
      await rawEdit(v5, [
        'DROP TRIGGER events_no_update',
        'PRAGMA writable_schema = ON',
        'UPDATE sqlite_master SET sql = ${lit(forgedSql)} '
            "WHERE name = ${lit('${host['name']}')}",
        'PRAGMA writable_schema = OFF',
      ]);
      await expectRejected(checkBackupFile(v5), {
        BackupFailure.schemaMismatch,
        BackupFailure.corrupt,
      });
    });

    test('v3 dosyasında fazladan tetikleyici', () async {
      final v3 = await writeVersionFile(
        verifier,
        3,
        File('${tmp.path}/v3.sqlite'),
      );
      await rawEdit(v3, [
        'CREATE TRIGGER yabanci AFTER INSERT ON ideas BEGIN SELECT 1; END',
      ]);
      await expectRejected(checkBackupFile(v3), {BackupFailure.schemaMismatch});
    });
  });

  group('Y8 yol', () {
    test('kaynak sembolik bağ', () async {
      final link = Link('${tmp.path}/bag.sqlite')..createSync(v5.path);
      await expectRejected(checkBackupFile(File(link.path)), {
        BackupFailure.pathRejected,
      });
    });

    for (final s in ['-wal', '-journal', '-shm']) {
      test('kaynağın yanında $s', () async {
        File('${v5.path}$s').writeAsBytesSync([0]);
        final before = v5.readAsBytesSync();
        await expectRejected(checkBackupFile(v5), {BackupFailure.pathRejected});
        expect(v5.readAsBytesSync(), before);
      });
    }

    test('kaynak yok ya da klasör', () async {
      await expectRejected(checkBackupFile(File('${tmp.path}/yok')), {
        BackupFailure.pathRejected,
      });
      await expectRejected(checkBackupFile(File(tmp.path)), {
        BackupFailure.pathRejected,
      });
    });
  });

  test('Y13 ret metni yalnız tür adı taşır', () {
    for (final f in BackupFailure.values) {
      expect(BackupException(f).toString(), 'BackupException(${f.name})');
    }
  });
}
