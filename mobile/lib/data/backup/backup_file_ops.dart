import 'dart:io';

import 'package:drift/drift.dart';

/// Yedek ve geri yüklemenin bütün dosya işlemleri (YEDEK-T1 R3).
///
/// Bu arayüzde silme, taşıma ve kopyalama yoktur (Y15). Dosya oluşturmanın
/// iki yolu vardır: [createExclusive] (var olan adda hata) ve [vacuumInto]
/// (dolu dosyada hata; yalnız bu çağrının açtığı klasörde kullanılır).
/// Testler belirli adımda hata verdirmek için bu arayüzü sarar.
abstract interface class BackupFileOps {
  /// Kökün içinde yeni, boş bir çalışma klasörü açar. Var olan klasörü
  /// döndürmez (`Directory.createTemp`).
  Future<Directory> createWorkDir(Directory root);

  /// Boş dosyayı dışlayıcı açar; ad varsa [FileSystemException].
  Future<void> createExclusive(File file);

  /// [source] baytlarını [createExclusive] ile açılmış boş [target]'a akışla
  /// yazar. Hedef boş değilse yazmaz.
  Future<void> writeFrom(File source, File target);

  /// [db]'nin tutarlı anlık görüntüsünü [target]'a yazar (`VACUUM INTO`).
  Future<void> vacuumInto(GeneratedDatabase db, File target);
}

class IoBackupFileOps implements BackupFileOps {
  const IoBackupFileOps();

  static const workDirPrefix = 'yedek_';

  // Dayanak (plan R3 tablosu): createTemp Linux ve Android'de mkdirat,
  // Windows'ta CreateDirectoryW ile açar; ad varsa yeni adla yeniden dener,
  // var olan klasörde başarı dönmez.
  @override
  Future<Directory> createWorkDir(Directory root) =>
      root.createTemp(workDirPrefix);

  @override
  Future<void> createExclusive(File file) => file.create(exclusive: true);

  @override
  Future<void> writeFrom(File source, File target) async {
    // writeOnlyAppend kırpmaz; dışlayıcı açılmış boş dosyaya eklenir.
    final out = await target.open(mode: FileMode.writeOnlyAppend);
    try {
      if (await out.length() != 0) {
        throw const FileSystemException('target is not empty');
      }
      await for (final chunk in source.openRead()) {
        await out.writeFrom(chunk);
      }
      await out.flush();
    } finally {
      await out.close();
    }
  }

  // SQLite: hedef yoksa ya da boşsa yazar, değilse hata.
  @override
  Future<void> vacuumInto(GeneratedDatabase db, File target) =>
      db.customStatement('VACUUM INTO ?', [target.path]);
}
