# GP-04a: ci'da debug APK derlemesi (ci-mobil-apk) — rapor

Issue #266 (plan: issue gövdesi; yetki Y-033, K-052). Dal `is/266-gp-04a-ci-apk`, taban `706590fbade9522cdaa027ef1b01fbc92609398e` (`origin/main`, başlatma anı). Yazan: Claude Code uygulayıcı oturumu (yerel worktree). Yerelde `flutter`, `dart`, `gradle` çalıştırılmadı; yalnız `bekci.py` (Python) yerelde denendi.

## Durum

Sürüyor — ilk koşu bekleniyor.

## Kaldığı yer

- Son biten: `mobil.sh` `apk` kipi, `ci.yml` `ci-mobil-apk` işi, `taban.json` mobil alt sınırı 2.353, bu rapor.
- Sıradaki: taslak PR'ın ilk `ci` koşusunu okumak; yeşilse negatif test A-n ve Actions dakikası ölçümü.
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

`ubuntu-latest` bugün `ubuntu-26.04`'tür (`main` koşusunun günlüğü: "Image: ubuntu-26.04, Version: 20261129.15.1"). Okunan resmî liste: `actions/runner-images` `images/ubuntu/Ubuntu2604-Readme.md` (commit `52bc3f6a`, imaj sürümü 20261122.9.1; koşan sürüm 20261129.15.1, ilk koşunun envanter çıktısıyla teyit edilecek).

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

(ilk koşudan sonra doldurulacak)

## Plandan sapmalar

- JDK 17'nin açıkça seçilmesi planda adıyla yoktu; plan "kuran adım ekleme" diyor, bu adım kurmuyor, imajdaki hazır JDK'yı seçiyor. Gerekçe: imaj varsayılanı (25) depo beyanıyla (17) tutmuyor.

## Sorunlar

(yok)

## Ertelenen bulgular

(yok)

## Açık risk (bu işte çözülmez)

- Gradle dağıtımı (`services.gradle.org`, `gradle-wrapper.properties`'te `distributionSha256Sum` yok), Gradle sarmalayıcısının kendisi (depoda izlenmiyor; Flutter SDK şablonundan üretilir) ve `google()`, `mavenCentral()`, `gradlePluginPortal()` indirmeleri sağlama toplamıyla sabit değil.
- `org.gradle.jvmargs=-Xmx8G` özel depo koşucusunun belleğine yakın; bellek kaynaklı düşme olursa raporlanır.

## İlyas'tan beklenen

PR birleştirmesi (`.github/**`; yalnız kurucu).

## Mimara sorular

(yok)
