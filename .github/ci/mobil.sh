#!/usr/bin/env bash
# Mobil (mobile/) için CI komutlarının tek kaynağı (GP-03, issue #252).
#
# Kullanım: mobil.sh <genel|altin> <sonuç-klasörü>
#          mobil.sh apk
#   genel  Linux koşucusu (ci-mobil): Flutter kurulumu, kilitli bağımlılık,
#          biçim, analiz ve test/goldens/ DIŞINDAKİ bütün testler.
#   altin  Windows koşucusu, Git Bash (ci-mobil-altin): Flutter kurulumu,
#          kilitli bağımlılık ve yalnız test/goldens/ altındaki testler.
#   Seçim yolla yapılır ve iki kip birbirinin tümleyenidir: test/ altındaki
#   her *_test.dart dosyası tam olarak bir kipe düşer.
#   apk    Linux koşucusu (ci-mobil-apk; GP-04a, issue #266): Flutter kurulumu,
#          kilitli bağımlılık ve `flutter build apk --debug`. Biçim, analiz ve
#          test bu kipte koşmaz; test sayılmaz, sonuç klasörü yoktur. APK
#          yüklenmez; yalnız SHA-256'sı, boyutu ve araç sürümleri iş özetine
#          yazılır. Koşucunun hazır Android SDK'sı ve JDK 17'si kullanılır;
#          betik SDK, NDK ya da JDK kurmaz.
#
# genel ve altin kiplerinde sonuç klasörü koşudan önce yoktur ya da boştur;
# içine yalnız bu koşunun JSON raporu yazılır (package:test JSON biçimi).
#
# Biçim, analiz ve test bir öncekisi düşse de koşar; betik sonda, herhangi
# biri düştüyse kırmızı çıkar.
#
# Önbellek yoktur (bekçi K3): Flutter arşivi ve pub önbelleği her koşuda
# RUNNER_TEMP altına sıfırdan iner.
set -euo pipefail

kullanim() {
  echo "kullanım: mobil.sh <genel|altin> <sonuç-klasörü> | mobil.sh apk" >&2
  exit 2
}
[ "$#" -ge 1 ] || kullanim
kip="$1"
sonuc_klasoru="${2:-}"
case "$kip" in
  genel) [ "$#" -eq 2 ] || kullanim; rapor_adi='mobil-test.json' ;;
  altin) [ "$#" -eq 2 ] || kullanim; rapor_adi='mobil-altin-test.json' ;;
  apk) [ "$#" -eq 1 ] || kullanim; rapor_adi='' ;;
  *) echo "::error::Bilinmeyen kip: $kip"; exit 2 ;;
esac

# Sürümün tek kaynağı burasıdır (mobile/AGENTS.md: Flutter 3.47.7, Dart 3.13.5).
# Kaynak: resmî Flutter sürüm arşivi (releases_linux.json ve releases_windows.json,
# 2 Aralık 2026'da okundu). Etiket 3.47.7 = commit abaf9c52… (flutter/flutter).
FLUTTER_SURUM='3.47.7'
DART_SURUM='3.13.5'
FLUTTER_COMMIT='abaf9c523780a608bd46686fd5e53740a07077f8'
ARSIV_KOKU='https://storage.googleapis.com/flutter_infra_release/releases'

windows=false
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) windows=true ;;
esac
if $windows; then
  FLUTTER_ARSIV="$ARSIV_KOKU/stable/windows/flutter_windows_${FLUTTER_SURUM}-stable.zip"
  FLUTTER_SHA256='c2c875da25a1a1448d18ee4e8f398b2f6fce888b4775d8f9130538e16d826cb4'
  arsiv_uzanti='zip'
else
  FLUTTER_ARSIV="$ARSIV_KOKU/stable/linux/flutter_linux_${FLUTTER_SURUM}-stable.tar.xz"
  FLUTTER_SHA256='af7455f540df951184c7953fbe3cf884766e7541dacf8571f9f582db03dd6230'
  arsiv_uzanti='tar.xz'
fi

# Windows'ta Dart'a ve Windows araçlarına verilen yollar yerel biçimde olmalı.
yerel_yol() {
  if $windows; then cygpath -w "$1"; else printf '%s' "$1"; fi
}

depo_koku="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
gecici="${RUNNER_TEMP:-$(mktemp -d)}"
if $windows; then gecici="$(cygpath -u "$gecici")"; fi

hata() { echo "::error::$*"; }
grup() { echo "::group::$*"; }
grup_son() { echo "::endgroup::"; }

# Sonuç klasörü koşudan önce yoktur ya da boştur; yalnız bu koşunun raporu sayılır.
if [ "$kip" != 'apk' ]; then
  if $windows; then sonuc_klasoru="$(cygpath -u "$sonuc_klasoru")"; fi
  if [ -e "$sonuc_klasoru" ]; then
    if [ -n "$(ls -A "$sonuc_klasoru")" ]; then
      hata "Sonuç klasörü boş değil: $sonuc_klasoru"
      exit 1
    fi
  else
    mkdir -p "$sonuc_klasoru"
  fi
  sonuc_klasoru="$(cd "$sonuc_klasoru" && pwd)"
fi

export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true
pub_cache="$gecici/pub-cache-$$"
rm -rf "$pub_cache"
mkdir -p "$pub_cache"
PUB_CACHE="$(yerel_yol "$pub_cache")"
export PUB_CACHE

# --- Flutter kurulumu -------------------------------------------------------
grup "Flutter kurulumu ($FLUTTER_SURUM, $arsiv_uzanti)"
kurulum="$gecici/flutter-sdk-$$"
arsiv="$gecici/flutter-$$.$arsiv_uzanti"
rm -rf "$kurulum" "$arsiv"
mkdir -p "$kurulum"
curl --fail --silent --show-error --location --retry 3 --output "$arsiv" "$FLUTTER_ARSIV"
echo "${FLUTTER_SHA256}  ${arsiv}" | sha256sum --check --strict -
if $windows; then
  # Windows'un kendi tar'ı (bsdtar) zip açar; Git Bash'in GNU tar'ı açmaz.
  "$(cygpath -u "$SYSTEMROOT")/System32/tar.exe" -xf "$(yerel_yol "$arsiv")" -C "$(yerel_yol "$kurulum")"
else
  # --no-same-owner: yönetici kullanıcıyla koşan bulut oturumunda arşivdeki
  # dosya sahibi korunmaz; yoksa git, SDK deposunu "dubious ownership" diye reddeder.
  tar --no-same-owner -xJf "$arsiv" -C "$kurulum"
fi
rm -f "$arsiv"
export PATH="$kurulum/flutter/bin:$PATH"

# Arşivdeki git deposunun commit'i etiket commit'iyle aynı olmalı.
arsiv_commit="$(git -C "$kurulum/flutter" rev-parse HEAD)"
if [ "$arsiv_commit" != "$FLUTTER_COMMIT" ]; then
  hata "Flutter commit'i beklenen değil: $arsiv_commit (beklenen $FLUTTER_COMMIT)"
  exit 1
fi

# İlk çalıştırmanın karşılama metni JSON'u bozmasın diye önce düz sürüm.
flutter --disable-analytics >/dev/null 2>&1 || true
flutter --version
surum_json="$(flutter --version --machine)"
# JSON'u Python'suz denetle (Windows koşucusunda python3 adı güvenilir değil).
surum_hatasi=0
nokta() { printf '%s' "$1" | sed 's/\./\\./g'; }
for beklenen in "\"frameworkVersion\": *\"$(nokta "$FLUTTER_SURUM")\"" \
                "\"frameworkRevision\": *\"$FLUTTER_COMMIT\"" \
                "\"dartSdkVersion\": *\"$(nokta "$DART_SURUM")[ \"]"; do
  if ! printf '%s' "$surum_json" | grep -qE -- "$beklenen"; then
    hata "Flutter sürümü uyuşmuyor: '$beklenen' yok"
    surum_hatasi=1
  fi
done
if [ "$surum_hatasi" -ne 0 ]; then
  printf '%s\n' "$surum_json"
  exit 1
fi
grup_son

cd "$depo_koku/mobile"

# --- apk kipi: debug APK derlemesi (GP-04a) ----------------------------------
if [ "$kip" = 'apk' ]; then
  if $windows; then
    hata "apk kipi yalnız Linux koşucusunda koşar."
    exit 1
  fi

  # JDK: depodaki Android ayarı Java 17 ister (app/build.gradle.kts). Koşucunun
  # varsayılan JDK'sı farklı olabilir (ubuntu-26.04'te 25); imajda hazır
  # bulunan 17 seçilir. Kurulum yapılmaz: yoksa kırmızı.
  grup 'JDK seçimi (koşucudaki hazır JDK 17)'
  jdk17="${JAVA_HOME_17_X64:-}"
  if [ -z "$jdk17" ] || [ ! -x "$jdk17/bin/java" ]; then
    hata "Koşucuda hazır JDK 17 yok (JAVA_HOME_17_X64='$jdk17'). Betik JDK kurmaz."
    exit 1
  fi
  export JAVA_HOME="$jdk17"
  export PATH="$JAVA_HOME/bin:$PATH"
  java -version 2>&1
  grup_son

  # Teşhis: koşucudaki hazır Android parçaları. Betik bunları kurmaz.
  grup 'Koşucudaki Android SDK envanteri (teşhis)'
  android_kok="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  if [ -z "$android_kok" ] || [ ! -d "$android_kok" ]; then
    hata "Koşucuda Android SDK yok (ANDROID_HOME boş). Betik SDK kurmaz."
    exit 1
  fi
  echo "ANDROID_HOME: $android_kok"
  for parca in platforms build-tools ndk cmdline-tools; do
    echo "$parca: $(ls -1 "$android_kok/$parca" 2>/dev/null | tr '\n' ' ')"
  done
  grup_son

  grup 'flutter doctor -v (teşhis)'
  flutter doctor -v || true
  grup_son

  grup 'Kilitli bağımlılık (pub get --enforce-lockfile)'
  flutter pub get --enforce-lockfile
  grup_son

  grup 'Debug APK derlemesi (flutter build apk --debug)'
  if ! flutter build apk --debug; then
    grup_son
    hata "Düşen adım: apk derlemesi"
    exit 1
  fi
  grup_son

  apk_yolu='build/app/outputs/flutter-apk/app-debug.apk'
  if [ ! -f "$apk_yolu" ]; then
    hata "Derleme yeşil ama APK yok: mobile/$apk_yolu"
    exit 1
  fi
  apk_sha256="$(sha256sum "$apk_yolu" | cut -d' ' -f1)"
  apk_boyut="$(stat -c %s "$apk_yolu")"

  # Sürümler: Gradle ve derlemeyi koşturan JVM, Flutter'ın derlemede ürettiği
  # sarmalayıcıdan okunur (gradlew depoda izlenmez). AGP ve Kotlin eklentisi
  # settings.gradle.kts'teki kesin beyandır.
  grup 'Araç sürümleri'
  gradle_cikti="$(cd android && ./gradlew --version 2>&1)" || {
    printf '%s\n' "$gradle_cikti"
    hata "gradlew --version düştü."
    exit 1
  }
  printf '%s\n' "$gradle_cikti"
  gradle_surum="$(printf '%s\n' "$gradle_cikti" | sed -n 's/^Gradle \([^ ]*\).*/\1/p' | head -n1)"
  gradle_jvm="$(printf '%s\n' "$gradle_cikti" | sed -n -E 's/^(Daemon JVM|Launcher JVM|JVM): *//p' | head -n1)"
  agp_beyan="$(sed -n 's/.*id("com\.android\.application") version "\([^"]*\)".*/\1/p' android/settings.gradle.kts)"
  kotlin_beyan="$(sed -n 's/.*id("org\.jetbrains\.kotlin\.android") version "\([^"]*\)".*/\1/p' android/settings.gradle.kts)"
  jdk_surum="$(java -version 2>&1 | head -n1)"
  grup_son

  # Özet hem iş özetine hem günlüğe yazılır (günlükten de okunabilsin).
  ozet="${GITHUB_STEP_SUMMARY:-/dev/null}"
  {
    echo "## ci-mobil-apk"
    echo ""
    echo "| Alan | Değer |"
    echo "|---|---|"
    echo "| HEAD SHA | \`${HEAD_SHA:--}\` |"
    echo "| Taban SHA | \`${TABAN_SHA:--}\` |"
    echo "| Koşulan commit (birleşim ref'i) | \`${BIRLESIM_SHA:--}\` |"
    echo "| APK | \`mobile/$apk_yolu\` (yüklenmez) |"
    echo "| APK SHA-256 | \`$apk_sha256\` |"
    echo "| APK boyutu (bayt) | $apk_boyut |"
    echo "| Flutter | $FLUTTER_SURUM (\`$FLUTTER_COMMIT\`), Dart $DART_SURUM |"
    echo "| Gradle | ${gradle_surum:-okunamadı} (JVM: ${gradle_jvm:-okunamadı}) |"
    echo "| AGP (beyan) | ${agp_beyan:-okunamadı} |"
    echo "| Kotlin Android eklentisi (beyan) | ${kotlin_beyan:-okunamadı} |"
    echo "| JDK (JAVA_HOME) | $jdk_surum |"
  } | tee -a "$ozet"
  echo "APK: mobile/$apk_yolu, SHA-256 $apk_sha256, $apk_boyut bayt"
  echo "Kip 'apk' yeşil."
  exit 0
fi

# --- Test seçimi (yolla; iki kip birbirinin tümleyeni) -----------------------
ALTIN_KLASORU='test/goldens'
mapfile -t tum_testler < <(find test -type f -name '*_test.dart' | LC_ALL=C sort)
genel_testler=()
altin_testler=()
for t in "${tum_testler[@]}"; do
  case "$t" in
    "$ALTIN_KLASORU"/*) altin_testler+=("$t") ;;
    *) genel_testler+=("$t") ;;
  esac
done
echo "Test dosyaları: toplam ${#tum_testler[@]}, genel ${#genel_testler[@]}, altın ${#altin_testler[@]}"
if [ $(( ${#genel_testler[@]} + ${#altin_testler[@]} )) -ne "${#tum_testler[@]}" ]; then
  hata "Seçim tümleyen değil: genel + altın ≠ toplam"
  exit 1
fi
if [ "$kip" = 'genel' ]; then
  secilen=("${genel_testler[@]}")
else
  secilen=("${altin_testler[@]}")
fi
if [ "${#secilen[@]}" -eq 0 ]; then
  hata "Kip '$kip' için hiç test dosyası seçilmedi."
  exit 1
fi

# --- Saat dilimi (yalnız altın kipi, yalnız Windows) --------------------------
# Altın görsellerin referans saat dilimi UTC+3'tür: bir fikstür
# (mobile/test/support/team_details.dart, detailBase) UTC anını yerel saatte
# çizdiriyor. Bu sabitleme geçici köprüdür; fikstürü saat diliminden bağımsız
# yapan PR'da kaldırılır ve o PR'ın UTC'de 47/47 koşusu düzeltmenin kanıtıdır.
# Linux (genel kip) UTC kalır.
# Ayar powershell.exe ile yapılır: Git Bash 'tzutil /s' içindeki '/s'yi yola
# çevirebilir; PowerShell komutu tek tırnaklı dizgi olarak gider, çeviri olmaz.
if [ "$kip" = 'altin' ]; then
  if ! $windows; then
    hata "Altın kipi yalnız Windows koşucusunda koşar (referans saat dilimi ayarı)."
    exit 1
  fi
  grup 'Saat dilimi: Turkey Standard Time (UTC+3)'
  BEKLENEN_SAAT_DILIMI='Turkey Standard Time'
  powershell.exe -NoProfile -NonInteractive -Command "Set-TimeZone -Id '$BEKLENEN_SAAT_DILIMI'"
  okunan_saat_dilimi="$(powershell.exe -NoProfile -NonInteractive -Command '(Get-TimeZone).Id' | tr -d '\r')"
  okunan_fark="$(powershell.exe -NoProfile -NonInteractive -Command '(Get-TimeZone).BaseUtcOffset.ToString()' | tr -d '\r')"
  echo "Saat dilimi: '$okunan_saat_dilimi', UTC farkı $okunan_fark"
  if [ "$okunan_saat_dilimi" != "$BEKLENEN_SAAT_DILIMI" ] || [ "$okunan_fark" != '03:00:00' ]; then
    hata "Saat dilimi beklenen değil: '$okunan_saat_dilimi' ($okunan_fark); beklenen '$BEKLENEN_SAAT_DILIMI' (03:00:00)."
    exit 1
  fi
  grup_son
fi

# --- Kilitli bağımlılık ------------------------------------------------------
grup 'Kilitli bağımlılık (pub get --enforce-lockfile)'
flutter pub get --enforce-lockfile
grup_son

dusen=()

if [ "$kip" = 'genel' ]; then
  grup 'Biçim'
  if ! dart format --output=none --set-exit-if-changed lib test; then
    dusen+=('biçim')
  fi
  grup_son

  grup 'Analiz'
  if ! flutter analyze --fatal-infos --fatal-warnings; then
    dusen+=('analiz')
  fi
  grup_son
fi

grup "Test ($kip, ${#secilen[@]} dosya)"
rapor_yolu="$(yerel_yol "$sonuc_klasoru/$rapor_adi")"
if ! flutter test --file-reporter "json:$rapor_yolu" "${secilen[@]}"; then
  dusen+=('test')
fi
grup_son

raporlar=$(find "$sonuc_klasoru" -type f -name '*.json' | wc -l)
if [ "$raporlar" -ne 1 ]; then
  hata "Beklenen tek JSON raporu, bulunan: $raporlar"
  dusen+=('rapor')
else
  echo "Rapor: $sonuc_klasoru/$rapor_adi"
fi

if [ "${#dusen[@]}" -ne 0 ]; then
  hata "Düşen adımlar: ${dusen[*]}"
  exit 1
fi
echo "Kip '$kip' yeşil."
