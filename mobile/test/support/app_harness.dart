import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/app.dart';
import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/evidence/drift_evidence_repository.dart';
import 'package:founder_os/data/experiments/drift_experiment_repository.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/domain/evidence/evidence_repository.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/team/team_providers.dart';

import 'fake_agent_bridge.dart';
import 'fake_team.dart';
import 'fixed_clock.dart';
import 'test_database.dart';

/// Test için bellek içi veritabanı, depolar, sahte ajan köprüsü ve sabit saat.
class AppHarness {
  AppHarness(DateTime start, {String Function()? newId})
    : clock = FixedClock(start) {
    db = memoryDatabase(clock);
    repo = DriftIdeaRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
      newId: newId,
    );
    evidence = DriftEvidenceRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
    );
    experiments = DriftExperimentRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
    );
    briefs = DriftBriefRepository(
      db,
      userId: AppDatabase.localUserId,
      clock: clock,
    );
  }

  final FixedClock clock;
  late final AppDatabase db;
  late final DriftIdeaRepository repo;
  late final DriftBriefRepository briefs;
  late final DriftEvidenceRepository evidence;
  late final DriftExperimentRepository experiments;
  final FakeAgentBridge bridge = FakeAgentBridge();
  final FakeTeamGateway team = FakeTeamGateway();
  final MemorySettingsStore settings = MemorySettingsStore();

  /// Uygulamanın tamamını 390 × 844 (piksel oranı 2) ekranda çizer.
  /// [evidenceRepo] verilirse veritabanı kanıt deposunun yerine geçer
  /// (yükleniyor ve hata hâlleri için).
  /// [experimentRepo] aynı işi deney deposu için yapar.
  Future<void> pump(
    WidgetTester t, {
    double topInset = 0,
    EvidenceRepository? evidenceRepo,
    ExperimentRepository? experimentRepo,
  }) async {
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
          briefRepositoryProvider.overrideWithValue(briefs),
          evidenceRepositoryProvider.overrideWithValue(
            evidenceRepo ?? evidence,
          ),
          experimentRepositoryProvider.overrideWithValue(
            experimentRepo ?? experiments,
          ),
          agentBridgeProvider.overrideWithValue(bridge),
          teamGatewayProvider.overrideWithValue(team),
          bridgeSettingsStoreProvider.overrideWithValue(settings),
        ],
        child: const FounderOsApp(),
      ),
    );
    await t.pumpAndSettle();
  }

  /// Ağacı söker (akışlar kapanır), sonra veritabanını kapatır.
  Future<void> dispose(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await bridge.dispose();
    await db.close();
  }
}
