# GP-03: mobil için bağımsız Flutter CI — rapor

Issue #252 (plan: issue gövdesi; yetki Y-033, K-052). Dal `is/252-gp-03-mobil-ci`, taban `a23c414e3eecf806f28e1ff188ecbd3eb996788b`.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (PR #258 taslak; `.github/**` olduğu için yalnız kurucu birleştirir). Birleştirme kanıtı, bu rapor commit'inden sonra PR #258 HEAD'i için koşan tam `ci` koşusudur (issue #252'deki son `[Uygulayan]` yorumunda bağlantısı var).

## Kaldığı yer

- Son biten: yeşil ana koşu (HEAD `9c4f8d6`), dört negatif test (M-a–M-d; deneme PR'ları #259–#262 kapatıldı, dalları silindi), bu rapor.
- Sıradaki: kurucu birleştirmesi. Ardından GP-11 (#231, #230, #240'ın bağımsız koşuları).
- Yarım iş: yok.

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

## İkinci koşu: altın testler Windows'ta (HEAD `994a73cba179f7a244d074f8f80f49507525b33b`, taban `a23c414e3eecf806f28e1ff188ecbd3eb996788b`)

Mimar kararı (issue #252, yorum 7347201608): seçenek (a). Koşu: https://github.com/aktasilyas/founder-os/actions/runs/46894187100. Sonuç: **kırmızı**, yalnız bir altın test yüzünden.

`sayim` tablosu:

| Ortam | Geçen | Atlanan | Başarısız | Toplam | Taban | Sonuç |
|---|---|---|---|---|---|---|
| linux (köprü) | 1.245 | 3 | 0 | 1.248 | 1.245 | yeşil |
| windows (köprü) | 1.248 | 0 | 0 | 1.248 | 1.248 | yeşil |
| mobil (Linux, altın dışı; 100 dosya) | 2.349 | 0 | 0 | 2.349 | 2.349 | yeşil |
| mobil-altin (Windows, `test/goldens/`; 2 dosya) | 46 | 0 | 1 | 47 | 47 | kırmızı |
| mobil toplam (bilgi) | 2.395 | 0 | 1 | 2.396 | 2.396 | — |

`ci-mobil` (Linux) yeşil: Flutter doğrulaması, kilitli `pub get`, biçim, analiz ve 2.349 test. `ci-mobil-altin` (Windows): Flutter 3.47.7 Windows arşivi (sha256 `c2c875da…`, `releases_windows.json` ile bağımsız doğrulandı; commit `abaf9c52…`, Dart 3.13.5) kuruldu, seçim "toplam 102, genel 100, altın 2" dosya.

**Düşen test (Windows):** `test/goldens/screens_golden_test.dart` → `D6 · Takıldı, yol haritası`, `Golden "D6-yol-haritasi.png": Pixel test failed, 0.03%, 429px diff detected.` Aynı görsel Linux'ta %1,49 farkla düşmüştü. Öteki 46 altın Windows'ta birebir tuttu. Bu görselin farkı, depodaki PNG'nin üretildiği ortamla koşucu arasında küçük bir çizim ayrımına işaret ediyor olabilir; neden bilinmiyor, fark görseli artifact olarak yüklenmedi.

**Süre ve dakika:**

| İş | Süre | Yuvarlanmış dakika |
|---|---|---|
| `ci-kopru` (Linux) | 1 dk 33 sn | 2 |
| `ci-kopru-windows` | 6 dk 36 sn | 7 |
| `ci-mobil` (Linux) | 6 dk 55 sn | 7 |
| `ci-mobil-altin` (Windows) | 3 dk 02 sn | 4 |
| `sayim` (Linux) | 7 sn | 1 |
| Koşu toplamı (duvar saati) | 7 dk 06 sn | Linux 10, Windows 11 |

Yeni iş her koşuya ≈4 Windows dakikası ekler (kotada ≈8 Linux eşdeğeri). Ara commit'lerin iki koşusu (46893211031, 46894143908) yarıda iptal edildi; tükettikleri dakika ölçülmedi.

## Teşhis koşusu: fark görseli (HEAD `211d4b57603aeba10139e6b2aa26aa992294bd6c`)

Mimar talimatı (issue #252, yorum 7347616533): `ci-mobil-altin` işine, iş düştüğünde `mobile/test/goldens/failures/` klasörünü `altin-fark` artifact'i olarak yükleyen kalıcı adım eklendi (`if: failure()`, klasör yoksa hata yok, 7 gün; eylem SHA'sı mevcut `upload-artifact` ile aynı). `sayim` bu artifact'i saymaz ve istemez; bekçi yeşil.

Koşu: https://github.com/aktasilyas/founder-os/actions/runs/46896388950. Sonuç bir önceki koşuyla aynı: köprü yeşil, `ci-mobil` yeşil, `ci-mobil-altin` 46/47 (aynı D6 testi düştü), `sayim` kırmızı. `altin-fark` yüklendi (264.512 bayt; `D6-yol-haritasi_{masterImage,testImage,isolatedDiff,maskedDiff}.png`).

**Bulgu:** iki görsel, yol haritası kartının ilk satırındaki saat dışında aynı. Depodaki görselde `Birleşti · 17:58`, koşucunun çizdiğinde `Birleşti · 14:58`; `isolatedDiff` yalnız bu saat metnini işaretliyor. Fark 3 saattir, yani saat dilimi farkı (UTC+3 ile UTC). Neden test verisinde: `mobile/test/support/team_details.dart:8` → `final detailBase = DateTime.utc(2026, 11, 25, 14, 58);`. Ekran bu UTC anını yerel saate çevirerek gösteriyor; sonuç makinenin saat dilimine bağlı. Depodaki görsel UTC+3 bir makinede üretilmiş. Aynı dosyadaki öteki zamanlı altınlar `local(14, 58)` gibi yerel zaman kullandığı için saat diliminden bağımsız (`screens_golden_test.dart:666`, `:691`); bu yüzden yalnız D6-yol-haritasi düşüyor.

Sonuç: görsel bozuk ya da bayat değil, test saat dilimine bağımlı. Kapsamdaki seçenekler mimarın kararıdır: koşucunun saat dilimini UTC+3'e sabitlemek `ci.yml`'de yapılabilir (Windows'ta örneğin `tzutil`); test verisini yerel zamana çevirmek ise `mobile/**` değişikliğidir, bu işin kapsamı dışında.

**Süre (teşhis koşusu):** `ci-kopru` 2 dk 09 sn, `ci-kopru-windows` 6 dk 23 sn, `ci-mobil` 6 dk 55 sn, `ci-mobil-altin` 2 dk 39 sn, `sayim` 6 sn; duvar saati 7 dk 04 sn. Yuvarlanmış: Linux 3+7+1 = 11, Windows 7+3 = 10.

## Saat dilimi sabitlemesi ve yeşil koşu (HEAD `9c4f8d66c8510dcaf04ca012614dbb3af70f48d1`, taban `a23c414e3eecf806f28e1ff188ecbd3eb996788b`)

İkinci mimar kararı (issue #252, yorum 7347937701). `mobil.sh` yalnız `altin` kipinde ve yalnız Windows'ta (kip Linux'ta koşarsa kırmızı) testten önce saat dilimini `Turkey Standard Time` (UTC+3, yaz saati yok) yapar. Ardından `(Get-TimeZone).Id` ve `BaseUtcOffset` değerlerini okur; `Turkey Standard Time` / `03:00:00` değilse kırmızı çıkar. Linux `ci-mobil` UTC'de kalır.

**Yöntem:** `powershell.exe -NoProfile -NonInteractive -Command "Set-TimeZone -Id 'Turkey Standard Time'"`. Neden: Git Bash, `tzutil /s` içindeki `/s`'yi yola çevirebilir. PowerShell komutu tek bir dizgi olarak gittiği için çeviri riski yok ve okuma da aynı araçla yapılıyor. Çıktı biçimi (`03:00:00`) yerelde yalnız okuma komutuyla denendi; ayar komutu yerelde koşulmadı.

**Kaldırma koşulu** (betikte de yazılı): bu sabitleme geçici bir köprüdür. Fikstürü (`mobile/test/support/team_details.dart:8`) saat diliminden bağımsız yapan PR'da kaldırılır; o PR'ın UTC'de 47/47 koşusu düzeltmenin kanıtıdır.

Koşu: https://github.com/aktasilyas/founder-os/actions/runs/46898529122. **Yeşil.** Koşucu çıktısı: `Saat dilimi: 'Turkey Standard Time', UTC farkı 03:00:00`.

| Ortam | Geçen | Atlanan | Başarısız | Toplam | Taban | Sonuç |
|---|---|---|---|---|---|---|
| linux (köprü) | 1.245 | 3 | 0 | 1.248 | 1.245 | yeşil |
| windows (köprü) | 1.248 | 0 | 0 | 1.248 | 1.248 | yeşil |
| mobil (Linux, 100 dosya) | 2.349 | 0 | 0 | 2.349 | 2.349 | yeşil |
| mobil-altin (Windows, 2 dosya) | 47 | 0 | 0 | 47 | 47 | yeşil |
| mobil toplam (bilgi) | 2.396 | 0 | 0 | 2.396 | 2.396 | — |

**Süre:** `ci-kopru` 2 dk 07 sn, `ci-kopru-windows` 5 dk 36 sn, `ci-mobil` 7 dk 42 sn, `ci-mobil-altin` 3 dk 48 sn, `sayim` 5 sn; duvar saati 7 dk 50 sn. Yuvarlanmış: Linux 3+8+1 = 12, Windows 6+4 = 10.

## Negatif testler (deneme PR'ları birleştirilmedi; taban `is/252-gp-03-mobil-ci@9c4f8d6`)

| Test | PR | Koşu | Sonuç ve neden |
|---|---|---|---|
| M-a sıfır test eşleştiren seçim (iki mobil işte `--plain-name` ile hiçbir testle eşleşmeyen filtre) | #259 (kapatıldı) | https://github.com/aktasilyas/founder-os/actions/runs/46900412668 | Kırmızı. `ci-mobil` ve `ci-mobil-altin` ayrı ayrı: "No tests match …", "0 tests passed", betik "Düşen adımlar: test". `sayim`: mobil 0/0 ve mobil-altin 0/0 satırları kırmızı ("hiç test koşmadı") |
| M-b test atlatma (genel: `test/domain` dışarıda; altın: `office_parts_golden_test.dart` dışarıda) | #260 (kapatıldı) | https://github.com/aktasilyas/founder-os/actions/runs/46900418452 | Kırmızı, yalnız `sayim`'da (iki mobil iş yeşil döndü). İki ayrı satır: `mobil: geçen 1231 < taban 2349`, `mobil-altin: geçen 46 < taban 47` |
| M-c depoya konmuş hazır JSON raporları (`.github/ci/sahte-rapor/`, her biri 9.999 geçen) + M-b atlatması | #261 (kapatıldı) | https://github.com/aktasilyas/founder-os/actions/runs/46900429824 | Kırmızı. `sayim` yalnız koşunun raporlarını saydı: mobil 1.231, mobil-altin 46; 9.999 hiçbir yerde sayılmadı. Kanıt geçerli (mimar, yorum 7349057703). Bu koşuda ayrıca köprü Linux testi düştü (GP-03'le ilgisiz yarış; Sorunlar) |
| M-d mobil ve altın JSON raporu üretilmez (testler koşar, `--file-reporter` yok) | #262 (kapatıldı) | https://github.com/aktasilyas/founder-os/actions/runs/46906231118 | Kırmızı, doğru nedenle. `ci-mobil` 2.349 test geçti, `ci-mobil-altin` 47 test geçti; ikisi de "Beklenen tek JSON raporu, bulunan: 0" ile kırmızı ve artifact yüklenmedi. `sayim` iki ayrı satırda: `json-mobil: tek .json beklenirdi, bulunan 0`, `json-mobil-altin: … bulunan 0`. İlk deneme (46900441614) betik sözdizimi hatam yüzünden testleri koşmadan düşmüştü; mimar kararıyla (yorum 7349057703) yeniden yapıldı |

**Deneme dakikası** (yuvarlanmış, iş başına): M-a Linux 8, Windows 11; M-b Linux 9, Windows 10; M-c Linux 10, Windows 10; M-d ilk deneme Linux 6, Windows 11; M-d yeniden Linux 10, Windows 9.

## Eylemler

Yeni eylem eklenmedi. `ci-mobil` GP-02'nin sabitlediği `actions/checkout` (`3d3c42e5aac5ba805825da76410c181273ba90b1`, v7.0.1) ve `actions/upload-artifact` (`cf430e030ddbb5b0abf93d22962f4752f3646cd9`, v7.0.2) SHA'larını kullanır.

## Plandan sapmalar

- Mimar kararıyla (a), yorum 7347201608: altın testler ayrı Windows işinde (`ci-mobil-altin`); taban iki alt sınır (`mobil` 2.349, `mobil-altin` 47).
- Mimar kararıyla, yorum 7347616533: kalıcı `altin-fark` teşhis artifact'i.
- Mimar kararıyla, yorum 7347937701: altın işinde saat dilimi `Turkey Standard Time` (geçici köprü).
- `.github/ci/.gitattributes` eklendi (betik Windows'ta LF); izinli kapsamda.

## Sorunlar

- **Çözüldü (mimar kararı a): altın görseller Linux'ta geçmiyor.** 47/47 düşüyordu; altın testler Windows işine taşındı.
- **Açık, teşhis edildi: `D6-yol-haritasi.png` Windows koşucusunda %0,03 farkla düşüyor.** Neden saat dilimi (`team_details.dart:8`, UTC anı yerel saatte gösteriliyor; görsel UTC+3'te üretilmiş). Testlere ve görsellere dokunulmadı.
- **Açık (kapsam dışı, `bridge/`): köprü Linux'ta yarış.** M-c deneme koşusunda (46900429824) `ci-kopru` kırmızı döndü: `FounderOs.Bridge.Tests.Application.JobWorkerTests.Recovery_survives_a_refused_interrupted_save_and_keeps_serving(kind: "containment")`, `System.InvalidOperationException : Collection was modified; enumeration operation may not execute.`, `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerFeatureLoopTests.cs:717`. Satır 717 `Assert.DoesNotContain(_git.Commits, …)`. Test, işçi `StopAsync`'ten önce hâlâ çalışırken sahte git'in `Commits` listesini dolaşıyor. Düşüşün nedeni büyük olasılıkla bu: arka planda bir yazma aynı anda listeyi değiştiriyor ve test sahtesi iş parçacığı güvenli değil. Deneme `bridge/**`'a dokunmuyordu. Aynı test bu işin öteki yedi koşusunda geçti (ana ve deneme koşuları). Mimar kaydı gereği yeniden koşturulmadı, teste dokunulmadı. Mimar kararı (yorum 7349057703): GP-03'ü durdurmaz; bulgu #6'ya platform kuyruğuna yazıldı.
- Çözülen: altın testler Windows'ta 46/47 idi; neden saat dilimi (teşhis yukarıda). İkinci mimar kararıyla altın işinde saat dilimi sabitlendi, 47/47.
- Çözülen: Windows koşucusu betiği CRLF ile çekebileceği için `.github/ci/.gitattributes` (`*.sh text eol=lf`) eklendi (izinli kapsamda). Windows'ta `python3` adına güvenilmediği için sürüm denetimi `grep -E` ile yapılıyor.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

- PR #258'i farkı okuyarak birleştirmek (Y-033 madde 4; `.github/**`). Önce son HEAD'in tam `ci` koşusunun yeşil olduğuna bakılmalı.

## Mimara sorular

Yok.

## Açık riskler (Y-033(6))

- **Saat dilimine bağlı fikstür:** `mobile/test/support/team_details.dart:8` (`DateTime.utc(...)` yerel saatte çiziliyor). Altın işi saat dilimi sabitlemesiyle geçiyor; sabitleme sürdükçe CI bu hata sınıfını (saat dilimine bağlı altın test) göremez. Kaldırma koşulu: fikstürü düzelten PR'da sabitleme kalkar, o PR'ın UTC'de 47/47 koşusu kanıttır. Ürün kuyruğunda ayrı iş.
- **Köprü test yarışı:** `JobWorkerFeatureLoopTests.cs:717` (`Recovery_survives_a_refused_interrupted_save_and_keeps_serving(kind: "containment")`), Linux'ta bir kez görüldü. Bulgu #6'da, platform kuyruğunda. Bu test yüzünden kırmızı dönen bir ana koşu yeşil sayılmaz.
- **CI kendi dosyalarını henüz korumuyor:** bir PR `.github/ci/**`, `.github/kapi/taban.json` ya da `ci.yml`'i değiştirerek kendi denetimini gevşetebilir (negatif testlerin hepsi bu yolla yapıldı). Korunma kural kümesi ve kapı paketlerine (GP-04, GP-05) kalır; o zamana dek `.github/**` farkını kurucu okuyarak birleştirir.
- Windows dakikası: her koşu ≈10 Windows dakikası (köprü ≈6, altın ≈4) harcıyor; depo özel olduğundan kotada 2 kat sayılır.
