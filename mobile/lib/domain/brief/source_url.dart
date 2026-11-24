/// Kaynak linki kuralları (web `isFullHttpUrl` ve `sourceLabel` karşılığı).
///
/// Dart'ın `Uri` ayrıştırıcısı WHATWG `URL` ile aynı değildir (ör. `https://`
/// adresini hatasız ayrıştırır); bu yüzden alan adı `sourceHost` ile ayrıca
/// çıkarılır. Alan adı Unicode kalır, punycode'a çevrilmez (A11).
library;

final _whitespace = RegExp(r'\s');

/// Kaynak linki: boşluk yok, ayrıştırılabilir, şema http(s), alan adında nokta
/// var. `javascript:`, `data:`, `https://` ve `https://ornek` reddedilir.
/// A10: alan adında nokta yeterlidir (`https://a.` geçer), web ile aynı.
bool isFullHttpUrl(String value) {
  if (_whitespace.hasMatch(value)) return false;
  final uri = Uri.tryParse(value);
  if (uri == null) return false;
  if (uri.scheme != 'http' && uri.scheme != 'https') return false;
  return sourceHost(value)?.contains('.') ?? false;
}

/// `://` sonrasından ilk `/`, `?` ya da `#` karakterine kadarki alan adı;
/// `kullanıcı@` ve `:port` atılır, küçük harfe çevrilir. Yoksa ya da boşsa null.
String? sourceHost(String url) {
  final start = url.indexOf('://');
  if (start < 0) return null;
  var authority = url.substring(start + 3);
  final end = authority.indexOf(RegExp('[/?#]'));
  if (end >= 0) authority = authority.substring(0, end);
  final at = authority.lastIndexOf('@');
  if (at >= 0) authority = authority.substring(at + 1);
  final String host;
  if (authority.startsWith('[')) {
    // IPv6: köşeli parantez içi alan adıdır, sonrası port.
    final close = authority.indexOf(']');
    host = close < 0 ? authority : authority.substring(0, close + 1);
  } else {
    final colon = authority.indexOf(':');
    host = colon < 0 ? authority : authority.substring(0, colon);
  }
  final lower = host.toLowerCase();
  return lower.isEmpty ? null : lower;
}

/// Linkin görünen metni: baştaki `www.` atılmış alan adı; yoksa [fallback].
String sourceLabel(String url, {required String fallback}) {
  final host = sourceHost(url);
  if (host == null) return fallback;
  final label = host.startsWith('www.') ? host.substring(4) : host;
  return label.isEmpty ? fallback : label;
}
