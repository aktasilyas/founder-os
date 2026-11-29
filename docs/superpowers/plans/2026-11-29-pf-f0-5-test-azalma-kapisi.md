# P-F: F0-5 test azalma kapısı (boşaltılmış test kendiliğinden birleşmez)

Sınıf: **sınıf dışı** (`risk:yuksek`): kalite kapısının etkili davranışını değiştirir. Yetki: Y-017 **kapsamaz**; `YETKILER.md`'de işe özel satır gerekir (kurucu onayı). Uygulayan: Claude Code (Opus 5.5), tek oturum, kendi worktree'sinde; oturumu kurucu başlatır (Seçenek A). Dal: `is/<no>-pf-f0-5-test-azalma`. Rapor: `docs/superpowers/reports/2026-11-29-pf-f0-5-test-azalma-kapisi-rapor.md`.

Bu plan `main`'e girse de yetki satırı ve `durum:onayli` olmadan uygulanmaz.

## Beş satır (karar filtresi)

- **Sonuç:** geliştirici ajan bir testi siler ya da boşaltırsa iş kendiliğinden birleşmez, İlyas'ın kararına gelir; hiç test koşmayan ya da özeti okunamayan doğrulama geçmiş sayılmaz. Kapı yalnız sıkılaşır; bugün engellenen hiçbir şey serbest kalmaz.
- **Neden şimdi:** P-C bu açığı yedi testle kaydetti (`[Trait("F0-5", "acik")]`): `test/` görev kapsamındayken boşaltılmış test kendiliğinden birleşiyor. Gözetimsiz çalışma kapısının (F0-1…F0-6) parçası.
- **En küçük kanıt:** P-C'nin "bugün" testlerinden beşi ters döner (aşağıda adlarıyla); uçtan uca senaryoda iş birleşmez, kapıda bekler.
- **Maliyet:** tek oturum, tahmin 60–90 dk; kurucu yükü: yetki PR'ını birleştirmek, oturumu başlatmak, teslim PR'ını birleştirmek.
- **Dur koşulu:** değişiklik aşağıdaki dört dosyanın dışında üretim kodu gerektiriyorsa (şema, olay türü, mobil sözleşme, rol metni) yapılmaz; rapora yazılır ve durulur.

## Hazır seçenekler (K-028)

- Mevcut kod yeter: `IGitClient.ReadAtMergeBaseAsync` taban içeriği okuyor; `Verifier` özet satırını zaten ayrıştırıyor; `QualityGate` saf ve bulgu listesi üretiyor. Yeni paket, yeni araç yok.
- `flutter test --reporter json` (kesin sayım): ertelendi. Doğrulama komutunu ve çıktı biçimini değiştirir, gerçek `flutter` koşusuyla ölçüm ister (köprü çalıştırma yasağı sürüyor).
- Taban test sayısını saklamak (`main`'deki son başarılı doğrulama): ertelendi. Kalıcı durum ve şema ister. Bu yüzden `F0_5_bugun_single_test_passes` **açık kalır**.

## Tasarım

1. **Doğrulama (`Verifier`).** `flutter test` adımı çıkış 0 ile bittiğinde özet satırı okunamıyorsa ya da koşan test sayısı (`+n`) 0 ise adım başarısızdır. `VerifyStep` koşan test sayısını taşır; `Describe` iki yeni durumu Türkçe adlandırır ("başarısız (koşan test yok)", "başarısız (özet okunamadı)").
2. **Kapı (`QualityGate`).** `QualityInput` yeni bir liste alır: değişen her test dosyası (`test/` altında, `_test.dart` ile biten) için yol, tabandaki ve daldaki test sayısı (dosya yoksa 0). Sayım saf bir işlevdir (`Domain/Docs`): `test(` ve `testWidgets(` çağrılarının metinsel sayısı. Herhangi bir dosyada sayı azaldıysa bulgu: `Test azaldı: <yol> (<önce> → <sonra>)`; **düzeltilebilir değildir**, iş birleştirme kapısında İlyas'ı bekler. Liste verilmezse (varsayılan boş) davranış bugünküyle aynıdır.
3. **Bağlama (`JobWorker`).** Kalite girdisi kurulurken değişen test dosyaları için taban içerik `ReadAtMergeBaseAsync` ile, dal içeriği mevcut okuma yoluyla alınır.

Bilinen sınırlar (rapora ve koda yorum olarak yazılır, kapatılmaz): sayım metinseldir (`group`, döngüyle üretilen test, yorum satırındaki `test(` yanlış sayılabilir); testi başka dosyaya taşımak azalma görünür ve İlyas'a gelir (kapalı yöne hata); gövdesi anlamsızlaştırılmış test (`expect(true, isTrue)`) yakalanmaz, o inceleyicinin işidir.

## Kapsam

Yalnız şunlar değişir:

- `bridge/src/FounderOs.Bridge/Application/Verifier.cs`
- `bridge/src/FounderOs.Bridge/Domain/QualityGate.cs`
- `bridge/src/FounderOs.Bridge/Domain/Docs/` altında tek yeni dosya (test sayımı)
- `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (yalnız kalite girdisinin kurulduğu blok)
- `bridge/tests/FounderOs.Bridge.Tests/**` (yeni testler; P-C testlerinin ters çevrilmesi; sahte nesnelerde gereken en dar ek)
- Rapor dosyası

Dokunulmaz: `bridge/AGENTS.md`, `bridge/roles/**` (rol metinleri değişmez), veritabanı şeması ve migration, olay türleri, HTTP sözleşmesi, `mobile/**`, `src/**`, `bridge/spike/**`, kilit ve yapılandırma dosyaları. Kapsam denetimi, paket denetimi ve inceleyici hükmü mantığı değişmez.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Her görevden sonra rapor, commit, push, issue'ya tek satır. Rapora adres, kullanıcı yolu ve belirteç yazılmaz.
- Her görev `bridge/` içinde dördü yeşilken biter: `dotnet restore --locked-mode`, `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- Önce test: her davranış için önce kırmızı test, sonra kod.
- Köprü çalıştırılmaz, `claude` ve `flutter` çağrılmaz; `flutter test` çıktıları sentetik metindir.
- Mevcut testler silinmez ve gevşetilmez. Ters çevrilen her P-C testinde `[Trait("F0-5", "acik")]` → `[Trait("F0-5", "kapali")]`, ad `F0_5_bugun_…` → `F0_5_kapali_…`, yanındaki yorum güncellenir. Bunların dışında kırılan mevcut test olursa (ör. sentetik çıktısında özet satırı olmayan bir test) çıktı gerçek `flutter test` biçimine getirilir; dosya ve test adı rapora yazılır; beşten fazlaysa dur.
- Teslim: taslak PR. En çok bir düzeltme turu. Ölçüm: başlangıç ve bitiş saati rapora.

## Görev 1: doğrulama boş koşuyu geçirmez

- [ ] `VerifierTests`: `F0_5_bugun_zero_tests_passes` ve `F0_5_bugun_no_summary_line_with_exit_zero_passes` ters çevrilir (adım ve rapor başarısız). Yeni: `+3` geçer; `+3 ~1` bugünkü gibi kapatılmış testten düşer; çıkış 1 bugünkü gibi düşer.
- [ ] `Verifier`: tasarım madde 1. `F0_5_bugun_single_test_passes` değişmez (açık kalır).

## Görev 2: test sayımı ve kapı

- [ ] Sayım işlevi ve testleri: boş metin 0; iki `test(` ve bir `testWidgets(` 3; `latest(`, `mytest(` sayılmaz.
- [ ] `QualityGateTests`: yeni testler (azalma → geçmez, düzeltilebilir değil, bulgu metni; eşit ve artış → geçer; silinen dosya 3 → 0 geçmez; liste boş → bugünkü davranış). `F0_5_bugun_only_a_test_file_changed_passes` ve `F0_5_bugun_code_and_test_file_changed_passes`: test sayısı azalan girdilerle ters çevrilir.
- [ ] `QualityGate` ve `QualityInput`: tasarım madde 2.

## Görev 3: bağlama ve uçtan uca

- [ ] `JobWorker`: tasarım madde 3.
- [ ] `JobWorkerFeatureLoopTests.F0_5_bugun_emptied_test_in_scope_merges_on_its_own` ters çevrilir: iş birleşmez, kapıda bekler, bulgu "Test azaldı". `F0_5_kapali_emptied_test_outside_the_task_scope_blocks_automatic_merge` değişmeden yeşil kalır.

## Görev 4: teslim

- [ ] Dört denetim yeşil; test sayısı önce ve sonra; F0-5 tablosu rapora (senaryo, önce, sonra, test adı), açık kalan `single_test` satırıyla.
- [ ] Rapora "mimara": açık kalan iki konu (taban sayısının saklanması; gerçek `flutter test` ile özetsiz çıkış 0 oluşuyor mu ölçümü).
- [ ] Taslak PR; issue'ya tek satır; dur.

## Kabul

Mimar farkı ve raporu okur; kendi kopyasında dört denetimi koşar; farkın kapsam içinde kaldığını, kapının hiçbir yerde gevşemediğini (bulgu yalnız eklenir) ve ters çevrilmeyen mevcut testlerin gevşetilmediğini denetler. Aynı SHA için denetçi ACCEPT'i şarttır. Birleştirme kurucuda (sınıf dışı; Y-019 kapsamaz).
