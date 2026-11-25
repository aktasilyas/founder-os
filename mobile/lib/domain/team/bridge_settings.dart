/// Telefonda saklanan köprü ayarı. Belirteç `toString`'e girmez.
class BridgeSettings {
  const BridgeSettings({required this.baseUrl, required this.token});

  final String baseUrl;
  final String token;

  @override
  String toString() => 'BridgeSettings(baseUrl: $baseUrl, token: ***)';
}

/// Köprü adresi ve belirteci için kalıcı depo. Belirteç yalnız güvenli depoda
/// durur; gerçeklemesi `data/team/` altındadır.
abstract interface class BridgeSettingsStore {
  /// Adres ya da belirteç yoksa `null`.
  Future<BridgeSettings?> read();

  /// Belirteç olmadan yalnız kayıtlı adres (eşleştirme ve sağlık denetimi için).
  Future<String?> readAddress();

  Future<void> saveAddress(String baseUrl);

  Future<void> saveToken(String token);

  Future<void> clearToken();
}

/// `http`/`https` adresini sade biçime getirir: kenar boşlukları ve sondaki `/`
/// atılır. Şema, ana makine, sorgu, parça ya da kullanıcı bilgisi uygun
/// değilse `null`.
String? normalizeBaseUrl(String input) {
  final text = input.trim();
  if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return null;
  if (uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
  if (uri.hasQuery || uri.hasFragment) return null;
  if (text.endsWith('?') || text.endsWith('#')) return null;
  var path = uri.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  final port = uri.hasPort ? ':${uri.port}' : '';
  final host = uri.host.contains(':') ? '[${uri.host}]' : uri.host;
  return '$scheme://$host$port$path';
}
