# GP-03: mobil için bağımsız Flutter CI — rapor

Issue #252 (plan: issue gövdesi; yetki Y-033, K-052). Dal `is/252-gp-03-mobil-ci`, taban `a23c414e3eecf806f28e1ff188ecbd3eb996788b`.

## Durum

**Takıldı** — altın görseller Linux koşucusunda geçmedi (47/47). Plan gereği testler değiştirilmedi, görseller yeniden üretilmedi; karar mimarındır.

## Kaldığı yer

- Son biten: CI dosyaları ve ilk koşu (HEAD `1d602e3ad733943b3b021a5796003098120b5289`, koşu https://github.com/aktasilyas/founder-os/actions/runs/46891646181).
- Sıradaki: mimarın altın görsel kararı (aşağıda "Mimara sorular"). Karardan sonra: `taban.json` mobil değeri gerçek sayıyla, sonra M-a–M-d deneme PR'ları.
- Yarım iş: yok. M-a–M-d başlatılmadı (ana koşu yeşil değilken negatif testin anlamı yok).

## Yapılan

- **Komutların tek kaynağı** `.github/ci/mobil.sh` (bash, Linux koşucusu). Sıra: Flutter kurulumu, sürüm denetimi, `flutter pub get --enforce-lockfile`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --file-reporter json:<sonuç>/mobil-test.json`. Biçim, analiz ve test bir öncekisi düşse de koşar (tek koşuda bütün tablo görünsün); betik sonda düşen adımları sayar ve kırmızı çıkar. Sonuç klasörü `RUNNER_TEMP` altındadır, koşudan önce boş olmak zorundadır ve içinde tek JSON beklenir.
- **Flutter kurulumu:** üçüncü taraf eylem yok. Resmî Flutter sürüm arşivinden (`storage.googleapis.com/flutter_infra_release`, `stable/linux/flutter_linux_3.47.7-stable.tar.xz`) indirilir; sağlama toplamı betikte sabittir (`af7455f540df951184c7953fbe3cf884766e7541dacf8571f9f582db03dd6230`, `releases_linux.json`'dan 2 Aralık 2026'da okundu) ve `sha256sum --check` ile doğrulanır. Bağımsız çapa: `flutter/flutter` deposundaki `3.47.7` etiketi `abaf9c523780a608bd46686fd5e53740a07077f8` commit'ine çözülüyor (`gh api repos/flutter/flutter/git/ref/tags/3.47.7`); betik arşivdeki git HEAD'inin ve `flutter --version --machine` çıktısındaki `frameworkRevision`'ın bu commit olduğunu, `frameworkVersion`'ın 3.47.7 ve Dart'ın 3.13.5 olduğunu denetler. Önbellek yok: arşiv ve `PUB_CACHE` her koşuda `RUNNER_TEMP` altına sıfırdan iner.
- **Sayım** `.github/ci/sayim.py`: dördüncü girdi olarak aynı koşunun `json-mobil` artifact'ını alır; üç ortam (Linux köprü, Windows köprü, mobil) zorunludur, eksik ortam kırmızıdır. Mobil JSON raporu `testDone` olaylarından sayılır; gizli (yükleme) girdileri geçen sayılmaz ama başarısızsa başarısız sayılır; tek `done` olayı ve `success: true` şartı, her `testStart`'ın `testDone`'ı şartı vardır. TRX sayımı değişmedi.
- **Taban** `.github/kapi/taban.json`: `mobil.gecen_en_az` 2.396 (depodaki son beyan; ilk koşudan sonra gerçek sayı yazılır).
- **Bekçi** değişmedi; dosya düzeyinde denetlediği için K1–K7 yeni işte de tutar. Yerelde (yalnız Python) `bekci.py` yeşil, `sayim.py` örnek JSON'larla denendi (geçen/atlanan/gizli ayrımı, gizli hata, `done.success=false`, eksik klasör).

## İlk koşu (HEAD `1d602e3ad733943b3b021a5796003098120b5289`, taban `a23c414e3eecf806f28e1ff188ecbd3eb996788b`)

Koşu: https://github.com/aktasilyas/founder-os/actions/runs/46891646181 (olay `pull_request`, birleşim ref'i). Sonuç: **kırmızı**, yalnız altın görseller yüzünden.

| İş | Sonuç | Ayrıntı |
|---|---|---|
| `ci-kopru` | yeşil | Bozulmadı |
| `ci-kopru-windows` | yeşil | Bozulmadı |
| `ci-mobil` | kırmızı | Kurulum ve sürüm denetimi (3.47.7, `abaf9c52…`, Dart 3.13.5) yeşil; kilitli `pub get` yeşil; biçim yeşil (291 dosya, 0 değişen); analiz yeşil ("No issues found!"); test: 2.349 geçti, 47 düştü, 0 atlandı |
| `sayim` | kırmızı | Doğru nedenle: `done.success=False`, 47 başarısız, geçen 2.349 < taban 2.396. Köprü sayımı yeşil |

**Mobil test sayısı:** toplam 2.396 (depodaki beyanla aynı). Altın görseller dışındaki 2.349 testin hepsi geçti.

**Altın görseller:** iki dosyadaki 47 altın testin **47'si** düştü (`test/goldens/screens_golden_test.dart` 46, `test/goldens/office_parts_golden_test.dart` 1). Hepsinde neden aynı: `matchesGoldenFile` piksel farkı, en az %0,44 (`D2-bos.png`), en çok %2,90 (`A8.png`); çoğu %1–2,7 arası. Altın dışı hiçbir test düşmedi; yani mantık değil, piksel düzeyinde çizim farkı var. Görseller Windows'ta üretilmiş; olası neden, Windows ile Linux arasında yazı tipi rasterleştirme ve kenar yumuşatma farkı (her ekranın metin yoğunluğuyla orantılı küçük fark buna uyar). Bu bir çıkarımdır; fark görselleri artifact olarak yüklenmedi.

| Görsel | Fark % | Görsel | Fark % | Görsel | Fark % |
|---|---|---|---|---|---|
| D2-bos | 0,44 | D3 | 1,70 | D7 | 2,09 |
| D1-kopru-yok | 0,53 | D3-durduruldu | 1,73 | D8 | 2,10 |
| D2-ulasilamadi | 0,61 | A10 | 1,76 | A5 | 2,12 |
| D1-bosta | 0,66 | A3-karar | 1,76 | D12 | 2,16 |
| D1-takildi | 0,74 | D2 | 1,77 | A5-reddedildi | 2,23 |
| C1 | 0,83 | C2-K3 | 1,86 | A3 | 2,26 |
| C2-K5 | 1,09 | A2 | 1,87 | D13 | 2,35 |
| D1-karar-bekliyor | 1,16 | D10 | 1,89 | D3-birlestirildi | 2,36 |
| D1 | 1,29 | D14 | 1,96 | D-parcalar | 2,38 |
| D9-eslesmemis | 1,38 | C2-K1 | 2,02 | A3-arastirmada | 2,48 |
| D4-ozetsiz | 1,44 | D5 | 2,03 | A4 | 2,48 |
| D6-yol-haritasi | 1,49 | D4 | 2,06 | A1 | 2,51 |
| D6 | 1,51 | D17 | 2,09 | A7 | 2,53 |
| D9 | 1,51 | D9-ulasilamadi | 1,55 | A9 | 2,65 |
| D1-320dp | 1,64 | D8-sinir | 1,69 | A6 | 2,66 |
| D15 | 2,73 | A8 | 2,90 | | |

**Süre ve dakika** (iş başlangıç–bitiş zamanından):

| İş | Süre | Yuvarlanmış dakika |
|---|---|---|
| `ci-kopru` (Linux) | 2 dk 15 sn | 3 |
| `ci-kopru-windows` | 5 dk 03 sn | 6 |
| `ci-mobil` (Linux) | 6 dk 58 sn | 7 |
| `sayim` (Linux) | 5 sn | 1 |
| Koşu toplamı (duvar saati) | 7 dk 06 sn | Linux 11, Windows 6 |

`ci-mobil` içinde: kurulum ve analiz ≈1 dk 15 sn, test ≈5 dk 35 sn.

## Eylemler

Yeni eylem eklenmedi. `ci-mobil` GP-02'nin sabitlediği `actions/checkout` (`3d3c42e5aac5ba805825da76410c181273ba90b1`, v7.0.1) ve `actions/upload-artifact` (`cf430e030ddbb5b0abf93d22962f4752f3646cd9`, v7.0.2) SHA'larını kullanır.

## Plandan sapmalar

Yok (şimdilik).

## Sorunlar

- **Açık: altın görseller Linux'ta geçmiyor** (yukarıda). Testlere ve görsellere dokunulmadı.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

- PR'ı farkı okuyarak birleştirmek (Y-033 madde 4; `.github/**`).

## Mimara sorular

1. **Altın görseller için hangi yol?** Seçenekler (karar mimarın; uygulayıcı hiçbirini kendiliğinden yapmaz):
   - (a) Raporun yedeği: altın testleri Windows koşucusunda ayrı bir işte koşturmak (`ci-mobil-altin`, `windows-latest`), Linux işinde ise yalnız altın dışı testleri. Bunun için `mobil.sh`'nin seçim yapması gerekir (ör. `flutter test` için dizin ya da etiket seçimi); seçim `test/goldens/` yoluyla yapılırsa `mobile/**` değişmez. Windows dakikası kotadan 2 kat düşer. Windows koşucusunda da görsellerin birebir tutacağı bağımsız koşulmadan bilinmez.
   - (b) Görselleri Linux koşucusunda yeniden üretip kaydetmek: plan bunu yasaklıyor; ayrı karar ve `mobile/**` yetkisi ister.
   - (c) Altın karşılaştırıcıya tolerans: `mobile/test/**` değişikliği, kapsam dışı.
2. Seçenek (a) seçilirse `taban.json` mobil değeri nasıl bölünür: Linux 2.349 + Windows altın 47 ayrı mı, tek `mobil` 2.396 mı (iki raporun toplamı)?
