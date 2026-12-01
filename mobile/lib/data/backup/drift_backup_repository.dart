import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:founder_os/data/backup/backup_checker.dart';
import 'package:founder_os/data/backup/backup_file_ops.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/domain/backup/backup_repository.dart';
import 'package:founder_os/domain/common/clock.dart';

/// Akışın adımları; test her adımdan hemen sonra hata ya da kesinti verdirir.
enum BackupStep {
  workDirCreated,
  fileWritten,
  checked,
  migrated,
  rechecked,
  eventWritten,
  closed,
  published,
}

typedef BackupStepHook = Future<void> Function(BackupStep step);

/// Geri yüklenen kopyayı açan yürütücü (test geçişte hata verdirir).
typedef CopyExecutorFactory = QueryExecutor Function(File file);

/// YEDEK-T1 R3: yedek ve yeni dosyaya geri yükleme.
///
/// Her çağrı kökte `createTemp` ile kendi çalışma klasörünü açar; veritabanı
/// dosyası baştan son adıyla ([databaseName]) yazılır, bütün denetimler
/// bitince boş işaret ([markerName]) dışlayıcı açılır. İşaret taşımayan klasör
/// yarımdır. Silme, taşıma ve kopyalama yoktur; ret, hata ya da kesintide
/// klasör olduğu gibi kalır.
final class DriftBackupRepository implements BackupRepository {
  DriftBackupRepository({
    required this._live,
    required this._root,
    required this._clock,
    this._ops = const IoBackupFileOps(),
    this._onStep,
    CopyExecutorFactory? openCopy,
  }) : _openCopy = openCopy ?? NativeDatabase.new;

  static const databaseName = 'founder_os.sqlite';
  static const markerName = 'TAMAM';

  final AppDatabase _live;
  final String _root;
  final Clock _clock;
  final BackupFileOps _ops;
  final BackupStepHook? _onStep;
  final CopyExecutorFactory _openCopy;

  @override
  Future<String> exportBackup() => _contain(() async {
    final work = await _openWorkDir();
    final target = _child(work, databaseName);

    // VACUUM INTO boş dosyaya ve bağın gösterdiği dosyaya yazabilir: hedef ad
    // hiçbir türde (bağ izlenmeden) var olmamalı. Denetim ile yazım arasındaki
    // pencerede özel köke başka sürecin yazması bu dilimde dışlanamaz; kökün
    // özel dizin olması ön koşuldur.
    if (await FileSystemEntity.type(target.path, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw const BackupException(BackupFailure.publishFailed);
    }
    await _as(
      BackupFailure.publishFailed,
      () => _ops.vacuumInto(_live, target),
    );
    await _step(BackupStep.fileWritten);
    try {
      await checkBackupPath(target);
    } on BackupException {
      throw const BackupException(BackupFailure.publishFailed);
    }

    await checkBackupFile(target);
    await _expectOnly(work, const {databaseName});
    await _step(BackupStep.checked);

    await _publish(work);

    // Yayımdan sonra: olay yazılamazsa dosya ve işaret kalır, başarı dönmez.
    await _as(
      BackupFailure.eventWriteFailed,
      () => _live.into(_live.events).insert(_event('backup.exported')),
    );
    await _step(BackupStep.eventWritten);
    return target.path;
  });

  @override
  Future<String> restoreToNewFile(String sourcePath) => _contain(() async {
    final source = File(sourcePath);
    // Kaynağın yol denetimi kopyadan önce; kopyada yinelenir.
    await checkBackupPath(source);
    await _rejectHalfWorkDir(source);
    final work = await _openWorkDir();
    final target = _child(work, databaseName);

    await _as(BackupFailure.publishFailed, () => _ops.createExclusive(target));
    await _as(BackupFailure.unreadable, () => _ops.writeFrom(source, target));
    await _step(BackupStep.fileWritten);

    // Bütün denetimler kopyada; kaynak bir daha okunmaz.
    await checkBackupFile(target);
    await _expectOnly(work, const {databaseName});
    await _step(BackupStep.checked);

    final db = AppDatabase(_openCopy(target), clock: _clock);
    try {
      await _as(
        BackupFailure.schemaMismatch,
        () => db.customSelect('SELECT 1').get(),
      );
      await _step(BackupStep.migrated);

      await checkBackupContents(
        (sql) async =>
            (await db.customSelect(sql).get()).map((r) => r.data).toList(),
        requiredVersion: maxBackupVersion,
      );
      await _step(BackupStep.rechecked);

      await _as(
        BackupFailure.eventWriteFailed,
        () => db.into(db.events).insert(_event('backup.imported')),
      );
      await _step(BackupStep.eventWritten);
    } finally {
      await db.close();
    }
    await checkBackupPath(target);
    await _expectOnly(work, const {databaseName});
    await _step(BackupStep.closed);

    await _publish(work);
    return target.path;
  });

  EventsCompanion _event(String type) => EventsCompanion.insert(
    ownerId: AppDatabase.localUserId,
    actor: 'user',
    type: type,
    createdAt: _clock.now(),
  );

  /// Kaynak kökün altındaki işaretsiz (yarım) bir çalışma klasöründeyse ret.
  /// İşaret bütünlük kanıtı değildir: işaretli klasördeki kaynak da her zaman
  /// tam denetimden geçer.
  Future<void> _rejectHalfWorkDir(File source) async {
    final String parent;
    final String root;
    try {
      parent = await source.parent.resolveSymbolicLinks();
      root = await Directory(_root).resolveSymbolicLinks();
    } on FileSystemException {
      throw const BackupException(BackupFailure.pathRejected);
    }
    if (_samePath(Directory(parent).parent.path, root) &&
        await FileSystemEntity.type(
              _child(Directory(parent), markerName).path,
              followLinks: false,
            ) !=
            FileSystemEntityType.file) {
      throw const BackupException(BackupFailure.pathRejected);
    }
  }

  static bool _samePath(String a, String b) =>
      Platform.isWindows ? a.toLowerCase() == b.toLowerCase() : a == b;

  Future<Directory> _openWorkDir() async {
    if (await FileSystemEntity.type(_root, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const BackupException(BackupFailure.pathRejected);
    }
    final work = await _as(
      BackupFailure.publishFailed,
      () => _ops.createWorkDir(Directory(_root)),
    );
    await _step(BackupStep.workDirCreated);
    return work;
  }

  Future<void> _publish(Directory work) async {
    await _as(
      BackupFailure.publishFailed,
      () => _ops.createExclusive(_child(work, markerName)),
    );
    await _step(BackupStep.published);
  }

  /// Çalışma klasöründe yalnız beklenen adlar var (yan dosya ya da yabancı
  /// dosya yok).
  Future<void> _expectOnly(Directory work, Set<String> names) async {
    final found = await _as(
      BackupFailure.publishFailed,
      () => work
          .list(followLinks: false)
          .map((e) => e.path.substring(work.path.length + 1))
          .toSet(),
    );
    if (found.length != names.length || !found.containsAll(names)) {
      throw const BackupException(BackupFailure.publishFailed);
    }
  }

  File _child(Directory dir, String name) =>
      File('${dir.path}${Platform.pathSeparator}$name');

  Future<void> _step(BackupStep step) async => _onStep?.call(step);

  /// Ret türü taşımayan hatayı [failure]'a çevirir; ret metni yol taşımaz.
  static Future<T> _as<T>(
    BackupFailure failure,
    Future<T> Function() body,
  ) async {
    try {
      return await body();
    } on BackupException {
      rethrow;
    } on Exception {
      throw BackupException(failure);
    }
  }

  /// Son çember: dışarı yalnız [BackupException] çıkar (Y13). `Error`
  /// (testteki kesinti dahil) olduğu gibi geçer.
  static Future<T> _contain<T>(Future<T> Function() body) =>
      _as(BackupFailure.publishFailed, body);
}
