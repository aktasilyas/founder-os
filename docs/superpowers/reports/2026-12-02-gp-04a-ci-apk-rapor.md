# GP-04a: ci'da debug APK derlemesi (ci-mobil-apk) — rapor

Issue #266 (plan: issue gövdesi; yetki Y-033, K-052). Dal `is/266-gp-04a-ci-apk`, taban `706590fbade9522cdaa027ef1b01fbc92609398e` (`origin/main`, başlatma anı). Yazan: Claude Code uygulayıcı oturumu (yerel worktree). Yerelde `flutter`, `dart`, `gradle` çalıştırılmadı; yalnız `bekci.py` (Python) yerelde denendi.

## Durum

Bitti — mimarın NDK/CMake kararını (Mimara sorular) ve İlyas'ın kabulünü bekliyor. PR #268 taslak; `.github/**` olduğu için yalnız kurucu birleştirir. `ci-mobil-apk` yeşil, ama yeşil koşucuya imajda olmayan NDK 28.2 ve CMake 3.22.1'in derleme sırasında Android SDK yöneticisiyle kendiliğinden kurulmasına dayanıyor; bu düz yeşil sayılmamalı. Teslim kanıtı, bu rapor commit'inden sonra PR #268 HEAD'i için koşan tam `ci` koşusudur (bağlantısı, SHA'ları ve o koşunun APK özeti issue #266'daki son `[Uygulayan]` yorumunda). `ci-mobil-apk` özet tablosu bu commit'ten sonra günlüğe de yazılır (`tee`).

## Kaldığı yer

- Son biten: `mobil.sh` `apk` kipi, `ci.yml` `ci-mobil-apk` işi, `taban.json` mobil alt sınırı 2.353, bu rapor.
- Ardından: ilk koşu (yeşil), negatif test A-n (PR #269 kapatıldı, dal silindi), Actions dakikası ölçümü.
- Sıradaki: mimarın NDK/CMake kaynağı kararı; sonra kurucu birleştirmesi. Ondan sonra PR #230 (YEDEK-T1) güncel uçta yeniden koşu.
- Yarım iş: yok.

## Yapılan

- **`.github/ci/mobil.sh` üçüncü kip `apk`** (Linux): aynı Flutter kurulumu (3.47.7, sağlama toplamı ve commit denetimi), `flutter pub get --enforce-lockfile`, sonra `flutter build apk --debug`. Biçim, analiz, test seçimi ve test bu kipte koşmaz; sonuç klasörü argümanı yoktur (`mobil.sh apk`). `genel` ve `altin` kipleri davranış olarak değişmedi (yalnız argüman denetimi kip başına yapılıyor ve sonuç klasörü işlemi `apk` dışında kalıyor).
  - JDK: koşucunun hazır JDK 17'si seçilir (`JAVA_HOME="$JAVA_HOME_17_X64"`, `PATH` başına `bin`). Değişken boşsa ya da `java` yoksa kırmızı; varsayılana düşülmez. Kurulum değildir, imajdaki hazır sürümün seçimidir (gerekçe: aşağıdaki karşılaştırma; ubuntu-26.04'te varsayılan JDK 25, depo Java 17 beyan ediyor).
  - Teşhis: derlemeden önce koşucudaki Android parçaları (`platforms`, `build-tools`, `ndk`, `cmdline-tools`) ve `flutter doctor -v` yazdırılır. Betik SDK, NDK ya da JDK kurmaz.
  - Derlemeden sonra `mobile/build/app/outputs/flutter-apk/app-debug.apk` yoksa kırmızı.
  - İş özeti (`GITHUB_STEP_SUMMARY`): HEAD SHA, taban SHA, koşulan birleşim commit'i, APK SHA-256 ve bayt boyutu, Flutter/Dart, Gradle ve Gradle'ın JVM'i (`gradlew --version`, derlemeden sonra; sarmalayıcı depoda izlenmiyor, Flutter derlemede üretiyor), AGP ve Kotlin Android eklentisi (`settings.gradle.kts` kesin beyanı), JDK.
- **`.github/workflows/ci.yml` ayrı iş `ci-mobil-apk`** (`ubuntu-latest`, 40 dk sınır). SHA'lar `env:` ile verilir (K5). Artifact yüklemez; `sayim`'ın `needs` listesine girmez (test saymaz). Eylem yalnız `actions/checkout` (GP-02 SHA'sı). Önbellek, sır, iş düzeyi izin yok. Yerelde `python .github/ci/bekci.py`: "Güven tabanı kuralları tutuyor (K1–K7)".
- **`.github/kapi/taban.json`**: `mobil.gecen_en_az` 2.349 → **2.353**; açıklamadaki toplam 2.400 = 2.353 + 47. Kaynak: `main@706590f` push koşusu https://github.com/aktasilyas/founder-os/actions/runs/46951771310 (`sayim`: mobil 2.353 geçen, 0 atlanan, 0 başarısız; mobil-altin 47).
- `bekci.py` ve `sayim.py` değişmedi.

## Koşucu imajı ile depo ayarının karşılaştırması

`ubuntu-latest` bugün `ubuntu-26.04`'tür (`main@706590f` koşusunun `ci-mobil` günlüğü: "Image: ubuntu-26.04, Version: 20261129.15.1"). Okunan resmî liste: `actions/runner-images` `images/ubuntu/Ubuntu2604-Readme.md` (commit `52bc3f6a`, imaj sürümü 20261122.9.1). Bu işin ilk koşusunda `ci-mobil-apk` 20261122.9.1 üzerinde koştu ve envanteri listeyle aynı çıktı; aynı etiketteki işler farklı imaj sürümlerine düşebilir.

| Parça | Depo / Flutter 3.47.7 ister | İmajda var | Sonuç |
|---|---|---|---|
| JDK | Java 17 (`app/build.gradle.kts`) | 11, 17.0.21, 21, 25 (varsayılan 25) | 17 hazır; betik seçer |
| compileSdk / targetSdk | 36 (`FlutterExtension.kt`, `abaf9c52`) | android-36 (rev 2) dahil 34–37.2 | tutuyor |
| minSdk | 24 | — | — |
| NDK | `28.2.13676358` (`FlutterExtension.kt`) | 27.3.13750724 (varsayılan), 29.0.14206865, 30.0.16248370 | **yok**; ilk koşuda AGP'nin ne yaptığı okunacak |
| Build-tools | AGP 9.1.0 varsayılanı | 34.0.0–37.0.0 | büyük olasılıkla tutuyor (koşuda teyit) |
| Gradle | 9.3.1 (`gradle-wrapper.properties`) | imajda değil; sarmalayıcı indirir | indirme (risk bölümü) |
| AGP / Kotlin | 9.1.0 / 2.4.0 | imajda değil; Gradle indirir | indirme (risk bölümü) |

## Koşular

### Ana koşu (HEAD `da96dccffea83e6840a01d54b1b3414248c01d19`, taban `706590fbade9522cdaa027ef1b01fbc92609398e`, birleşim `4b0bbacc8c4b4b678265cc42b85c7442ca7546a0`)

Koşu: https://github.com/aktasilyas/founder-os/actions/runs/46959467772 (olay `pull_request`, imaj ubuntu-26.04 20261122.9.1). Sonuç: **altı işin altısı yeşil**.

| İş | Sonuç | Süre | Yuvarlanmış dk |
|---|---|---|---|
| `ci-kopru` | yeşil | 1 dk 25 sn | 2 |
| `ci-kopru-windows` | yeşil | 7 dk 01 sn | 8 (Windows) |
| `ci-mobil` | yeşil | 5 dk 37 sn | 6 |
| `ci-mobil-altin` | yeşil | 3 dk 23 sn | 4 (Windows) |
| **`ci-mobil-apk`** | **yeşil** | **9 dk 06 sn** | **10** |
| `sayim` | yeşil | 6 sn | 1 |

`sayim`: linux 1.245/1.245, windows 1.248/1.248, mobil **2.353/2.353** (yeni taban), mobil-altin 47/47; toplam 2.400. Köprü testlerinde düşen yok (bilinen kırılgan `JobWorkerTests.Recovery_…` bu koşuda düşmedi; yeniden koşu sayısı 0).

**APK özeti** (`ci-mobil-apk` iş özeti ve günlüğü):

| Alan | Değer |
|---|---|
| APK | `mobile/build/app/outputs/flutter-apk/app-debug.apk` (yüklenmedi) |
| SHA-256 | `2ee190c2751f073d8825ff50d8b699432299d2a14dd45d63b8233e4edf76af9c` |
| Boyut | 182.474.242 bayt |
| Flutter / Dart | 3.47.7 (`abaf9c52…`) / 3.13.5 |
| Gradle | 9.3.1 (Launcher ve daemon JVM: Temurin 17.0.21.1+2, `/usr/lib/jvm/temurin-17-jdk-amd64`) |
| AGP (beyan) | 9.1.0 |
| Kotlin Android eklentisi (beyan) | 2.4.0 |
| JDK | `openjdk version "17.0.21.1" 2026-11-17` |

Envanter (derlemeden önce): platforms android-34…37.2 (android-36 var), build-tools 34.0.0–37.0.0, **ndk 27.3.13750724, 29.0.14206865, 30.0.16248370**, cmdline-tools latest. `flutter doctor -v`: "Some Android licenses not accepted" uyarısı (derlemeyi durdurmadı).

**Kendiliğinden kurulanlar** (betik kurmadı; Gradle/AGP derleme sırasında SDK yöneticisiyle indirdi):
- `Installing NDK (Side by side) 28.2` — `android-ndk-r28c-linux` indirildi ve açıldı (günlük 20:09:23Z).
- `Preparing "Install CMake 3.22.1 v.3.22.1"` / `Installing CMake 3.22.1 in /usr/local/lib/android/sdk/cmake/3.22.1` (20:14:14Z).
Gradle `assembleDebug` 470,9 sn sürdü; bunun bir bölümü bu iki indirmedir.

### Negatif test A-n (birleşmeyen deneme PR #269, HEAD `524a0807bfba476b0f7092e9237551c31a090f4d`, birleşim `4caf3d4a8563d299ab2226e45f27cae660076844`)

Değişiklik: `mobile/android/app/build.gradle.kts` içinde `android {}` bloğuna geçersiz ayar `gecersizAyarGp04a = true`. Koşu: https://github.com/aktasilyas/founder-os/actions/runs/46961420198.

| İş | Sonuç |
|---|---|
| **`ci-mobil-apk`** | **kırmızı** — kurulum ve `pub get` yeşil ("Got dependencies!"), Gradle betik derlemesinde düştü: `build.gradle.kts:10:5: Unresolved reference 'gecersizAyarGp04a'`, `FAILURE: Build failed with an exception.`, `::error::Düşen adım: apk derlemesi` (3 dk 23 sn) |
| `ci-mobil` | yeşil (biçim, analiz, test geçti) |
| `ci-kopru`, `ci-kopru-windows`, `ci-mobil-altin`, `sayim` | yeşil |

Kırmızı kurulumdan değil, Gradle derlemesinden geliyor. PR #269 kapatıldı, `deneme/266-a-n` dalı silindi.

### Actions dakikası

- Eklenen: koşu başına `ci-mobil-apk` ≈ **9 dk 06 sn, 10 faturalı Linux dakikası** (NDK ve CMake indirmesi dahil). Önceki beş iş toplamı Linux 9 + Windows 12 dk; yeni toplam Linux 19 + Windows 12 dk (ilk koşudaki süreler).
- Koşunun duvar saati: `main@706590f` push koşusunda 6 dk 40 sn (19:25:59–19:32:39Z); bu koşuda 9 dk 06 sn. `sayim` `ci-mobil-apk`'yı beklemez; uzayan yalnız koşunun toplam bitişidir.
- Negatif koşuda `ci-mobil-apk` 3 dk 23 sn (derleme erken düşer).

## Plandan sapmalar

- JDK 17'nin açıkça seçilmesi planda adıyla yoktu; plan "kuran adım ekleme" diyor, bu adım kurmuyor, imajdaki hazır JDK'yı seçiyor. Gerekçe: imaj varsayılanı (25) depo beyanıyla (17) tutmuyor.

## Sorunlar

- Çözülen: ilk yazımda kaçış karakterleri bozuldu (`tr '
'` ve `sed` geri başvuruları); itmeden önce düzeltildi, `bash -n` ve yerel `sed` denemesiyle doğrulandı.
- Açık: NDK 28.2 ve CMake 3.22.1 sabitlenmeden kendiliğinden kuruluyor (Mimara sorular).

## Ertelenen bulgular

(yok)

## Açık risk (bu işte çözülmez)

- NDK 28.2 (`android-ndk-r28c-linux`) ve CMake 3.22.1, AGP'nin SDK yöneticisiyle `dl.google.com`'dan sağlama toplamı betikte sabitlenmeden kuruluyor. İmaj NDK listesi değişirse (ör. 28.2 eklenir ya da kurulum kapanırsa) davranış değişir.
- `ubuntu-latest` etiketi imajı sürüm sabitlemeden seçer (bugün 26.04); JDK 17 seçimi `JAVA_HOME_17_X64` değişkenine dayanır.
- Gradle dağıtımı (`services.gradle.org`, `gradle-wrapper.properties`'te `distributionSha256Sum` yok), Gradle sarmalayıcısının kendisi (depoda izlenmiyor; Flutter SDK şablonundan üretilir) ve `google()`, `mavenCentral()`, `gradlePluginPortal()` indirmeleri sağlama toplamıyla sabit değil.
- `org.gradle.jvmargs=-Xmx8G` özel depo koşucusunun belleğine yakın; bellek kaynaklı düşme olursa raporlanır.

## İlyas'tan beklenen

PR #268 birleştirmesi (`.github/**`; yalnız kurucu), mimarın NDK/CMake kararından sonra. `main` birleşmeden önce hareket ederse koşu yenilenir ve mobil taban `main`'in son yeşil `sayim`'ından yeniden okunur.

## Mimara sorular

1. **NDK ve CMake kaynağı.** Flutter 3.47.7 NDK `28.2.13676358` istiyor (`FlutterExtension.kt`, `abaf9c52`); ubuntu-26.04 imajında yok (27.3, 29.0, 30.0). İlk koşu, AGP'nin NDK 28.2'yi ve CMake 3.22.1'i derleme sırasında kendiliğinden indirmesiyle yeşil döndü. Issue "SDK, NDK ya da JDK kuran adım ekleme; kaynağı ve sabitlemesi mimar kararıdır" diyor; adım eklemedim, ama sonuç fiilen sabitlenmemiş bir kurulum. Seçenekler: (a) bu hâliyle kabul edip açık risk olarak taşımak; (b) betikte NDK/CMake indirmesini sağlama toplamıyla sabitleyen bir adım (yeni karar); (c) `ndkVersion`'ı imajdaki bir sürüme sabitlemek (`mobile/**`, bu işin kapsamı dışında). Kararına göre devam ederim; bu iş için önerim (a), (b) ayrı iş.
