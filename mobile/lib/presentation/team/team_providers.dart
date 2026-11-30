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

/// Köprü okumaları kendiliğinden yeniden denenmez: Riverpod 3 hata veren
/// sağlayıcıyı varsayılan olarak artan aralıkla yeniden dener ve bu sürede
/// hata yerine yükleniyor gösterir. Hata hemen görünür; yeniden okuma
/// kullanıcının eylemiyle (`ref.invalidate`) olur.
Duration? _noRetry(int retryCount, Object error) => null;

/// Köprünün aktif proje sınırı (`/api/health`); bildirilmezse ya da okunamazsa
/// [defaultActiveProjectLimit].
final activeProjectLimitProvider = FutureProvider.autoDispose<int>((ref) async {
  final limit = await ref.watch(teamGatewayProvider).activeProjectLimit();
  return limit ?? defaultActiveProjectLimit;
}, retry: _noRetry);

/// P1 listesi: P1 sırasıyla (karar, takılan, süren, en sonda kapananlar).
/// Yenilemek için `ref.invalidate` ya da `ref.refresh`; hata `TeamException`
/// olarak kalır.
final projectsProvider = FutureProvider.autoDispose<List<TeamProjectSummary>>((
  ref,
) async {
  final projects = await ref.watch(teamGatewayProvider).listProjects();
  return sortForList(projects);
}, retry: _noRetry);

/// Arşivlenmiş projeler (ARSIV-1). Sıra köprüden geldiği gibidir; telefon
/// yeniden sıralamaz. Yenilemek için `ref.invalidate`.
final archivedProjectsProvider =
    FutureProvider.autoDispose<List<TeamProjectSummary>>(
      (ref) => ref.watch(teamGatewayProvider).listArchivedProjects(),
      retry: _noRetry,
    );
