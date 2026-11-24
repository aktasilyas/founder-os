#!/usr/bin/env bash
# KURALLAR.md "Denetim" komutlarını çalıştırır. Bulgu varsa 1, yoksa 0 ile çıkar.
# mobile/ klasöründe, Git Bash'te çalıştırılır: bash tool/audit.sh
cd "$(dirname "$0")/.." || exit 2

found=0
# report boru hattının son halkası olarak ana kabukta çalışsın (found değişkeni korunur).
shopt -s lastpipe

# existing DIR...: yalnızca var olan klasörleri yazdırır (henüz oluşmamış katman hata vermesin).
existing() {
  for d in "$@"; do [ -d "$d" ] && printf '%s\n' "$d"; done
}

# report KURAL_ADI: stdin'deki her satırı kuralın adıyla yazdırır; satır varsa bulgu sayar.
report() {
  local name="$1" out
  out="$(cat)"
  if [ -n "$out" ]; then
    while IFS= read -r line; do printf '[%s] %s\n' "$name" "$line"; done <<<"$out"
    found=1
  fi
}

# Kod dosyalarında arama (üretilen l10n dosyaları hariç tutulmaz; yalnızca verilen klasörlerde aranır).
dirs() { mapfile -t _d < <(existing "$@"); }

# §3 Katman: domain
dirs lib/domain
[ ${#_d[@]} -gt 0 ] && grep -rnE "package:(flutter|drift|riverpod|flutter_riverpod|go_router)|dart:(io|ui)|/(data|presentation|app)/" "${_d[@]}" | report "§3 katman: domain yasaklı içe aktarma"

# §3 Katman: data
dirs lib/data
[ ${#_d[@]} -gt 0 ] && grep -rnE "/(presentation|app)/|flutter/material|riverpod" "${_d[@]}" | report "§3 katman: data yasaklı içe aktarma"

# §3 Katman: presentation
dirs lib/presentation
[ ${#_d[@]} -gt 0 ] && grep -rn "/data/" "${_d[@]}" | report "§3 katman: presentation data/ içe aktaramaz"

# §3 ek kural 1: Saat (lib/app içinde DateTime.now() serbest)
dirs lib/domain lib/data
[ ${#_d[@]} -gt 0 ] && grep -rnF "DateTime.now()" "${_d[@]}" | report "§3.1 saat: DateTime.now() yalnızca app/ içinde"

# §3 ek kural 5: olay kaydı değiştirilemez
grep -rnE "update\(.*events|delete\(.*events" lib | report "§3.5 olay kaydı: events üzerinde update/delete"

# §7.2 metinler: widget'ta Türkçe metin sabiti yok
dirs lib/presentation
if [ ${#_d[@]} -gt 0 ]; then
  grep -rnP "Text\(\s*'|Text\(\s*\"" "${_d[@]}" | report "§7.2 metinler: Text() içinde sabit metin"
  grep -rnP "(*UTF)[çğıöşüÇĞİÖŞÜ]" "${_d[@]}" | grep -vP '^[^:]+:\d+:\s*//' | report "§7.2 metinler: presentation içinde Türkçe karakter"
fi

# §7.6 metinler: U+200C yok
grep -rnIF "$(printf '\xe2\x80\x8c')" lib assets | report "§7.6 metinler: U+200C (sıfır genişlikli birleştirmeyen)"

# §9.2 renk: elle renk yok (presentation/theme hariç)
grep -rnE "Color\(0x|\bColors\.|Color\.fromARGB|Color\.fromRGBO" lib --include=*.dart | grep -v "presentation/theme/" | report "§9.2 renk: kodda elle renk"

# §10.2 hareket: süre yalnızca presentation/theme içinde
grep -rn "Duration(milliseconds" lib | grep -v "presentation/theme" | report "§10.2 hareket: Duration(milliseconds) theme dışında"

# §11.5 print( yok
grep -rn "print(" lib | grep -v debugPrint | report "§11.5 hata: print("

# §11.6 boş catch yok
grep -rnP "catch\s*\([^)]*\)\s*\{\s*\}" lib | report "§11.6 hata: boş catch"

# §14.1 ağ: ana manifestte INTERNET izni yok
grep -n "android.permission.INTERNET" android/app/src/main/AndroidManifest.xml | report "§14.1 ağ: ana manifestte INTERNET izni"

if [ "$found" -ne 0 ]; then
  echo "Denetim: BULGU VAR" >&2
  exit 1
fi
echo "Denetim: temiz"
exit 0
