# P-F: F0-5 test azalma kapısı (boşaltılmış test kendiliğinden birleşmez)

Sürüm: r2 (denetçi `GRUP2/PLAN` T1, PR #75 yorum 7258503969 sonrası).

Sınıf: **sınıf dışı** (`risk:yuksek`): kalite kapısının etkili davranışını değiştirir. Yetki: Y-017 **kapsamaz**; `YETKILER.md`'de işe özel satır gerekir (kurucu onayı). Uygulayan: Claude Code (Opus 5.5), tek oturum, kendi worktree'sinde; oturumu kurucu başlatır (Seçenek A). Dal: `is/<no>-pf-f0-5-test-azalma`. Rapor: `docs/superpowers/reports/2026-11-29-pf-f0-5-test-azalma-kapisi-rapor.md`.

Bu plan `main`'e girse de yetki satırı ve `durum:onayli` olmadan uygulanmaz.

## Beş satır (karar filtresi)

- **Sonuç:** geliştirici ajan bir testi siler, boşaltır ya da dosyasını yeniden adlandırıp azaltırsa iş kendiliğinden birleşmez ve düzeltme turuna da girmez, İlyas'ın kararına gelir; hiç test koşmayan ya da özeti okunamayan doğrulama geçmiş sayılmaz. Kapı yalnız sıkılaşır.
- **Neden şimdi:** P-C bu açığı kaydetti (`[Trait("F0-5", "acik")]`): `test/` görev kapsamındayken boşaltılmış test kendiliğinden birleşiyor. Gözetimsiz çalışma kapısının (F0-1…F0-6) parçası.
- **En küçük kanıt:** P-C'nin "bugün" testlerinden beşi ters döner; gerçek git ile kurulan geçici depoda "yeniden adlandır ve azalt" karşı örneği yakalanır; azalma başka düzeltilebilir bulguyla birlikteyken sonuç yine kapıdır.
- **Maliyet:** tek oturum, tahmin 90–120 dk; kurucu yükü: yetki PR'ını birleştirmek, oturumu başlatmak, teslim PR'ını birleştirmek.
- **Dur koşulu:** değişiklik aşağıdaki kapsamın dışında üretim kodu gerektiriyorsa (şema, olay türü, mobil sözleşme, rol metni, `FixBudget`, `Pipeline`) yapılmaz; rapora yazılır ve durulur.

**Bu dilim F0-5'in kabulü değildir.** Tam atlatma direnci sağlamaz; aşağıdaki sınırlar açık kalır.

## Hazır seçenekler (K-028)

- Mevcut kod yeter: git ile taban okuma, özet satırı ayrıştırma ve saf kapı zaten var. Yeni paket, yeni araç yok.
- `flutter test --reporter json` (kesin sayım) ve taban test sayısının saklanması (`main`'deki son başarılı doğrulama): **ertelendi** (denetçi: DEFER). İlki gerçek `flutter` koşusu, ikincisi kalıcı durum ve şema ister. Bu yüzden `F0_5_bugun_single_test_passes` açık kalır.

## Tasarım

1. **Doğrulama (`Verifier`).** `flutter test` adımı çıkış 0 ile bittiğinde yalnız **nihai özet** geçerlidir: çıktının son dolu satırı özet biçiminde olmalı ve başarı kapanışını taşımalıdır (biçim `bridge/spike/K5.md` Adım 4 ve mevcut testlerden okunur; ara ilerleme satırı nihai özet sayılmaz). Adım şu durumlarda başarısızdır: özet yok ya da bozuk; `+n` okunamıyor ya da sayı taşıyor; `+0`; `-n` > 0; `~n` > 0 (bugünkü davranış). `VerifyStep` koşan test sayısını taşır; `Describe` yeni durumları Türkçe adlandırır.
2. **Değişen test yolları (`IGitClient`, `GitCliClient`).** Yeni bir okuma: taban ile dal arasında değişen yollar **yeniden adlandırma algılaması kapalı** ve durum harfiyle (eklendi, değişti, silindi), NUL ayraçlı çıktıdan (tırnaklı yol sorunu olmasın). Böylece yeniden adlandırmanın eski yolu "silindi" olarak görünür. İçerik yalnız git nesnelerinden okunur (taban: birleşme tabanı; dal: dalın ucu); çalışma klasöründen dosya okunmaz, bağ izlenmez. "Yol o commit'te yok" ile "okuma hatası" ayrılır.
3. **Kapı (`QualityGate`).** `QualityInput` yeni bir liste alır: her değişen test dosyası (yol `/` ile normalize; `test/` altında ve `_test.dart` ile biten) için yol, taban ve dal test sayısı ya da "ölçülemedi". Sayım saf işlevdir (`Domain/Docs`): `test(` ve `testWidgets(` çağrılarının metinsel sayısı. Durum harfine göre var olması gereken taraf okunamadıysa sonuç "ölçülemedi"dir; 0 sayılmaz. Bulgular: `Test azaldı: <yol> (<önce> → <sonra>)`, `Test sayısı ölçülemedi: <yol>`.
4. **Baskınlık.** Bu iki bulgudan biri varsa hüküm **düzeltilebilir değildir**, başka düzeltilebilir bulgu (inceleyici reddi, kapsam dışı dosya, onaysız paket) olsa bile: `QualityVerdict.Fixable` false döner, `FixBudget.Decide` kapıya gider. Azalma yokken davranış bugünküyle birebir aynıdır. Gerekçe: düzeltme turu açılırsa geliştirici ajan sayıyı tutturmak için boş test ekleyebilir.
5. **Bağlama (`JobWorker`).** Kalite girdisi kurulurken liste madde 2'deki okumalarla doldurulur. Okuma istisnası kapıyı geçirmez: ilgili yol "ölçülemedi" olur.

Bilinen sınırlar (rapora ve koda yorum olarak yazılır, kapatılmaz): sayım metinseldir (yorum ya da dizgi içindeki `test(`, `group`, döngüyle üretilen test yanlış sayılır); gövdesi boşaltılmış ya da anlamsızlaştırılmış test sayıyı düşürmez ve yakalanmaz; testi başka dosyaya taşımak azalma görünür ve İlyas'a gelir (kapalı yöne hata); tek testin koştuğu durumda tabana göre azalma doğrulamada görülmez.

## Kapsam

Yalnız şunlar değişir:

- `bridge/src/FounderOs.Bridge/Application/Verifier.cs`
- `bridge/src/FounderOs.Bridge/Application/IGitClient.cs`, `bridge/src/FounderOs.Bridge/Infrastructure/GitCliClient.cs` (yalnız yeni salt okunur okumalar; mevcut yöntemlerin davranışı değişmez)
- `bridge/src/FounderOs.Bridge/Domain/QualityGate.cs`
- `bridge/src/FounderOs.Bridge/Domain/Docs/` altında tek yeni dosya (test sayımı)
- `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (yalnız kalite girdisinin kurulduğu blok)
- `bridge/tests/FounderOs.Bridge.Tests/**` (yeni testler; P-C testlerinin ters çevrilmesi; sahte nesnelerde gereken en dar ek)
- Rapor dosyası

Dokunulmaz: `bridge/AGENTS.md`, `bridge/roles/**`, `Domain/FixBudget.cs`, `Domain/Pipeline.cs`, `Domain/QualityVerdict.cs`, veritabanı şeması ve migration, olay türleri, HTTP sözleşmesi, `mobile/**`, `src/**`, `bridge/spike/**`, kilit ve yapılandırma dosyaları. Kapsam denetimi, paket denetimi ve inceleyici hükmü mantığı; git'in yazan yöntemleri değişmez.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Her görevden sonra rapor, commit, push, issue'ya tek satır. Rapora adres, kullanıcı yolu ve belirteç yazılmaz.
- Her görev `bridge/` içinde dördü yeşilken biter: `dotnet restore --locked-mode`, `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- Önce test: her davranış için önce kırmızı test, sonra kod.
- Köprü çalıştırılmaz, `claude` ve `flutter` çağrılmaz; `flutter test` çıktıları sentetik metindir. Gerçek git yalnız testin kendi oluşturduğu geçici depoda kullanılır (mevcut `GitCliClient` testlerinin yöntemi).
- Mevcut testler silinmez ve gevşetilmez. Ters çevrilen her P-C testinde `[Trait("F0-5", "acik")]` → `[Trait("F0-5", "kapali")]`, ad `F0_5_bugun_…` → `F0_5_kapali_…`, yanındaki yorum güncellenir. Bunların dışında kırılan mevcut test olursa (ör. sentetik çıktısında nihai özet olmayan bir test) çıktı gerçek `flutter test` biçimine getirilir; dosya ve test adı rapora yazılır; beşten fazlaysa dur.
- Teslim: taslak PR. En çok bir düzeltme turu. Ölçüm: başlangıç ve bitiş saati rapora.

## Görev 1: doğrulama boş ya da bozuk koşuyu geçirmez

- [ ] `VerifierTests`: `F0_5_bugun_zero_tests_passes` ve `F0_5_bugun_no_summary_line_with_exit_zero_passes` ters çevrilir. Yeni sentetik örnekler, hepsi çıkış 0: nihai özet `+3` geçer; `+0`, özet yok, bozuk özet, taşan sayı, `-1` içeren özet, `~1` içeren özet ve yalnız ara ilerleme satırıyla biten çıktı geçmez. Çıkış 1 bugünkü gibi düşer.
- [ ] `Verifier`: tasarım madde 1. `F0_5_bugun_single_test_passes` değişmez (açık kalır).

## Görev 2: değişen test yolları ve git okuması

- [ ] Gerçek git ile geçici depo testleri: eklenen, değişen, silinen dosya doğru durumla döner; yeniden adlandırılan dosyanın eski yolu "silindi", yenisi "eklendi" döner; boşluk ve ASCII dışı karakterli yol bozulmadan döner; olmayan yol "yok", geçersiz başvuru hata verir.
- [ ] `IGitClient`, `GitCliClient`: tasarım madde 2. Yol ve başvuru argümanları mevcut `PathArg` ve `RefArg` denetiminden geçer.

## Görev 3: test sayımı ve kapı

- [ ] Sayım işlevi ve testleri: boş metin 0; iki `test(` ve bir `testWidgets(` 3; `latest(`, `mytest(` sayılmaz.
- [ ] `QualityGateTests`: azalma → geçmez, düzeltilebilir değil, bulgu metni; eşit ve artış → geçer; silinen dosya 3 → 0 geçmez; "ölçülemedi" geçmez ve düzeltilebilir değil; liste boş → bugünkü davranış. **Karışık bulgu:** azalma + inceleyici reddi, azalma + kapsam dışı dosya → `Fixable` false ve `FixBudget.Decide` sonucu `Gate`; aynı girdiler azalma olmadan bugünkü gibi `Fix`. `F0_5_bugun_only_a_test_file_changed_passes` ve `F0_5_bugun_code_and_test_file_changed_passes`: test sayısı azalan girdilerle ters çevrilir.
- [ ] `QualityGate` ve `QualityInput`: tasarım madde 3 ve 4.

## Görev 4: bağlama ve uçtan uca

- [ ] `JobWorker`: tasarım madde 5.
- [ ] `JobWorkerFeatureLoopTests.F0_5_bugun_emptied_test_in_scope_merges_on_its_own` ters çevrilir: iş birleşmez, düzeltme turu açılmaz, kapıda bekler, bulgu "Test azaldı". `F0_5_kapali_emptied_test_outside_the_task_scope_blocks_automatic_merge` yeni beklentiyle güncellenir (bugün düzeltme turu açılıyor; baskınlık kuralıyla kapıda bekler) ve bu değişiklik rapora ayrıca yazılır.
- [ ] Karşı örnek (gerçek git, geçici depo): test dosyası yeniden adlandırılır ve testleri azaltılır, başka bir test dosyası değişmeden kalır; kapı girdisinde eski yol azalma olarak görünür ve hüküm geçmez.

## Görev 5: teslim

- [ ] Dört denetim yeşil; test sayısı önce ve sonra; F0-5 tablosu rapora (senaryo, önce, sonra, test adı), açık kalan `single_test` satırı ve bilinen sınırlarla.
- [ ] Rapora "mimara": ertelenen iki konu (taban sayısının saklanması; gerçek `flutter test` ve JSON raporlayıcı ölçümü).
- [ ] Taslak PR; issue'ya tek satır; dur.

## Kabul

Mimar farkı ve raporu okur; kendi kopyasında dört denetimi koşar; farkın kapsam içinde kaldığını, kapının hiçbir yerde gevşemediğini (bulgu yalnız eklenir, `Fixable` yalnız true'dan false'a döner) ve ters çevrilmeyen mevcut testlerin gevşetilmediğini denetler. Aynı SHA için denetçi ACCEPT'i şarttır. Birleştirme kurucuda (sınıf dışı; Y-019 kapsamaz).
