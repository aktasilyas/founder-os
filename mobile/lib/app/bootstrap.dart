import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/app/app.dart';
import 'package:founder_os/app/platform_agent_bridge.dart';
import 'package:founder_os/app/system_clock.dart';
import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/db/open_database.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Bileşim kökü: saat, veritabanı, depo ve ajan köprüsü burada provider'lara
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
  return ProviderScope(
    overrides: [
      clockProvider.overrideWithValue(clock),
      ideaRepositoryProvider.overrideWithValue(repo),
      briefRepositoryProvider.overrideWithValue(briefs),
      agentBridgeProvider.overrideWithValue(PlatformAgentBridge()),
    ],
    child: const FounderOsApp(),
  );
}
