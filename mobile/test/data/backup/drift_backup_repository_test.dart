// YEDEK-T1 Görev 3: yedek alma ve yeni dosyaya geri yükleme.
// Y1–Y3, Y7 (çalışmayan tetikleyici), Y8 (akış), Y9–Y13, Y15, P1.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/backup/backup_checker.dart';
import 'package:founder_os/data/backup/backup_file_ops.dart';
import 'package:founder_os/data/backup/drift_backup_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/domain/backup/backup_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../../support/fixed_clock.dart';
import 'backup_fixture.dart';

const dbName = DriftBackupRepository.databaseName;
const marker = DriftBackupRepository.markerName;
const tables = [
  'users',
  'ideas',
  'decisions',
  'events',
  'suggestions',
  'idea_evidence',
  'hypotheses',
  'experiments',
  'experiment_decisions',
];

late Directory tmp;

/// Testin verdiği hata; metni yol taşır (Y13: dışarı sızmamalı).
class InjectedFailure implements Exception {
  @override
  String toString() => 'yapay hata ${tmp.path}${Platform.pathSeparator}x';
}

/// Kesinti: çağrı o adımda bırakılır (Exception değil; çevrilmez).
class Interrupted extends Error {}

/// Dosya işlemlerini kaydeder; istenen işlemden önce dosya koyar ya da hata
/// verdirir.
class RecordingOps implements BackupFileOps {
  RecordingOps({this.before});

  static final allLogs = <List<String>>[];
  final log = <String>[];
  Future<void> Function(String op, File? target)? before;
  final _inner = const IoBackupFileOps();

  RecordingOps start() {
    allLogs.add(log);
    return this;
  }

  String _name(File f) => f.path.split(Platform.pathSeparator).last;

  @override
  Future<Directory> createWorkDir(Directory root) async {
    log.add('createWorkDir');
    await before?.call('createWorkDir', null);
    return _inner.createWorkDir(root);
  }

  @override
  Future<void> createExclusive(File file) async {
    log.add('createExclusive:${_name(file)}');
    await before?.call('createExclusive:${_name(file)}', file);
    return _inner.createExclusive(file);
  }

  @override
  Future<void> writeFrom(File source, File target) async {
    log.add('writeFrom:${_name(target)}');
    await before?.call('writeFrom:${_name(target)}', target);
    return _inner.writeFrom(source, target);
  }

  @override
  Future<void> vacuumInto(GeneratedDatabase db, File target) async {
    log.add('vacuumInto:${_name(target)}');
    await before?.call('vacuumInto:${_name(target)}', target);
    return _inner.vacuumInto(db, target);
  }
}

class _InterceptedUser implements QueryExecutorUser {
  _InterceptedUser(this._inner, this._interceptor);

  final QueryExecutorUser _inner;
  final QueryInterceptor _interceptor;

  @override
  int get schemaVersion => _inner.schemaVersion;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      _inner.beforeOpen(executor.interceptWith(_interceptor), details);
}

/// Eşleşen deyimde hata veren yakalayıcı.
class FailOn extends QueryInterceptor {
  FailOn(this.match);

  final bool Function(String sql) match;
  bool armed = true;

  void _check(String sql, List<Object?> args) {
    if (armed && match('$sql $args')) throw InjectedFailure();
  }

  // Geçiş adımları açılışta, açılışın verdiği yürütücüde koşar; o da sarılır.
  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      executor.ensureOpen(_InterceptedUser(user, this));

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    _check(statement, args);
    return super.runCustom(executor, statement, args);
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    _check(statement, args);
    return super.runInsert(executor, statement, args);
  }
}

Future<void> expectFailure(Future<Object?> call, BackupFailure failure) async {
  try {
    await call;
  } on BackupException catch (e) {
    expect(e.failure, failure);
    final text = e.toString();
    final home =
        Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
    for (final bad in [tmp.path, ?home, 'Fikir', 'iddia', dbName]) {
      expect(text, isNot(contains(bad)));
    }
    return;
  }
  fail('ret bekleniyordu: $failure');
}

/// Dokuz tablonun içeriği (kimliğe göre sıralı).
Future<Map<String, List<Map<String, Object?>>>> dump(File f) async => {
  for (final t in tables)
    if ((await rawSelect(
      f,
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = '$t'",
    )).isNotEmpty)
      t: await rawSelect(f, 'SELECT * FROM $t ORDER BY id'),
};

List<Directory> workDirs(Directory root) =>
    root.listSync().whereType<Directory>().toList();

bool hasMarker(Directory d) => File('${d.path}/$marker').existsSync();

/// Y15: dosya işlemleri yalnız dört türde; oluşturulan adlar yalnız
/// veritabanı ve işaret; işaret her zaman son dosya işlemi.
void expectOpRules(List<String> log) {
  for (final op in log) {
    expect(
      op,
      isIn([
        'createWorkDir',
        'createExclusive:$dbName',
        'createExclusive:$marker',
        'writeFrom:$dbName',
        'vacuumInto:$dbName',
      ]),
    );
  }
  final i = log.indexOf('createExclusive:$marker');
  if (i >= 0) expect(i, log.length - 1);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final verifier = newVerifier();
  late Directory root;
  late File liveFile;
  late AppDatabase live;
  late FixedClock clock;
  late FailOn liveFail;

  Future<AppDatabase> openLive() async {
    liveFail = FailOn((s) => s.contains('backup.exported'))..armed = false;
    final db = AppDatabase(
      NativeDatabase(
        liveFile,
        setup: (raw) => raw.execute('PRAGMA busy_timeout = 10000'),
      ).interceptWith(liveFail),
      clock: clock,
    );
    for (final s in seedStatements(5)) {
      await db.customStatement(
        s.replaceFirst('INSERT INTO users', 'INSERT OR IGNORE INTO users'),
      );
    }
    return db;
  }

  DriftBackupRepository repo({
    RecordingOps? ops,
    BackupStepHook? onStep,
    CopyExecutorFactory? openCopy,
  }) => DriftBackupRepository(
    live: live,
    root: root.path,
    clock: clock,
    ops: (ops ?? RecordingOps()).start(),
    onStep: onStep,
    openCopy: openCopy,
  );

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('yedek_repo_test_');
    root = await Directory('${tmp.path}/kok').create();
    liveFile = File('${tmp.path}/canli.sqlite');
    clock = FixedClock(t0);
    live = await openLive();
  });

  tearDown(() async {
    await live.close();
    try {
      await tmp.delete(recursive: true);
    } on FileSystemException {
      // Windows'ta açık kalan tanıtıcı; geçici dizin.
    }
  });

  tearDownAll(() {
    // Y15: bütün vakalarda kaydedilen dosya işlemleri.
    expect(RecordingOps.allLogs, isNotEmpty);
    RecordingOps.allLogs.forEach(expectOpRules);
  });

  Future<int> liveEvents(String type) async =>
      (await live
              .customSelect(
                'SELECT count(*) AS n FROM events WHERE type = ?',
                variables: [Variable(type)],
              )
              .getSingle())
          .read<int>('n');

  test('Y1: v5 dolu veritabanı → yedek → yeni dosyaya geri yükleme', () async {
    final before = await dump(liveFile);
    expect(before.keys, tables);
    for (final t in tables) {
      expect(before[t], isNotEmpty, reason: t);
    }

    final backupPath = await repo().exportBackup();
    final backup = File(backupPath);
    expect(hasMarker(backup.parent), isTrue);
    expect(await checkBackupFile(backup), 5);
    // Yedek, yedek anındaki içerik; canlıdaki backup.exported yedekte yok.
    expect(await dump(backup), before);
    expect(await liveEvents('backup.exported'), 1);

    final restoredPath = await repo().restoreToNewFile(backupPath);
    final restored = File(restoredPath);
    expect(restored.parent.path, isNot(backup.parent.path));
    expect(hasMarker(restored.parent), isTrue);
    expect(
      restored.parent
          .listSync()
          .map((e) => e.path.split(Platform.pathSeparator).last)
          .toSet(),
      {dbName, marker},
    );

    final after = await dump(restored);
    for (final t in tables.where((t) => t != 'events')) {
      expect(after[t], before[t], reason: t);
    }
    final extra = after['events']!.skip(before['events']!.length).toList();
    expect(after['events']!.take(before['events']!.length), before['events']);
    expect(extra, hasLength(1));
    expect(extra.single['type'], 'backup.imported');
    expect(extra.single['actor'], 'user');
    expect(extra.single['owner_id'], 'local');

    // Sahiplik zinciri ve tetikleyiciler çalışıyor.
    final db = AppDatabase(NativeDatabase(restored), clock: clock);
    await expectLater(
      db.customStatement("UPDATE events SET type = 'x'"),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customStatement('DELETE FROM events'),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customStatement(
        'INSERT INTO experiment_decisions (id, owner_id, experiment_id, '
        "decision, rationale, evidence_id, decided_at) VALUES ('ed2', "
        "'local', 'x1', 'go', 'g', 'ev1', ${ms0 + 3000})",
      ),
      throwsA(isA<SqliteException>()),
    );
    expect((await db.customSelect('PRAGMA foreign_key_check').get()), isEmpty);
    await db.close();
  });

  group('Y2: eski sürüm dosyası → v5', () {
    for (final v in [1, 2, 3, 4]) {
      test('v$v', () async {
        final src = await writeVersionFile(
          verifier,
          v,
          File('${tmp.path}/v$v.sqlite'),
        );
        final srcBytes = src.readAsBytesSync();
        final before = await dump(src);
        final out = File(await repo().restoreToNewFile(src.path));
        expect(src.readAsBytesSync(), srcBytes);
        expect(
          (await rawSelect(out, 'PRAGMA user_version')).single.values.single,
          5,
        );
        expect(await checkBackupFile(out, requiredVersion: 5), 5);
        final after = await dump(out);
        for (final t in before.keys.where((t) => t != 'events')) {
          expect(after[t], before[t], reason: t);
        }
        expect(
          after['events']!.take(before['events']!.length),
          before['events'],
        );
        final db = AppDatabase(NativeDatabase(out), clock: clock);
        await verifier.migrateAndValidate(db, 5);
        await db.close();
      });
    }
  });

  group('Y3: üzerine yazmama', () {
    test(
      '(a) önceki tam ve yarım klasörler ve yabancı dosyalar varken',
      () async {
        final first = await repo().exportBackup();
        await expectLater(
          repo(
            onStep: (s) async {
              if (s == BackupStep.checked) throw Interrupted();
            },
          ).restoreToNewFile(first),
          throwsA(isA<Interrupted>()),
        );
        File('${root.path}/yabanci.txt').writeAsStringSync('dokunma');
        Directory('${root.path}/${IoBackupFileOps.workDirPrefix}elle')
            .createSync();
        File('${root.path}/${IoBackupFileOps.workDirPrefix}elle/$dbName')
            .writeAsStringSync('elle konmuş');
        final snap = snapshotTree(root);
        final dirsBefore = workDirs(root).map((d) => d.path).toSet();

        final e = await repo().exportBackup();
        final r = await repo().restoreToNewFile(first);
        for (final p in [e, r]) {
          expect(dirsBefore, isNot(contains(File(p).parent.path)));
        }
        final now = snapshotTree(root);
        snap.forEach((k, v) => expect(now[k], v, reason: k));
      },
    );

    test('(b) işaret önceden konmuşken yayım: yedek', () async {
      File? planted;
      final ops = RecordingOps(
        before: (op, f) async {
          if (op == 'createExclusive:$marker') {
            planted = f!..writeAsStringSync('konmuş');
          }
        },
      );
      await expectFailure(
        repo(ops: ops).exportBackup(),
        BackupFailure.publishFailed,
      );
      expect(planted!.readAsStringSync(), 'konmuş');
      expect(await liveEvents('backup.exported'), 0);
    });

    test('(b) işaret önceden konmuşken yayım: geri yükleme', () async {
      final src = await writeVersionFile(
        verifier,
        5,
        File('${tmp.path}/s.sqlite'),
      );
      File? planted;
      final ops = RecordingOps(
        before: (op, f) async {
          if (op == 'createExclusive:$marker') {
            planted = f!..writeAsStringSync('konmuş');
          }
        },
      );
      await expectFailure(
        repo(ops: ops).restoreToNewFile(src.path),
        BackupFailure.publishFailed,
      );
      expect(planted!.readAsStringSync(), 'konmuş');
    });

    test('(b) veritabanı adı dolu dosya olarak konmuşken yedek', () async {
      File? planted;
      final ops = RecordingOps(
        before: (op, f) async {
          if (op == 'vacuumInto:$dbName') {
            planted = f!..writeAsBytesSync(List.filled(5000, 7));
          }
        },
      );
      await expectFailure(
        repo(ops: ops).exportBackup(),
        BackupFailure.publishFailed,
      );
      expect(planted!.readAsBytesSync(), List.filled(5000, 7));
      expect(hasMarker(planted!.parent), isFalse);
      expect(await liveEvents('backup.exported'), 0);
    });

    test(
      '(b) veritabanı adı dolu dosya olarak konmuşken geri yükleme',
      () async {
        final src = await writeVersionFile(
          verifier,
          5,
          File('${tmp.path}/s.sqlite'),
        );
        File? planted;
        final ops = RecordingOps(
          before: (op, f) async {
            if (op == 'createExclusive:$dbName') {
              planted = f!..writeAsBytesSync(List.filled(5000, 7));
            }
          },
        );
        await expectFailure(
          repo(ops: ops).restoreToNewFile(src.path),
          BackupFailure.publishFailed,
        );
        expect(planted!.readAsBytesSync(), List.filled(5000, 7));
        expect(hasMarker(planted!.parent), isFalse);
      },
    );

    // Denetçi sınırı 1: yedek hedefi VACUUM INTO'dan önce üç biçimde konmuş.
    final outside = <String, File>{};
    final plants = <String, Future<void> Function(File target)>{
      '(i) dolu dosya': (t) async => t.writeAsBytesSync(List.filled(5000, 7)),
      '(ii) boş dosya': (t) async => t.writeAsBytesSync(const []),
      '(iii) sembolik bağ': (t) async {
        final o = File('${tmp.path}/dis_hedef')..writeAsBytesSync([1, 2, 3]);
        outside['bag'] = o;
        Link(t.path).createSync(o.path);
      },
    };
    plants.forEach((name, plant) {
      test('(b) yedek hedefi önceden konmuş: $name', () async {
        late File target;
        final out = repo(
          onStep: (s) async {
            if (s == BackupStep.workDirCreated) {
              final work = workDirs(root).single;
              target = File('${work.path}${Platform.pathSeparator}$dbName');
              await plant(target);
            }
          },
        ).exportBackup();
        await expectFailure(out, BackupFailure.publishFailed);
        final kind = FileSystemEntity.typeSync(target.path, followLinks: false);
        if (name.contains('bağ')) {
          expect(kind, FileSystemEntityType.link);
          expect(outside['bag']!.readAsBytesSync(), [1, 2, 3]);
        } else {
          expect(kind, FileSystemEntityType.file);
          expect(
            target.readAsBytesSync(),
            name.contains('dolu') ? List.filled(5000, 7) : <int>[],
          );
        }
        expect(hasMarker(target.parent), isFalse);
        expect(await liveEvents('backup.exported'), 0);
      });
    });

    // Denetçi sınırı 2: işaret bütünlük kanıtı değildir.
    test('işaretli klasördeki bozulmuş yedek geri yüklenmez', () async {
      final b = File(await repo().exportBackup());
      expect(hasMarker(b.parent), isTrue);
      final all = b.readAsBytesSync();
      final pageSize = (all[16] << 8) | all[17];
      for (var i = pageSize; i < pageSize * 2; i++) {
        all[i] = 0xA5;
      }
      b.writeAsBytesSync(all);
      final before = snapshotTree(root);
      await expectLater(
        repo().restoreToNewFile(b.path),
        throwsA(
          isA<BackupException>().having(
            (e) => e.failure,
            'failure',
            isIn([BackupFailure.corrupt, BackupFailure.unreadable]),
          ),
        ),
      );
      final now = snapshotTree(root);
      before.forEach((k, v) => expect(now[k], v, reason: k));
      expect(workDirs(root).where(hasMarker), hasLength(1));
    });

    test('(c) kök sembolik bağ', () async {
      final real = await Directory('${tmp.path}/gercek').create();
      final link = Link('${tmp.path}/bagli')..createSync(real.path);
      final r = DriftBackupRepository(
        live: live,
        root: link.path,
        clock: clock,
        ops: RecordingOps().start(),
      );
      await expectFailure(r.exportBackup(), BackupFailure.pathRejected);
      expect(real.listSync(), isEmpty);
    });
  });

  test('Y7: yabancı tetikleyici çalışmaz, geçiş başlamaz', () async {
    final src = await writeVersionFile(
      verifier,
      3,
      File('${tmp.path}/v3.sqlite'),
    );
    // Denetim atlanırsa backup.imported eklenirken çalışır ve satır yazar.
    await rawEdit(src, [
      'CREATE TRIGGER yabanci AFTER INSERT ON events BEGIN '
          'INSERT INTO ideas (id, owner_id, title, importance, created_at, '
          "pooled_at) VALUES ('yabanci', 'local', 'Yabanci', 1, 0, 0); END",
    ]);
    final srcBytes = src.readAsBytesSync();
    await expectFailure(
      repo().restoreToNewFile(src.path),
      BackupFailure.schemaMismatch,
    );
    final work = workDirs(root).single;
    expect(hasMarker(work), isFalse);
    final copy = File('${work.path}/$dbName');
    expect(src.readAsBytesSync(), srcBytes);
    expect(
      await rawSelect(copy, "SELECT * FROM ideas WHERE id = 'yabanci'"),
      isEmpty,
    );
    expect(
      await rawSelect(
        copy,
        "SELECT * FROM events WHERE type = 'backup.imported'",
      ),
      isEmpty,
    );
    expect(
      (await rawSelect(copy, 'PRAGMA user_version')).single.values.single,
      3,
    );
  });

  group('Y8: yol', () {
    // Denetçi sınırı 3.
    test('kaynak kökün altındaki işaretsiz (yarım) klasörde', () async {
      await expectLater(
        repo(
          onStep: (s) async {
            if (s == BackupStep.checked) throw Interrupted();
          },
        ).exportBackup(),
        throwsA(isA<Interrupted>()),
      );
      final half = workDirs(root).single;
      expect(hasMarker(half), isFalse);
      final before = snapshotTree(root);
      await expectFailure(
        repo().restoreToNewFile('${half.path}${Platform.pathSeparator}$dbName'),
        BackupFailure.pathRejected,
      );
      expect(workDirs(root), hasLength(1));
      final now = snapshotTree(root);
      before.forEach((k, v) => expect(now[k], v, reason: k));
    });

    test('kök yok', () async {
      final r = DriftBackupRepository(
        live: live,
        root: '${tmp.path}/yok',
        clock: clock,
        ops: RecordingOps().start(),
      );
      await expectFailure(r.exportBackup(), BackupFailure.pathRejected);
      expect(await liveEvents('backup.exported'), 0);
    });

    test('kök yazılamıyor', () async {
      final ops = RecordingOps(
        before: (op, _) async {
          if (op == 'createWorkDir') {
            throw FileSystemException('izin yok', root.path);
          }
        },
      );
      await expectFailure(
        repo(ops: ops).exportBackup(),
        BackupFailure.publishFailed,
      );
      expect(root.listSync(), isEmpty);
      expect(await liveEvents('backup.exported'), 0);
    });

    test('kaynak sembolik bağ ya da yanında -wal / -journal', () async {
      final src = await writeVersionFile(
        verifier,
        5,
        File('${tmp.path}/s.sqlite'),
      );
      final link = Link('${tmp.path}/bag.sqlite')..createSync(src.path);
      await expectFailure(
        repo().restoreToNewFile(link.path),
        BackupFailure.pathRejected,
      );
      for (final s in ['-wal', '-journal']) {
        final side = File('${src.path}$s')..writeAsBytesSync([1]);
        await expectFailure(
          repo().restoreToNewFile(src.path),
          BackupFailure.pathRejected,
        );
        side.deleteSync();
      }
      expect(root.listSync(), isEmpty);
    });
  });

  group('Y9: geri yüklemede hata ve kesinti', () {
    late File src;
    late List<int> srcBytes;
    late Map<String, List<int>> rootBefore;

    setUp(() async {
      src = await writeVersionFile(verifier, 1, File('${tmp.path}/v1.sqlite'));
      srcBytes = src.readAsBytesSync();
      // Kökte önceki bir tam yedek.
      await repo().exportBackup();
      rootBefore = snapshotTree(root);
    });

    Future<void> expectCleanAfter() async {
      expect(src.readAsBytesSync(), srcBytes);
      final now = snapshotTree(root);
      rootBefore.forEach((k, v) => expect(now[k], v, reason: k));
      final half = workDirs(root)
          .where(
            (d) => !rootBefore.keys.any(
              (k) => k.contains(d.path.substring(root.path.length)),
            ),
          )
          .toList();
      for (final d in half) {
        expect(hasMarker(d), isFalse);
      }
      // Sonraki çağrı yarım klasöre dokunmadan yeni klasörde başarır.
      final snap = snapshotTree(root);
      final ok = await repo().restoreToNewFile(src.path);
      expect(snap.keys.any((k) => ok.endsWith(k)), isFalse);
      final now2 = snapshotTree(root);
      snap.forEach((k, v) => expect(now2[k], v, reason: k));
    }

    test('kopyalama hata', () async {
      final ops = RecordingOps(
        before: (op, _) async {
          if (op == 'writeFrom:$dbName') throw InjectedFailure();
        },
      );
      await expectFailure(
        repo(ops: ops).restoreToNewFile(src.path),
        BackupFailure.unreadable,
      );
      await expectCleanAfter();
    });

    test('geçiş yarıda hata (v2→v3 adımı)', () async {
      await expectFailure(
        repo(
          openCopy: (f) =>
              NativeDatabase(f)
                  .interceptWith(FailOn((s) => s.contains('idea_evidence'))),
        ).restoreToNewFile(src.path),
        BackupFailure.schemaMismatch,
      );
      // v1→v2 adımı yazıldı, v2→v3 yazılmadı: yarım geçiş klasörde kaldı.
      final half = workDirs(root).firstWhere((d) => !hasMarker(d));
      final copy = File('${half.path}/$dbName');
      expect(
        await rawSelect(
          copy,
          "SELECT name FROM sqlite_master WHERE name = 'suggestions'",
        ),
        isNotEmpty,
      );
      expect(
        await rawSelect(
          copy,
          "SELECT name FROM sqlite_master WHERE name = 'idea_evidence'",
        ),
        isEmpty,
      );
      await expectCleanAfter();
    });

    test('backup.imported yazımı hata', () async {
      await expectFailure(
        repo(
          openCopy: (f) => NativeDatabase(f).interceptWith(
            FailOn((s) => s.contains('"events"') && s.startsWith('INSERT')),
          ),
        ).restoreToNewFile(src.path),
        BackupFailure.eventWriteFailed,
      );
      await expectCleanAfter();
    });

    test('yayım hata', () async {
      final ops = RecordingOps(
        before: (op, _) async {
          if (op == 'createExclusive:$marker') throw InjectedFailure();
        },
      );
      await expectFailure(
        repo(ops: ops).restoreToNewFile(src.path),
        BackupFailure.publishFailed,
      );
      await expectCleanAfter();
    });

    for (final step in BackupStep.values.where(
      (s) => s != BackupStep.published,
    )) {
      test('${step.name} adımından hemen sonra kesinti', () async {
        await expectLater(
          repo(
            onStep: (s) async {
              if (s == step) throw Interrupted();
            },
          ).restoreToNewFile(src.path),
          throwsA(isA<Interrupted>()),
        );
        await expectCleanAfter();
      });

      test('${step.name} adımından hemen sonra hata', () async {
        await expectFailure(
          repo(
            onStep: (s) async {
              if (s == step) throw InjectedFailure();
            },
          ).restoreToNewFile(src.path),
          BackupFailure.publishFailed,
        );
        await expectCleanAfter();
      });
    }

    test('yayımdan sonra kesinti: işaret kalır, başarı dönmez', () async {
      await expectLater(
        repo(
          onStep: (s) async {
            if (s == BackupStep.published) throw Interrupted();
          },
        ).restoreToNewFile(src.path),
        throwsA(isA<Interrupted>()),
      );
      expect(src.readAsBytesSync(), srcBytes);
      final done = workDirs(root)
          .where(hasMarker)
          .where(
            (d) => !rootBefore.keys.any(
              (k) => k.contains(d.path.substring(root.path.length)),
            ),
          )
          .toList();
      expect(done, hasLength(1));
      expect(
        await checkBackupFile(
          File('${done.single.path}/$dbName'),
          requiredVersion: 5,
        ),
        5,
      );
    });
  });

  // Düzeltme turu 2: çalışma klasöründe yan dosya listesinde olmayan
  // yabancı bir ad varken yayım yapılmaz (`_expectOnly`).
  group('Y10: çalışma klasöründe beklenmeyen ad', () {
    const foreign = 'yabanci.txt';
    Directory halfDir() => workDirs(root).where((d) => !hasMarker(d)).single;

    test('yedek: denetimden önce yabancı ad', () async {
      await expectFailure(
        repo(
          onStep: (s) async {
            if (s == BackupStep.fileWritten) {
              File('${halfDir().path}/$foreign').writeAsBytesSync([1]);
            }
          },
        ).exportBackup(),
        BackupFailure.publishFailed,
      );
      expect(workDirs(root).where(hasMarker), isEmpty);
      expect(await liveEvents('backup.exported'), 0);
    });

    for (final (label, step) in [
      ('denetimden önce', BackupStep.fileWritten),
      ('kapatmadan önce (ikinci denetim)', BackupStep.eventWritten),
    ]) {
      test('geri yükleme: $label yabancı ad', () async {
        final source = await repo().exportBackup();
        final exported = await liveEvents('backup.exported');
        await expectFailure(
          repo(
            onStep: (s) async {
              if (s == step) {
                File('${halfDir().path}/$foreign').writeAsBytesSync([1]);
              }
            },
          ).restoreToNewFile(source),
          BackupFailure.publishFailed,
        );
        // Yalnız kaynak yedeğin klasörü işaretli; yeni klasör yayımlanmadı.
        expect(workDirs(root).where(hasMarker), hasLength(1));
        expect(hasMarker(halfDir()), isFalse);
        expect(await liveEvents('backup.exported'), exported);
        final copy = File('${halfDir().path}/$dbName');
        if (step == BackupStep.fileWritten) {
          // Olay yazımına varılmadı: kopyada backup.imported yok.
          final rows = await rawSelect(
            copy,
            "SELECT id FROM events WHERE type = 'backup.imported'",
          );
          expect(rows, isEmpty);
        }
      });
    }
  });

  group('Y10: yedekte hata', () {
    // Denetçi sınırı 4: yayımdan sonra, olay yazımından önce kesinti.
    test('yayımdan sonra kesinti: dosya ve işaret kalır, başarı dönmez, '
        'olay yok', () async {
      await expectLater(
        repo(
          onStep: (s) async {
            if (s == BackupStep.published) throw Interrupted();
          },
        ).exportBackup(),
        throwsA(isA<Interrupted>()),
      );
      final work = workDirs(root).single;
      expect(hasMarker(work), isTrue);
      expect(await checkBackupFile(File('${work.path}/$dbName')), 5);
      expect(await liveEvents('backup.exported'), 0);
    });

    for (final step in [
      BackupStep.workDirCreated,
      BackupStep.fileWritten,
      BackupStep.checked,
    ]) {
      test(
        'yayımdan önce ${step.name} adımında kesinti: işaret yok, olay yok',
        () async {
          await expectLater(
            repo(
              onStep: (s) async {
                if (s == step) throw Interrupted();
              },
            ).exportBackup(),
            throwsA(isA<Interrupted>()),
          );
          expect(workDirs(root).where(hasMarker), isEmpty);
          expect(await liveEvents('backup.exported'), 0);
        },
      );
    }

    test('denetim reddi', () async {
      await live.customStatement(
        'CREATE TRIGGER yabanci AFTER INSERT ON ideas BEGIN SELECT 1; END',
      );
      await expectFailure(repo().exportBackup(), BackupFailure.schemaMismatch);
      expect(workDirs(root).where(hasMarker), isEmpty);
      expect(await liveEvents('backup.exported'), 0);
    });

    test('yayım hata', () async {
      final ops = RecordingOps(
        before: (op, _) async {
          if (op == 'createExclusive:$marker') throw InjectedFailure();
        },
      );
      await expectFailure(
        repo(ops: ops).exportBackup(),
        BackupFailure.publishFailed,
      );
      expect(workDirs(root).where(hasMarker), isEmpty);
      expect(await liveEvents('backup.exported'), 0);
    });

    test('backup.exported yazımı hata', () async {
      liveFail.armed = true;
      await expectFailure(
        repo().exportBackup(),
        BackupFailure.eventWriteFailed,
      );
      liveFail.armed = false;
      final work = workDirs(root).single;
      expect(hasMarker(work), isTrue);
      expect(await checkBackupFile(File('${work.path}/$dbName')), 5);
      expect(await liveEvents('backup.exported'), 0);
    });
  });

  test('Y11: eşzamanlı yazım sürerken yedek iç tutarlı', () async {
    // Belirlenimci sıralama (düzeltme turu 2): yazıcı ayrı isolate'te ayrı
    // bağlantıdır. Bir yazım işlemi VACUUM INTO başlamadan önce açılır, ilk
    // satırını yazar ve yedek alınırken taahhüt edilmeden bekler; VACUUM INTO
    // bittikten sonra tamamlanır. Yedek sürerken bir yazım daha taahhüt
    // edilir. Serbest yarışan döngü canlı bağlantıyı busy_timeout'u aşacak
    // kadar aç bırakıyordu (kilit açlığı); yarış yok, beklemeler sınırlı.
    final writer = AppDatabase(
      NativeDatabase.createInBackground(
        liveFile,
        setup: (raw) => raw.execute('PRAGMA busy_timeout = 10000'),
      ),
      clock: clock,
    );
    Future<void> insertIdea(String id) => writer.customStatement(
      'INSERT INTO ideas (id, owner_id, title, importance, created_at, '
      "pooled_at) VALUES ('$id', 'local', 'Yazan', 1, $ms0, $ms0)",
    );
    Future<void> insertEvent(String id) => writer.customStatement(
      'INSERT INTO events (owner_id, idea_id, actor, type, created_at) '
      "VALUES ('local', '$id', 'user', 'idea.captured', $ms0)",
    );
    Future<void> writeIdea(String id) => writer.transaction(() async {
      await insertIdea(id);
      await insertEvent(id);
    });
    Future<T> bounded<T>(Future<T> f) => f.timeout(const Duration(seconds: 30));

    for (var i = 0; i < 20; i++) {
      await writeIdea('w$i');
    }
    final firstRowWritten = Completer<void>();
    final release = Completer<void>();
    Future<void>? held;
    var heldCommittedAfterSnapshot = false;
    final path = await repo(
      onStep: (s) async {
        if (s == BackupStep.workDirCreated) {
          held = writer.transaction(() async {
            await insertIdea('h');
            firstRowWritten.complete();
            await release.future;
            await insertEvent('h');
          });
          // Yazım işlemi açık ve ilk satırı yazılmış: VACUUM INTO bunun
          // üstünde koşar.
          await bounded(firstRowWritten.future);
        } else if (s == BackupStep.fileWritten) {
          release.complete();
          await bounded(held!);
          heldCommittedAfterSnapshot = true;
          // Yedek henüz yayımlanmadan taahhüt edilen ikinci yazım.
          await bounded(writeIdea('a'));
        }
      },
    ).exportBackup();
    expect(heldCommittedAfterSnapshot, isTrue);
    for (var i = 20; i < 40; i++) {
      await writeIdea('w$i');
    }
    await writer.close();

    final b = File(path);
    expect(await checkBackupFile(b), 5);
    final ideas = await rawSelect(
      b,
      "SELECT id FROM ideas WHERE id LIKE 'w%' OR id IN ('h', 'a')",
    );
    // Yedek, VACUUM INTO anındaki taahhütlü durumdur: önceki 20 yazım var;
    // açık işlemin yazdığı satır ve sonra taahhüt edilenler yok.
    expect(ideas.map((r) => r['id']).toSet(), {
      for (var i = 0; i < 20; i++) 'w$i',
    });
    expect(
      await rawSelect(
        b,
        'SELECT i.id FROM ideas i WHERE NOT EXISTS '
        '(SELECT 1 FROM events e WHERE e.idea_id = i.id)',
      ),
      isEmpty,
    );
    expect(
      await rawSelect(
        b,
        'SELECT e.id FROM events e WHERE e.idea_id IS NOT NULL AND NOT EXISTS '
        '(SELECT 1 FROM ideas i WHERE i.id = e.idea_id)',
      ),
      isEmpty,
    );
    // Canlıda yazımların hepsi tamamlandı: yazım gerçekten yedek sürerken
    // ilerledi.
    final liveIdeas = await live
        .customSelect(
          "SELECT id FROM ideas WHERE id LIKE 'w%' OR id IN ('h', 'a')",
        )
        .get();
    expect(liveIdeas, hasLength(42));
    final heldEvents = await live
        .customSelect("SELECT id FROM events WHERE idea_id = 'h'")
        .get();
    expect(heldEvents, hasLength(1));
  });

  test('Y12: kaynak kopyalandıktan sonra değişir', () async {
    final src = await writeVersionFile(
      verifier,
      5,
      File('${tmp.path}/s.sqlite'),
    );
    late List<int> changed;
    final out = await repo(
      onStep: (s) async {
        if (s == BackupStep.fileWritten) {
          await rawEdit(src, [
            'INSERT INTO ideas (id, owner_id, title, importance, created_at, '
                "pooled_at) VALUES ('sonra', 'local', 'Sonra', 1, $ms0, $ms0)",
          ]);
          changed = src.readAsBytesSync();
        }
      },
    ).restoreToNewFile(src.path);
    expect(
      await rawSelect(File(out), "SELECT id FROM ideas WHERE id = 'sonra'"),
      isEmpty,
    );
    // Çağrı kaynağa yazmadı: testin değiştirdiği bayt aynen duruyor.
    expect(src.readAsBytesSync(), changed);
  });

  test(
    'P1: üretilen dosya veritabanı sınıfıyla açılır ve kullanılır',
    () async {
      final out = File(
        await repo().restoreToNewFile(await repo().exportBackup()),
      );
      final db = AppDatabase(NativeDatabase(out), clock: clock);
      final ideas = DriftIdeaRepository(db, userId: 'local', clock: clock);
      final idea = await ideas.capture(
        title: 'Yeni fikir',
        importance: Importance.medium,
      );
      clock.advance(const Duration(hours: 25));
      await ideas.startResearch(idea.id);
      await ideas.decide(
        idea.id,
        verdict: Verdict.noGo,
        rationale: 'gerekmedi',
      );
      final types = (await db.select(db.events).get()).map((e) => e.type);
      expect(
        types,
        containsAllInOrder([
          'backup.imported',
          'idea.captured',
          'research.started',
          'idea.decided',
        ]),
      );
      expect(types.last, 'idea.decided');
      await db.close();
    },
  );
}
