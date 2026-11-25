/// En çok [max] karakter (Unicode kod noktası); taşarsa sonuna `…` konur ve
/// toplam [max] olur. [max] 1'den küçükse boş döner.
String clipText(String text, int max) {
  if (max < 1) return '';
  final runes = text.runes;
  if (runes.length <= max) return text;
  if (max == 1) return '…';
  return '${String.fromCharCodes(runes.take(max - 1))}…';
}

/// Boşluk dizilerini tek boşluğa indirir ve kenarları kırpar.
String collapseSpaces(String text) =>
    text.replaceAll(RegExp(r'\s+'), ' ').trim();
