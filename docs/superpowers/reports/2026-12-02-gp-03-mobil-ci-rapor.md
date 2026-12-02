# GP-03: mobil için bağımsız Flutter CI — rapor

Issue #252 (plan: issue gövdesi; yetki Y-033, K-052). Dal `is/252-gp-03-mobil-ci`, taban `a23c414e3eecf806f28e1ff188ecbd3eb996788b`.

## Durum

Sürüyor — CI dosyaları yazıldı, ilk koşu bekleniyor.

## Kaldığı yer

- Son biten: `ci-mobil` işi, `.github/ci/mobil.sh`, `sayim.py` mobil sayımı, `taban.json` mobil alt sınırı.
- Sıradaki: ilk koşunun sonucu (altın görseller dahil); yeşilse M-a–M-d deneme PR'ları.
- Yarım iş: yok.

## Yapılan

- **Komutların tek kaynağı** `.github/ci/mobil.sh` (bash, Linux koşucusu). Sıra: Flutter kurulumu, sürüm denetimi, `flutter pub get --enforce-lockfile`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --file-reporter json:<sonuç>/mobil-test.json`. Biçim, analiz ve test bir öncekisi düşse de koşar (tek koşuda bütün tablo görünsün); betik sonda düşen adımları sayar ve kırmızı çıkar. Sonuç klasörü `RUNNER_TEMP` altındadır, koşudan önce boş olmak zorundadır ve içinde tek JSON beklenir.
- **Flutter kurulumu:** üçüncü taraf eylem yok. Resmî Flutter sürüm arşivinden (`storage.googleapis.com/flutter_infra_release`, `stable/linux/flutter_linux_3.47.7-stable.tar.xz`) indirilir; sağlama toplamı betikte sabittir (`af7455f540df951184c7953fbe3cf884766e7541dacf8571f9f582db03dd6230`, `releases_linux.json`'dan 2 Aralık 2026'da okundu) ve `sha256sum --check` ile doğrulanır. Bağımsız çapa: `flutter/flutter` deposundaki `3.47.7` etiketi `abaf9c523780a608bd46686fd5e53740a07077f8` commit'ine çözülüyor (`gh api repos/flutter/flutter/git/ref/tags/3.47.7`); betik arşivdeki git HEAD'inin ve `flutter --version --machine` çıktısındaki `frameworkRevision`'ın bu commit olduğunu, `frameworkVersion`'ın 3.47.7 ve Dart'ın 3.13.5 olduğunu denetler. Önbellek yok: arşiv ve `PUB_CACHE` her koşuda `RUNNER_TEMP` altına sıfırdan iner.
- **Sayım** `.github/ci/sayim.py`: dördüncü girdi olarak aynı koşunun `json-mobil` artifact'ını alır; üç ortam (Linux köprü, Windows köprü, mobil) zorunludur, eksik ortam kırmızıdır. Mobil JSON raporu `testDone` olaylarından sayılır; gizli (yükleme) girdileri geçen sayılmaz ama başarısızsa başarısız sayılır; tek `done` olayı ve `success: true` şartı, her `testStart`'ın `testDone`'ı şartı vardır. TRX sayımı değişmedi.
- **Taban** `.github/kapi/taban.json`: `mobil.gecen_en_az` 2.396 (depodaki son beyan; ilk koşudan sonra gerçek sayı yazılır).
- **Bekçi** değişmedi; dosya düzeyinde denetlediği için K1–K7 yeni işte de tutar. Yerelde (yalnız Python) `bekci.py` yeşil, `sayim.py` örnek JSON'larla denendi (geçen/atlanan/gizli ayrımı, gizli hata, `done.success=false`, eksik klasör).

## Eylemler

Yeni eylem eklenmedi. `ci-mobil` GP-02'nin sabitlediği `actions/checkout` (`3d3c42e5aac5ba805825da76410c181273ba90b1`, v7.0.1) ve `actions/upload-artifact` (`cf430e030ddbb5b0abf93d22962f4752f3646cd9`, v7.0.2) SHA'larını kullanır.

## Plandan sapmalar

Yok (şimdilik).

## Sorunlar

Yok (şimdilik).

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

- PR'ı farkı okuyarak birleştirmek (Y-033 madde 4; `.github/**`).

## Mimara sorular

Yok.
