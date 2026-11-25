import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/bridge_settings.dart';
import 'package:founder_os/domain/team/team_gateway.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Köprü kapısı; gerçeklemesi `app/bootstrap.dart` içinde bağlanır.
final teamGatewayProvider = Provider<TeamGateway>(
  (ref) => throw UnimplementedError('teamGatewayProvider override edilmedi'),
);

/// Köprü adresi ve belirteci deposu; gerçeklemesi `app/bootstrap.dart` içinde.
final bridgeSettingsStoreProvider = Provider<BridgeSettingsStore>(
  (ref) =>
      throw UnimplementedError('bridgeSettingsStoreProvider override edilmedi'),
);

/// P1 listesi: P1 sırasıyla (karar, takılan, süren, en sonda kapananlar).
/// Yenilemek için `ref.invalidate` ya da `ref.refresh`; hata `TeamException`
/// olarak kalır.
final projectsProvider = FutureProvider.autoDispose<List<TeamProjectSummary>>((
  ref,
) async {
  final projects = await ref.watch(teamGatewayProvider).listProjects();
  return sortForList(projects);
});
