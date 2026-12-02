#!/usr/bin/env bash
# Mobil (mobile/) için CI komutlarının tek kaynağı (GP-03, issue #252).
# Linux koşucusunda koşar. Sıra: Flutter kurulumu (sabit sürüm, sağlama
# toplamı ve etiket commit'i doğrulanır), kilitli bağımlılık, biçim, analiz,
# test (JSON raporu). Biçim, analiz ve test bir öncekisi düşse de koşar;
# betik sonda, herhangi biri düştüyse kırmızı çıkar.
#
# Kullanım: mobil.sh <sonuç-klasörü>
#   Sonuç klasörü koşudan önce yoktur ya da boştur; içine yalnız bu koşunun
#   mobil-test.json raporu yazılır.
#
# Önbellek yoktur (bekçi K3): Flutter arşivi ve pub önbelleği her koşuda
# RUNNER_TEMP altına sıfırdan iner.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "kullanım: mobil.sh <sonuç-klasörü>" >&2
  exit 2
fi

# Sürümün tek kaynağı burasıdır (mobile/AGENTS.md: Flutter 3.47.7, Dart 3.13.5).
# Kaynak: resmî Flutter sürüm arşivi (releases_linux.json, 2 Aralık 2026'da okundu).
# Etiket 3.47.7 = commit abaf9c523780a608bd46686fd5e53740a07077f8 (flutter/flutter).
FLUTTER_SURUM='3.47.7'
DART_SURUM='3.13.5'
FLUTTER_COMMIT='abaf9c523780a608bd46686fd5e53740a07077f8'
FLUTTER_ARSIV="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_SURUM}-stable.tar.xz"
FLUTTER_SHA256='af7455f540df951184c7953fbe3cf884766e7541dacf8571f9f582db03dd6230'

depo_koku="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
gecici="${RUNNER_TEMP:-$(mktemp -d)}"
sonuc_klasoru="$1"
rapor_adi='mobil-test.json'

hata() { echo "::error::$*"; }
grup() { echo "::group::$*"; }
grup_son() { echo "::endgroup::"; }

# Sonuç klasörü koşudan önce yoktur ya da boştur; yalnız bu koşunun raporu sayılır.
if [ -e "$sonuc_klasoru" ]; then
  if [ -n "$(ls -A "$sonuc_klasoru")" ]; then
    hata "Sonuç klasörü boş değil: $sonuc_klasoru"
    exit 1
  fi
else
  mkdir -p "$sonuc_klasoru"
fi
sonuc_klasoru="$(cd "$sonuc_klasoru" && pwd)"

export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true
export PUB_CACHE="$gecici/pub-cache-$$"
rm -rf "$PUB_CACHE"
mkdir -p "$PUB_CACHE"

# --- Flutter kurulumu -------------------------------------------------------
grup 'Flutter kurulumu'
kurulum="$gecici/flutter-sdk-$$"
arsiv="$gecici/flutter-$$.tar.xz"
rm -rf "$kurulum" "$arsiv"
mkdir -p "$kurulum"
curl --fail --silent --show-error --location --retry 3 --output "$arsiv" "$FLUTTER_ARSIV"
echo "${FLUTTER_SHA256}  ${arsiv}" | sha256sum --check --strict -
tar -xJf "$arsiv" -C "$kurulum"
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
python3 - "$surum_json" "$FLUTTER_SURUM" "$FLUTTER_COMMIT" "$DART_SURUM" <<'PY'
import json, sys
metin, surum, commit, dart = sys.argv[1:5]
# Olası ön metni atla: ilk '{' ile başlayan JSON nesnesini al.
d = json.loads(metin[metin.index("{"):])
hatalar = []
if d.get("frameworkVersion") != surum:
    hatalar.append(f"frameworkVersion={d.get('frameworkVersion')} (beklenen {surum})")
if d.get("frameworkRevision") != commit:
    hatalar.append(f"frameworkRevision={d.get('frameworkRevision')} (beklenen {commit})")
if not str(d.get("dartSdkVersion", "")).startswith(dart):
    hatalar.append(f"dartSdkVersion={d.get('dartSdkVersion')} (beklenen {dart})")
for h in hatalar:
    print(f"::error::Flutter sürümü uyuşmuyor: {h}")
sys.exit(1 if hatalar else 0)
PY
grup_son

cd "$depo_koku/mobile"

# --- Kilitli bağımlılık ------------------------------------------------------
grup 'Kilitli bağımlılık (pub get --enforce-lockfile)'
flutter pub get --enforce-lockfile
grup_son

dusen=()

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

grup 'Test'
if ! flutter test --file-reporter "json:$sonuc_klasoru/$rapor_adi"; then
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
echo 'Biçim, analiz ve test yeşil.'
