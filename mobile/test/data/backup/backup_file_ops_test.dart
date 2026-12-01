// YEDEK-T1 Görev 1: yayım yolunun dayandığı üç platform özelliği (dur
// koşulu) gerçek dosya sisteminde, ve Y15'in kaynak denetimi.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/backup/backup_file_ops.dart';
import 'package:founder_os/data/db/app_database.dart';

import '../../support/fixed_clock.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  const ops = IoBackupFileOps();

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('yedek_ops_test_');
  });
  tearDown(() async {
    try {
      await tmp.delete(recursive: true);
    } on FileSystemException {
      // Windows'ta açık kalan tanıtıcı; geçici dizin, testi etkilemez.
    }
  });

  group('dur koşulu (a): çalışma klasörü', () {
    test('art arda çağrılar ayrı, boş ve yeni klasör döner; '
        'kökte önceden var olan klasörlerin hiçbirini döndürmez', () async {
      final root = await Directory('${tmp.path}/kok').create();
      final before = <String>{};
      for (var i = 0; i < 20; i++) {
        final d = await Directory(
          '${root.path}/${IoBackupFileOps.workDirPrefix}$i',
        ).create();
        await File('${d.path}/icerik').writeAsString('$i');
        before.add(d.absolute.path);
      }

      final made = <String>{};
      for (var i = 0; i < 100; i++) {
        final d = await ops.createWorkDir(root);
        expect(d.parent.absolute.path, root.absolute.path);
        expect(before, isNot(contains(d.absolute.path)));
        expect(d.listSync(), isEmpty);
        made.add(d.absolute.path);
      }
      expect(made, hasLength(100));
      for (var i = 0; i < 20; i++) {
        expect(
          File('${root.path}/${IoBackupFileOps.workDirPrefix}$i/icerik')
              .readAsStringSync(),
          '$i',
        );
      }
    });
  });

  group('dur koşulu (b): dışlayıcı oluşturma', () {
    test('var olan adda hata verir, dosya bayt bayt aynı kalır', () async {
      final f = File('${tmp.path}/founder_os.sqlite');
      await f.writeAsBytes([1, 2, 3, 4]);
      await expectLater(
        ops.createExclusive(f),
        throwsA(isA<FileSystemException>()),
      );
      expect(f.readAsBytesSync(), [1, 2, 3, 4]);
    });

    test('yeni adda boş dosya açar', () async {
      final f = File('${tmp.path}/TAMAM');
      await ops.createExclusive(f);
      expect(f.lengthSync(), 0);
    });
  });

  group('dur koşulu (c): VACUUM INTO', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase(
        NativeDatabase.memory(),
        clock: FixedClock(DateTime.utc(2026, 12, 2)),
      );
      await db.customSelect('SELECT 1').get();
    });
    tearDown(() => db.close());

    test('dolu dosyaya hata verir, dosya bayt bayt aynı kalır', () async {
      final f = File('${tmp.path}/founder_os.sqlite');
      await f.writeAsBytes(List.generate(4096, (i) => i % 251));
      final before = f.readAsBytesSync();
      await expectLater(ops.vacuumInto(db, f), throwsA(anything));
      expect(f.readAsBytesSync(), before);
    });

    test('yeni ada tutarlı bir SQLite dosyası yazar', () async {
      final f = File('${tmp.path}/founder_os.sqlite');
      await ops.vacuumInto(db, f);
      final head = f.readAsBytesSync().sublist(0, 16);
      expect(String.fromCharCodes(head), 'SQLite format 3\u0000');
    });
  });

  group('akışla yazma', () {
    test('kaynağın baytlarını dışlayıcı açılmış boş dosyaya yazar; '
        'kaynak aynı kalır', () async {
      final src = File('${tmp.path}/kaynak');
      final bytes = List.generate(300000, (i) => (i * 7) % 256);
      await src.writeAsBytes(bytes);
      final dst = File('${tmp.path}/hedef');
      await ops.createExclusive(dst);
      await ops.writeFrom(src, dst);
      expect(dst.readAsBytesSync(), bytes);
      expect(src.readAsBytesSync(), bytes);
    });

    test('hedef boş değilse yazmaz', () async {
      final src = File('${tmp.path}/kaynak');
      await src.writeAsBytes([9, 9]);
      final dst = File('${tmp.path}/hedef');
      await dst.writeAsBytes([1]);
      await expectLater(
        ops.writeFrom(src, dst),
        throwsA(isA<FileSystemException>()),
      );
      expect(dst.readAsBytesSync(), [1]);
    });
  });

  test('Y15: yedek kodunda silme, taşıma, kopyalama ve kırpan yazma yok; '
      'her dosya oluşturma dışlayıcı', () {
    final files = Directory('lib/data/backup')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    final forbidden = RegExp(
      r'\.(delete|deleteSync|rename|renameSync|copy|copySync|writeAsBytes|'
      r'writeAsBytesSync|writeAsString|writeAsStringSync|openWrite|'
      r'createSync)\(|FileMode\.(write|append)\b',
    );
    final create = RegExp(r'\.create\(([^)]*)\)');
    for (final f in files) {
      final src = f.readAsStringSync();
      expect(forbidden.hasMatch(src), isFalse, reason: f.path);
      for (final m in create.allMatches(src)) {
        expect(m[1], contains('exclusive: true'), reason: f.path);
      }
    }
  });
}
