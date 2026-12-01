/// Ortak metin kuralları (ALPHA-A2'den taşındı; BETA-B1 de kullanır).
library;

/// NUL ve sekme, satır sonu, satır başı dışındaki C0 denetim karakterleri
/// (U+0000–U+001F). SQLite `length()` ilk NUL'da durduğundan NUL'lu metin
/// CHECK kısıtına takılır; Dart doğrulaması aynı kararı önce verir (A2 R2).
/// Kırpılmamış girdiye bakılır: `trim()` kenardaki U+000B ve U+000C'yi
/// sessizce silerdi.
bool hasControlChar(String s) =>
    s.codeUnits.any((u) => u < 0x20 && u != 0x09 && u != 0x0A && u != 0x0D);

/// Kırpılmış metin 1..[max] karakter (Unicode kod noktası) ve denetim
/// karakteri yoksa kırpılmış metin; değilse null.
String? trimmedWithin(String s, int max) {
  if (hasControlChar(s)) return null;
  final t = s.trim();
  final n = t.runes.length;
  return n < 1 || n > max ? null : t;
}
