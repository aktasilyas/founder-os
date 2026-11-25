import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:founder_os/domain/team/bridge_settings.dart';

/// Köprü adresi ve belirteci Android Keystore destekli güvenli depoda tutar.
class SecureBridgeSettingsStore implements BridgeSettingsStore {
  const SecureBridgeSettingsStore(this._storage);

  static const _addressKey = 'bridge.address';
  static const _tokenKey = 'bridge.token';

  final FlutterSecureStorage _storage;

  @override
  Future<BridgeSettings?> read() async {
    final address = await readAddress();
    final token = await _storage.read(key: _tokenKey);
    if (address == null || token == null || token.isEmpty) return null;
    return BridgeSettings(baseUrl: address, token: token);
  }

  @override
  Future<String?> readAddress() async {
    final address = await _storage.read(key: _addressKey);
    return address == null || address.isEmpty ? null : address;
  }

  @override
  Future<void> saveAddress(String baseUrl) =>
      _storage.write(key: _addressKey, value: baseUrl);

  @override
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clearToken() => _storage.delete(key: _tokenKey);
}
