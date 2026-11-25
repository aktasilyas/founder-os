import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/bridge_settings.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/team/team_providers.dart';

/// Köprü bağlantısının ekranda gösterilen durumu.
enum BridgeLink { notPaired, paired, connected, unreachable, unauthorized }

/// Eşleştirme denemesinin sonucu.
enum PairOutcome { paired, wrongCode, unreachable, notConfigured, unexpected }

const _keep = Object();

class SettingsState {
  const SettingsState({
    this.loaded = false,
    this.address = '',
    this.link = BridgeLink.notPaired,
    this.tried = false,
    this.checkedAt,
    this.busy = false,
  });

  final bool loaded;
  final String address;
  final BridgeLink link;

  /// Durum bir "Bağlantıyı dene" sonucudur ("az önce denendi").
  final bool tried;

  /// Son "Bağlantıyı dene" anı; denenmediyse null.
  final DateTime? checkedAt;
  final bool busy;

  SettingsState copyWith({
    bool? loaded,
    String? address,
    BridgeLink? link,
    bool? tried,
    Object? checkedAt = _keep,
    bool? busy,
  }) => SettingsState(
    loaded: loaded ?? this.loaded,
    address: address ?? this.address,
    link: link ?? this.link,
    tried: tried ?? this.tried,
    checkedAt: checkedAt == _keep ? this.checkedAt : checkedAt as DateTime?,
    busy: busy ?? this.busy,
  );
}

/// Ayarlar ekranının denetleyicisi. Belirteç yalnız depoya yazılır; durumda
/// tutulmaz.
final settingsControllerProvider =
    NotifierProvider<SettingsController, SettingsState>(SettingsController.new);

class SettingsController extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    Future.microtask(_load);
    return const SettingsState();
  }

  BridgeSettingsStore get _store => ref.read(bridgeSettingsStoreProvider);

  Future<void> _load() async {
    final address = await _store.readAddress() ?? '';
    final paired = await _store.read() != null;
    state = state.copyWith(
      loaded: true,
      address: address,
      link: paired ? BridgeLink.paired : BridgeLink.notPaired,
    );
  }

  /// Adresi doğrular ve kaydeder; geçersizse `null` döner, hiçbir şey yazılmaz.
  Future<String?> saveAddress(String input) async {
    final normalized = normalizeBaseUrl(input);
    if (normalized == null) return null;
    final previous = await _store.readAddress();
    await _store.saveAddress(normalized);
    // Eski belirteç yeni bir ana makineye gitmesin.
    if (previous != null && previous != normalized) {
      await _store.clearToken();
      state = state.copyWith(
        address: normalized,
        link: BridgeLink.notPaired,
        tried: false,
        checkedAt: null,
      );
    } else {
      state = state.copyWith(address: normalized);
    }
    return normalized;
  }

  /// Kayıtlı adrese eşleştirir; başarıda belirteci depoya yazar.
  Future<PairOutcome> pair(String code) async {
    final address = await _store.readAddress();
    if (address == null) return PairOutcome.notConfigured;
    try {
      final token = await ref.read(teamGatewayProvider).pair(address, code);
      await _store.saveToken(token);
      state = state.copyWith(
        link: BridgeLink.paired,
        tried: false,
        checkedAt: null,
      );
      return PairOutcome.paired;
    } on TeamException catch (e) {
      return switch (e.failure) {
        Rejected() || Unauthorized() => PairOutcome.wrongCode,
        Unreachable() => PairOutcome.unreachable,
        NotConfigured() => PairOutcome.notConfigured,
        Unexpected() => PairOutcome.unexpected,
      };
    } on Object catch (e) {
      if (kDebugMode) debugPrint('pair: $e');
      return PairOutcome.unexpected;
    }
  }

  /// `/api/health`, sonra belirteçli bir istek. Yalnız kullanıcı dokunuşuyla.
  Future<void> check() async {
    if (state.busy) return;
    state = state.copyWith(busy: true);
    var link = BridgeLink.connected;
    var tried = true;
    try {
      if (await _store.read() == null) {
        link = BridgeLink.notPaired;
        tried = false;
      } else {
        final gateway = ref.read(teamGatewayProvider);
        if (await gateway.health()) {
          await gateway.listProjects();
        } else {
          link = BridgeLink.unreachable;
        }
      }
    } on TeamException catch (e) {
      link = switch (e.failure) {
        Unauthorized() => BridgeLink.unauthorized,
        NotConfigured() => BridgeLink.notPaired,
        _ => BridgeLink.unreachable,
      };
    } on Object catch (e) {
      if (kDebugMode) debugPrint('check: $e');
      link = BridgeLink.unreachable;
    } finally {
      state = state.copyWith(
        link: link,
        tried: tried,
        checkedAt: tried ? ref.read(clockProvider).now() : null,
        busy: false,
      );
    }
  }

  Future<void> unpair() async {
    await _store.clearToken();
    state = state.copyWith(
      link: BridgeLink.notPaired,
      tried: false,
      checkedAt: null,
    );
  }
}
