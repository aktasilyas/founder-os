import 'package:drift_flutter/drift_flutter.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/domain/common/clock.dart';

/// Uygulamanın kalıcı veritabanını açar.
AppDatabase openAppDatabase(Clock clock) =>
    AppDatabase(driftDatabase(name: 'founder_os'), clock: clock);
