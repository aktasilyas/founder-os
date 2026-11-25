const _maxLength = 40;
const _fallback = 'proje';

const _turkish = {
  'ç': 'c',
  'Ç': 'c',
  'ğ': 'g',
  'Ğ': 'g',
  'ı': 'i',
  'İ': 'i',
  'I': 'i',
  'ö': 'o',
  'Ö': 'o',
  'ş': 's',
  'Ş': 's',
  'ü': 'u',
  'Ü': 'u',
};

/// K3-EKRANLAR P2: addan proje kimliği türetir. Küçük harf, Türkçe harfler
/// ASCII karşılığına, harf-rakam dışı her şey tire, baş/son tireler atılır,
/// en çok 40 karakter (kesilince tire ile bitmez); boşsa `proje`.
String projectSlug(String name) {
  final buffer = StringBuffer();
  for (final rune in name.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_turkish[ch] ?? ch.toLowerCase());
  }
  var slug = buffer.toString().replaceAll(RegExp('[^a-z0-9]+'), '-');
  slug = _trimDashes(slug);
  if (slug.length > _maxLength) {
    slug = _trimDashes(slug.substring(0, _maxLength));
  }
  return slug.isEmpty ? _fallback : slug;
}

String _trimDashes(String s) => s.replaceAll(RegExp(r'^-+|-+$'), '');
