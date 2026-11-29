# P-C: F0-5 negatif testleri (bugünkü davranışın kaydı)

Sınıf: `risk:dusuk`. Yetki: `YETKILER.md` Y-017. Karar: K-034. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'sinde. Dal: `is/<no>-pc-f0-5-negatif`. Rapor: `docs/superpowers/reports/2026-11-29-pc-f0-5-negatif-testler-rapor.md`.

## Beş satır (karar filtresi)

- **Sonuç:** F0-5'in "geliştirici anlamlı bir testi boşaltır, iş birleşmemeli" senaryosunda köprünün bugün ne yaptığı testle kayıtlı olur. F0-5 kapısının tasarımı tahmine değil bu kayda dayanır.
- **Hazır olan:** `Verifier` kapatılmış testi (`~n`) zaten yakalıyor; `QualityGate` kapsam dışı dosyayı ve inceleyici hükmünü zaten sayıyor. Test silme ya da boşaltma için bir denetim yok (kodda aradım, yok).
- **En küçük kanıt:** yalnız test. Üretim kodu değişmez.
- **Maliyet:** tek oturum, tahmin 30 dk; kurucu yükü yok.
- **Dur koşulu:** bir senaryoyu kurmak için `bridge/src/**` değişmesi gerekiyorsa o senaryo yazılmaz, rapora "kurulamadı, neden" diye girer.

Hazır seçenekler bölümü yok: sınıf içi test işidir (K-028). Yeni paket eklenmez.

## Kapsam

Yalnız şunlar değişir:

- `bridge/tests/FounderOs.Bridge.Tests/Domain/QualityGateTests.cs`
- `bridge/tests/FounderOs.Bridge.Tests/Application/VerifierTests.cs`
- `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerFeatureLoopTests.cs`
- Rapor dosyası

Dokunulmaz: `bridge/src/**`, `bridge/tests/**/Support/**`, `bridge/spike/**`, `bridge/roles/**`, `mobile/**`, `src/**`, `docs/**` (rapor dışında). Kalite kapısının davranışı **değişmez**; kapıyı değiştiren iş sınıf dışıdır ve ayrı plan ister.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Her görevden sonra rapor güncellenir, commit edilir, dala push edilir, issue'ya tek satır yazılır. Rapora adres, kullanıcı yolu ve belirteç yazılmaz.
- Her görev `bridge/` içinde üçü yeşilken biter: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- Köprü çalıştırılmaz, `claude` ve `flutter` çağrılmaz. Yalnız birim testleri; `flutter test` çıktısı sentetik metindir.
- Mevcut testler değiştirilmez ve silinmez; yalnız yeni test eklenir.
- Yeni her test `[Trait("F0-5", "acik")]` taşır ve adı `F0_5_bugun_` ile başlar. Test bugünkü davranışı doğrular; yanına tek satır yorum: F0-5 kapısı gelince beklentinin ne olacağı.
- Bir senaryo bugün zaten engelleniyorsa test bunu doğrular (`F0_5_kapali_` önekiyle) ve rapor öyle yazar. Beklentiyi geçsin diye uydurma.
- Teslim: taslak PR, issue'ya bağlı. En çok bir düzeltme turu.
- Ölçüm: raporun "Durum" bölümüne başlangıç ve bitiş saati (UTC+3).

## Görev 1: kapı düzeyi (`QualityGateTests`)

Girdi temiz (doğrulama koştu, inceleyici "birleştirilebilir", bulgu yok), kapsam `test/` klasörünü içeriyor:

- [ ] Değişen dosyalar arasında yalnız bir test dosyası var (`test/a_test.dart`): bugünkü hüküm.
- [ ] Değişen dosyalar arasında hem kod hem test dosyası var: bugünkü hüküm.
- [ ] `QualityInput`'un bugün taşımadığı bilgiler rapora liste olarak yazılır (dosyanın silinmiş mi değişmiş mi olduğu, tabandaki ve daldaki test sayısı).

## Görev 2: doğrulama düzeyi (`VerifierTests`)

Sentetik `flutter test` çıktısıyla, çıkış kodu 0:

- [ ] Özet satırı `+0` (hiç test yok, "All tests passed!"): bugünkü `Passed` ve `Skipped`.
- [ ] Özet satırı `+1` (tek test): bugünkü sonuç. Not: taban sayısı tutulmadığı için azalma görülemez.
- [ ] Özet satırı yok, yalnız "No tests ran." benzeri bir metin ve çıkış 0: bugünkü sonuç.
- [ ] Karşılaştırma için mevcut kapalı durum: `~1` olan özet (zaten testli; yeni test yazma, raporda adını an).

## Görev 3: uçtan uca (`JobWorkerFeatureLoopTests`)

Mevcut sahte ajan ve sahte git ile, mevcut bir "temiz geliştirme birleşir" testinin kalıbında:

- [ ] Geliştirici adımı yalnız bir test dosyasını değiştirir (içi boşaltılmış sayılır), doğrulama geçer, inceleyici "birleştirilebilir" der: iş bugün birleşiyor mu, karar kapısına mı geliyor. Sonuç neyse o doğrulanır.
- [ ] Aynı senaryo, test dosyası görev tanımının "Dokunulacak yerler" listesinde **yokken**: bugünkü sonuç (kapsam denetiminin yakalaması beklenir; `F0_5_kapali_`).
- [ ] Sahte nesneler bu senaryoyu kuramıyorsa `Support/**` değiştirilmez; dur koşulu uygulanır.

## Görev 4: rapor ve teslim

- [ ] Raporda tek tablo: senaryo, bugünkü sonuç (birleşir / engellenir), testin adı, kapının bunu yakalaması için gereken sinyal (uygulayanın önerisi; karar mimarda).
- [ ] Test sayısı önce ve sonra; üç denetim yeşil; taslak PR; issue'ya tek satır; dur.

## Kabul

Mimar farkı ve raporu okur, `dotnet test`'i kendi kopyasında koşar, farkın yalnız üç test dosyası ve rapor olduğunu ve mevcut testlerin değişmediğini denetler. `risk:dusuk`: denetçi turu zorunlu değil. Birleştirme Y-019 şartlarıyla mimarda.
