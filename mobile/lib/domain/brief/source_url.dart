/// Kaynak linki kuralları (web `isFullHttpUrl` ve `sourceLabel` karşılığı).
///
/// Dart'ın `Uri` ayrıştırıcısı WHATWG `URL` ile aynı değildir (ör. `https://`
/// adresini hatasız ayrıştırır); bu yüzden alan adı `sourceHost` ile ayrıca
/// çıkarılır. Alan adı Unicode kalır, punycode'a çevrilmez (A11).
///
/// Kural: web'in reddettiği bir linki mobil asla kabul etmez; mobil daha sıkı
/// olabilir (bkz. docs/flutter/web-farklari.md).
library;

final _whitespace = RegExp(r'\s');

/// Yetki kısmını bitiren karakterler. Tarayıcı (WHATWG, http/https) `\`
/// karakterini `/` sayar.
final _authorityEnd = RegExp(r'[/?#\\]');

/// WHATWG yasak alan adı karakterleri (C0 denetim, boşluk, `# % / : < > ? @
/// [ \ ] ^ |`, DEL). `%` web'de çözülür; mobil onu da reddeder (daha sıkı).
final _forbiddenHost = RegExp(r'[\x00-\x20#%/:<>?@\[\\\]^|\x7F]');

final _digits = RegExp(r'^[0-9]*$');

const _maxPort = 65535;

/// Kaynak linki: boşluk ve `\` yok, ayrıştırılabilir, şema http(s), alan adı
/// yasak karakter içermez ve nokta içerir, port 0-65535.
/// `javascript:`, `data:`, `https://` ve `https://ornek` reddedilir.
/// A10: alan adında nokta yeterlidir (`https://a.` geçer), web ile aynı.
bool isFullHttpUrl(String value) {
  if (_whitespace.hasMatch(value)) return false;
  // `https://evil.com\@good.com`: tarayıcı evil.com'u açar; etiket
  // yanıltmasın diye ters bölülü link hiç kabul edilmez.
  if (value.contains(r'\')) return false;
  final uri = Uri.tryParse(value);
  if (uri == null) return false;
  if (uri.scheme != 'http' && uri.scheme != 'https') return false;
  final authority = _authority(value);
  if (authority == null) return false;
  final (host, port) = authority;
  // IPv6 ve köşeli parantezli adresler kabul edilmez (web'de de noktasız).
  if (host.isEmpty || _forbiddenHost.hasMatch(host)) return false;
  if (port != null) {
    if (!_digits.hasMatch(port)) return false;
    if (port.isNotEmpty && (int.tryParse(port) ?? _maxPort + 1) > _maxPort) {
      return false;
    }
  }
  return host.contains('.');
}

/// `://` sonrasından ilk `/`, `?`, `#` ya da `\` karakterine kadarki alan adı;
/// `kullanıcı@` ve `:port` atılır, küçük harfe çevrilir. Yoksa ya da boşsa null.
String? sourceHost(String url) {
  final authority = _authority(url);
  if (authority == null) return null;
  final lower = authority.$1.toLowerCase();
  return lower.isEmpty ? null : lower;
}

/// (alan adı, port) — port yoksa null, `:` var ama boşsa ''.
(String, String?)? _authority(String url) {
  final start = url.indexOf('://');
  if (start < 0) return null;
  var authority = url.substring(start + 3);
  final end = authority.indexOf(_authorityEnd);
  if (end >= 0) authority = authority.substring(0, end);
  final at = authority.lastIndexOf('@');
  if (at >= 0) authority = authority.substring(at + 1);
  if (authority.startsWith('[')) {
    // IPv6: köşeli parantez içi alan adıdır, sonrası port.
    final close = authority.indexOf(']');
    if (close < 0) return (authority, null);
    final rest = authority.substring(close + 1);
    return (
      authority.substring(0, close + 1),
      rest.startsWith(':') ? rest.substring(1) : null,
    );
  }
  final colon = authority.indexOf(':');
  return colon < 0
      ? (authority, null)
      : (authority.substring(0, colon), authority.substring(colon + 1));
}

/// Linkin görünen metni: baştaki `www.` atılmış alan adı; yoksa [fallback].
String sourceLabel(String url, {required String fallback}) {
  final host = sourceHost(url);
  if (host == null) return fallback;
  final label = host.startsWith('www.') ? host.substring(4) : host;
  return label.isEmpty ? fallback : label;
}
