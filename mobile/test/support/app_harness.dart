import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/app.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';

import 'fixed_clock.dart';
import 'test_database.dart';

/// Test için bellek içi veritabanı, depo ve sabit saat.
class AppHarness {
  AppHarness(DateTime start) : clock = FixedClock(start) {
    db = memoryDatabase(clock);
    repo = DriftIdeaRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
    );
  }

  final FixedClock clock;
  late final AppDatabase db;
  late final DriftIdeaRepository repo;

  /// Uygulamanın tamamını 390 × 844 (piksel oranı 2) ekranda çizer.
  Future<void> pump(WidgetTester t, {double topInset = 0}) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    t.view.padding = FakeViewPadding(top: topInset * 2);
    t.view.viewPadding = FakeViewPadding(top: topInset * 2);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(clock),
          ideaRepositoryProvider.overrideWithValue(repo),
        ],
        child: const FounderOsApp(),
      ),
    );
    await t.pumpAndSettle();
  }

  /// Ağacı söker (akışlar kapanır), sonra veritabanını kapatır.
  Future<void> dispose(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await db.close();
  }
}
