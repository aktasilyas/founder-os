import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:founder_os/data/backup/schema_fingerprint.dart';
import 'package:founder_os/domain/backup/backup_repository.dart';

/// Bir SQL okumasının sonucu (yalnız okuma: PRAGMA ve `sqlite_master`).
typedef SqlReader = Future<List<Map<String, Object?>>> Function(String sql);

const minBackupVersion = 1;
const maxBackupVersion = 5;
const _sidecarSuffixes = ['-wal', '-shm', '-journal'];

/// Denetim adım 1: olağan dosya, sembolik bağ değil, yanında `-wal`, `-shm`,
/// `-journal` yok.
Future<void> checkBackupPath(File file) async {
  if (await FileSystemEntity.type(file.path, followLinks: false) !=
      FileSystemEntityType.file) {
    throw const BackupException(BackupFailure.pathRejected);
  }
  for (final s in _sidecarSuffixes) {
    if (await FileSystemEntity.type('${file.path}$s', followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw const BackupException(BackupFailure.pathRejected);
    }
  }
}

/// Denetim adım 2–4: bütünlük, yabancı anahtar, sürüm (1–5) ve şema kimliği.
/// [requiredVersion] verilirse sürüm ona eşit olmalı. Sürümü döner.
Future<int> checkBackupContents(SqlReader read, {int? requiredVersion}) async {
  final List<Map<String, Object?>> integrity;
  try {
    integrity = await read('PRAGMA integrity_check');
  } on SqliteException catch (e) {
    throw BackupException(
      e.resultCode == 26 ? BackupFailure.unreadable : BackupFailure.corrupt,
    );
  }
  if (integrity.length != 1 || integrity.single.values.single != 'ok') {
    throw const BackupException(BackupFailure.corrupt);
  }
  final fk = await _guard(() => read('PRAGMA foreign_key_check'));
  if (fk.isNotEmpty) throw const BackupException(BackupFailure.foreignKey);

  final versionRows = await _guard(() => read('PRAGMA user_version'));
  final version = versionRows.single.values.single;
  if (version is! int ||
      version < minBackupVersion ||
      version > maxBackupVersion) {
    throw const BackupException(BackupFailure.unknownVersion);
  }
  if (requiredVersion != null && version != requiredVersion) {
    throw const BackupException(BackupFailure.schemaMismatch);
  }

  // Şema yalnız veri olarak okunur; hiçbir tetikleyici ya da görünüm çalışmaz.
  final master = await _guard(
    () => read('SELECT type, name, tbl_name, sql FROM sqlite_master'),
  );
  final accepted = acceptedSchemaFingerprints[version] ?? const <String>{};
  if (!accepted.contains(schemaFingerprint(master))) {
    throw const BackupException(BackupFailure.schemaMismatch);
  }
  return version;
}

Future<T> _guard<T>(Future<T> Function() body) async {
  try {
    return await body();
  } on SqliteException {
    throw const BackupException(BackupFailure.corrupt);
  }
}

/// Dosyayı yalnız okumak üzere açar (geçiş yok, `query_only`, güvenilmeyen
/// şemada işlev çağrısı yok) ve [body]'ye okuyucu verir.
Future<T> withReadOnlyDatabase<T>(
  File file,
  Future<T> Function(SqlReader read) body,
) async {
  final db = NativeDatabase(
    file,
    enableMigrations: false,
    cachePreparedStatements: false,
    setup: (raw) {
      raw.execute('PRAGMA query_only = ON');
      raw.execute('PRAGMA trusted_schema = OFF');
    },
  );
  try {
    try {
      await db.ensureOpen(const _ReadOnlyUser());
    } on SqliteException catch (e) {
      throw BackupException(
        e.resultCode == 26 ? BackupFailure.unreadable : BackupFailure.corrupt,
      );
    }
    return await body((sql) => db.runSelect(sql, const []));
  } finally {
    await db.close();
  }
}

/// Yol ve içerik denetimi birlikte (Dosya denetimi 1–4).
Future<int> checkBackupFile(File file, {int? requiredVersion}) async {
  await checkBackupPath(file);
  return withReadOnlyDatabase(
    file,
    (read) => checkBackupContents(read, requiredVersion: requiredVersion),
  );
}

class _ReadOnlyUser implements QueryExecutorUser {
  const _ReadOnlyUser();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      Future.value();
}
