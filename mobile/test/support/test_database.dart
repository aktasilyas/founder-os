import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/domain/common/clock.dart';

/// Bellekte, her testte yeni bir veritabanı.
AppDatabase memoryDatabase(Clock clock) => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
  clock: clock,
);
