import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:founder_os/app/app.dart';
import 'package:founder_os/app/platform_agent_bridge.dart';
import 'package:founder_os/app/system_clock.dart';
import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/db/open_database.dart';
import 'package:founder_os/data/evidence/drift_evidence_repository.dart';
import 'package:founder_os/data/experiments/drift_experiment_repository.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/data/team/bridge_settings_store.dart';
import 'package:founder_os/data/team/http_team_gateway.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';

/// Bileşim kökü: saat, veritabanı, depo, ajan köprüsü ve takım köprüsü istemcisi burada provider'lara
/// bağlanır.
Future<Widget> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr');
  const clock = SystemClock();
  final db = openAppDatabase(clock);
  final repo = DriftIdeaRepository(
    db,
    userId: AppDatabase.localUserId,
    clock: clock,
  );
  final briefs = DriftBriefRepository(
    db,
    userId: AppDatabase.localUserId,
    clock: clock,
  );
  final evidence = DriftEvidenceRepository(
    db,
    userId: AppDatabase.localUserId,
    clock: clock,
  );
  final experiments = DriftExperimentRepository(
    db,
    userId: AppDatabase.localUserId,
    clock: clock,
  );
  const settings = SecureBridgeSettingsStore(FlutterSecureStorage());
  final gateway = HttpTeamGateway(http.Client(), settings);
  return ProviderScope(
    overrides: [
      clockProvider.overrideWithValue(clock),
      ideaRepositoryProvider.overrideWithValue(repo),
      briefRepositoryProvider.overrideWithValue(briefs),
      evidenceRepositoryProvider.overrideWithValue(evidence),
      experimentRepositoryProvider.overrideWithValue(experiments),
      agentBridgeProvider.overrideWithValue(PlatformAgentBridge()),
      bridgeSettingsStoreProvider.overrideWithValue(settings),
      teamGatewayProvider.overrideWithValue(gateway),
    ],
    child: const FounderOsApp(),
  );
}
