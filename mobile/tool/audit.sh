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

# report KURAL_ADI komut...: komutu çalıştırır, çıktısındaki her satırı kuralın adıyla
# yazdırır; satır varsa bulgu sayar. Komut 2 ile (hata) çıkarsa betik "denetim komutu
# hata verdi" yazıp 1 ile çıkar; bozuk bir desen sessizce "temiz" sayılmaz.
report() {
  local name="$1" out rc
  shift
  out="$("$@")"
  rc=$?
  if [ "$rc" -ge 2 ]; then
    echo "denetim komutu hata verdi: $name" >&2
    exit 1
  fi
  if [ -n "$out" ]; then
    while IFS= read -r line; do printf '[%s] %s\n' "$name" "$line"; done <<<"$out"
    found=1
  fi
}

# Süzgeçli denetimler: ilk grep 2 ile çıkarsa 2 döner (report yakalar); süzgeç
# grep'inin 1'i ("satır kalmadı") hata değildir.
filtered() {
  local filter="$1" out rc
  shift
  out="$(grep "$@")"
  rc=$?
  [ "$rc" -ge 2 ] && return 2
  [ -n "$out" ] && printf '%s\n' "$out" | grep -vP "$filter"
  return 0
}

# Kod dosyalarında arama (üretilen l10n dosyaları hariç tutulmaz; yalnızca verilen klasörlerde aranır).
dirs() { mapfile -t _d < <(existing "$@"); }

# §3 Katman: domain
dirs lib/domain
[ ${#_d[@]} -gt 0 ] && report "§3 katman: domain yasaklı içe aktarma" grep -rnE "package:(flutter|drift|riverpod|flutter_riverpod|go_router)|dart:(io|ui)|/(data|presentation|app)/" "${_d[@]}"

# §3 Katman: data
dirs lib/data
[ ${#_d[@]} -gt 0 ] && report "§3 katman: data yasaklı içe aktarma" grep -rnE "/(presentation|app)/|flutter/material|riverpod" "${_d[@]}"

# §3 Katman: presentation
dirs lib/presentation
[ ${#_d[@]} -gt 0 ] && report "§3 katman: presentation data/ içe aktaramaz" grep -rn "/data/" "${_d[@]}"

# §3 ek kural 1: Saat (lib/app içinde DateTime.now() serbest)
dirs lib/domain lib/data
[ ${#_d[@]} -gt 0 ] && report "§3.1 saat: DateTime.now() yalnızca app/ içinde" grep -rnF "DateTime.now()" "${_d[@]}"

# §3 ek kural 5: olay kaydı değiştirilemez
report "§3.5 olay kaydı: events üzerinde update/delete" grep -rnE "update\(.*events|delete\(.*events" lib

# §7.2 metinler: widget'ta Türkçe metin sabiti yok
dirs lib/presentation
if [ ${#_d[@]} -gt 0 ]; then
  report "§7.2 metinler: Text() içinde sabit metin" grep -rnP "Text\(\s*'|Text\(\s*\"" "${_d[@]}"
  report "§7.2 metinler: presentation içinde Türkçe karakter" filtered '^[^:]+:\d+:\s*//' -rnP "(*UTF)[çğıöşüÇĞİÖŞÜ]" "${_d[@]}"
fi

# §7.6 metinler: U+200C yok
report "§7.6 metinler: U+200C (sıfır genişlikli birleştirmeyen)" grep -rnIF "$(printf '\xe2\x80\x8c')" lib assets

# §9.2 renk: elle renk yok (presentation/theme hariç)
report "§9.2 renk: kodda elle renk" filtered "presentation/theme/" -rnE "Color\(0x|(^|[^A-Za-z_])Colors\.|CupertinoColors\.|Color\.fromARGB|Color\.fromRGBO" lib --include=*.dart

# §10.2 hareket: süre yalnızca presentation/theme içinde
report "§10.2 hareket: Duration(milliseconds) theme dışında" filtered "presentation/theme" -rn "Duration(milliseconds" lib

# §11.5 print( yok
report "§11.5 hata: print(" filtered "debugPrint" -rn "print(" lib

# §11.6 boş catch yok
report "§11.6 hata: boş catch" grep -rnP "catch\s*\([^)]*\)\s*\{\s*\}" lib

# §15.1 ağ: adres koda yazılmaz (l10n hariç; yorum satırları hariç)
report "§15.1 ağ: kodda sabit adres" filtered '^lib/l10n/|^[^:]+:\d+:\s*//' -rnE "https?://" lib --include=*.dart

if [ "$found" -ne 0 ]; then
  echo "Denetim: BULGU VAR" >&2
  exit 1
fi
echo "Denetim: temiz"
exit 0
