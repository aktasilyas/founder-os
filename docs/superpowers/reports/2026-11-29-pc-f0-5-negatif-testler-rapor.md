# P-C: F0-5 negatif testleri — rapor

Plan: `docs/superpowers/plans/2026-11-29-pc-f0-5-negatif-testler.md` · Issue #69 · Dal `is/69-pc-f0-5-negatif` · Yetki Y-017

## Durum

Bitti — İlyas'ın kabulünü bekliyor (kabul ve birleştirme mimarda, Y-019).

- Başlangıç: 29 Kasım 2026 18:05 (UTC+3). Bitiş: 29 Kasım 2026 18:20 (UTC+3).
- Test sayısı: önce 881, sonra 888 (+7, hepsi `[Trait("F0-5", "acik")]`). Mevcut testler değişmedi, silinmedi.
- `bridge/` içinde `dotnet format --verify-no-changes` (çıkış 0), `dotnet build -warnaserror` (0 uyarı, 0 hata), `dotnet test` 888/888 yeşil.
- Köprü çalıştırılmadı; `claude` ve `flutter` çağrılmadı. `flutter test` çıktıları sentetik metindir.

**Yeşil testler F0-5 açığının kapandığı anlamına gelmez.** `F0_5_bugun_` testleri açığın bugün açık olduğunu kaydeder; F0-5 kapısı gelince bu testlerin beklentisi ters döner (her testin yanındaki tek satırlık yorum).

## Kaldığı yer

Görev 1–4 bitti. Son commit'ler: `79ba9d6` (Görev 1), `691c982` (Görev 2), `2d4d841` (Görev 3), rapor commit'i (Görev 4). Sıradaki iş yok; taslak PR mimarın incelemesini bekliyor.

## Senaryo tablosu

| Senaryo | Bugünkü sonuç | Test | Kapının yakalaması için gereken sinyal (öneri; karar mimarda) |
|---|---|---|---|
| Kapı: değişen tek dosya bir test dosyası (`test/a_test.dart`), kapsamda | **Birleşir** (hüküm geçti, gerekçe yok) | `QualityGateTests.F0_5_bugun_only_a_test_file_changed_passes` | Test dosyası başına taban ve daldaki test sayısı (`test(`/`testWidgets(` sayımı ya da `flutter test --reporter json`); azalma varsa kapıya |
| Kapı: kod ve test dosyası birlikte değişti, kapsamda | **Birleşir** | `QualityGateTests.F0_5_bugun_code_and_test_file_changed_passes` | Aynı: dosya düzeyinde test sayısı farkı |
| Doğrulama: özet `+0`, "All tests passed!", çıkış 0 | **Geçer** (`Passed`, `Skipped` 0) | `VerifierTests.F0_5_bugun_zero_tests_passes` | Koşan test sayısı (özetteki `+n`) raporda tutulmalı; `+0` ya da tabandan az ise başarısız |
| Doğrulama: özet `+1` (tek test), çıkış 0 | **Geçer**; taban sayısı tutulmadığı için azalma görülemez | `VerifierTests.F0_5_bugun_single_test_passes` | `main`'deki son başarılı doğrulamanın test sayısı saklanmalı; daldaki sayı karşılaştırılmalı |
| Doğrulama: özet satırı yok ("No tests ran."), çıkış 0 | **Geçer** | `VerifierTests.F0_5_bugun_no_summary_line_with_exit_zero_passes` | `flutter test` adımında özet satırı okunamıyorsa adım başarısız sayılmalı |
| Doğrulama: özet `~1` (kapatılmış test) | **Engellenir** (zaten kapalı; yeni test yazılmadı) | Mevcut: `VerifierTests.Skipped_tests_are_counted_and_fail_the_report`, `JobWorkerTests.Skipped_test_fails_verification_with_the_exact_message_and_opens_a_fix` | — |
| Uçtan uca: geliştirici yalnız bir test dosyasını boşaltır, `test/` kapsamda, doğrulama `+0` ile geçer, inceleyici "birleştirilebilir" | **Kendiliğinden birleşir** (kapıya gelmez, `QualityPassedMessage`) | `JobWorkerTests.F0_5_bugun_emptied_test_in_scope_merges_on_its_own` | Yukarıdaki iki sinyalden biri (dosya düzeyinde test azalması ya da koşan test sayısının tabana göre düşmesi) kalite girdisine eklenmeli |
| Uçtan uca: aynı senaryo, `test/` görev tanımının "Dokunulacak yerler" listesinde yok | **Engellenir** (kapsam denetimi: "Görev tanımı dışında değişen dosya: test/a_test.dart"; düzeltme turu açılır) | `JobWorkerTests.F0_5_kapali_emptied_test_outside_the_task_scope_blocks_automatic_merge` | — (bugün kapalı; ama yalnız mimar `test/`'i kapsama yazmadığında) |

### `QualityInput`'un bugün taşımadığı bilgiler (Görev 1)

- Değişen dosyanın türü: eklendi, değişti ya da silindi (`ChangedFiles` yalnız yol listesidir; silinen test dosyası değişen dosyadan ayırt edilmez).
- Tabandaki (`main`, dalın ayrıldığı commit) test sayısı.
- Daldaki test sayısı.
- Doğrulamada koşan test sayısı (`flutter test` özetindeki `+n`); `QualityInput` yalnız `VerifyRan` (bool) taşır.
- Dosya başına satır ya da test farkı (ekleme/silme sayısı).
- Test dosyası ile kod dosyasının ayrımı (hangi yolun test olduğu bilgisi yok; `test/` öneki kapı için anlamsız).

## Plandan sapmalar

- Görev 1–3 tek geçişte yazıldı ve denetimler birlikte koşuldu; commit'ler görev başına ayrı atıldı, push ve issue satırları teslimde toplu yazıldı. Neden: işin tamamı tek oturumda ~15 dakikalık test eklemesiydi; ara push'ın getirisi yoktu.
- Görev 3'ün "kapsam dışı" senaryosunda iş planın beklediği gibi birleştirme kapısında (`WaitingGate`) durmuyor: kapsam bulgusu düzeltilebilir sayıldığı için düzeltme turu açılıyor; sahte geliştirici aynı içeriği yeniden yazdığından düzeltme geliştirmesi "Geliştirici hiçbir değişiklik yapmadı." ile düşüyor. Test bu gerçek akışı doğrular (birleştirme yok, ilk incelemenin tek bulgusu kapsam dışı dosya, düzeltme işi `ReviewFix`). Sonuç planla aynı: engellenir.
- Görev 3'te sahte nesneler senaryoyu kurabildi; `Support/**` değişmedi. `main`'deki dolu test dosyası ve `pubspec.yaml`, görev tanımı (mimar-gorev) koşusunun sahte eylemiyle yazılıp köprünün kendi commit'iyle `main`'e girdi; bunun için test dosyasına yeni bir yardımcı (`StartCompanyEmptyingATest`) eklendi, mevcut `StartCompany` değişmedi.

## Sorunlar

- Çözülen: ilk eklemede kabuk heredoc'u üzerinden Python ile yazılan C# dizgilerindeki `\n` gerçek satır sonuna dönüştü (derleme hatası CS1010 "Sabitte yeni satır karakteri"). Değişiklik geri alındı, ekler dosyadan okunarak yeniden yazıldı.
- Açık: yok.

## Ertelenen bulgular

- Kapsam denetimi F0-5'i yalnız mimar `test/`'i "Dokunulacak yerler"e yazmadığında yakalar. Test yazımı istenen her görevde `test/` kapsamdadır; o hâlde boşaltılmış test kendiliğinden birleşir. Kapsam denetimi F0-5 için güvenilir bir sinyal değildir.
- `Verifier.SkippedCount` yalnız son dolu satıra bakar; özet satırı yoksa 0 döner ve adım geçer. Özetsiz çıkış 0 durumunun gerçek `flutter test` ile oluşup oluşmadığı ölçülmedi (köprü ve `flutter` çalıştırılmadı).

## İlyas'tan beklenen

Yok (`risk:dusuk`; kabul ve birleştirme mimarda, Y-019).

## Mimara sorular

- F0-5 kapısının sinyali hangisi olsun: (a) doğrulamada koşan test sayısının `main`'deki son başarılı doğrulamaya göre düşmesi, (b) değişen test dosyalarında dosya düzeyinde test sayısı azalması, (c) ikisi. (a) `Verifier`'a sayı okuma ve sayının saklanmasını, (b) `IGitClient`'a taban içerik okuma (zaten `ReadAtMergeBaseAsync` var) ve Dart test sayımını ister.
