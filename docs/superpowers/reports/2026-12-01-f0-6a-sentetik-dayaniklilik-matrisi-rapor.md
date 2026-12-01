# F0-6a — Sentetik dayanıklılık ve duruş matrisi raporu

## Durum

**Takıldı.** A58 ön denetimi, kilitli restore, biçim denetimi ve derleme geçti. #223’teki onaylı test filtresi 0 test eşleştirdi. Yeniden başlatma ile iş başına iptal senaryolarının bu koşuya ait test sonucu açık.

## Kaldığı yer

- [#223](https://github.com/aktasilyas/founder-os/issues/223) · Y-027 · `is/223-f0-6a-sentetik-dayaniklilik-matrisi`.
- Son tamamlanan adım derleme. Tüm komutlar temiz kaynak SHA’sı `24ca390cee36d22e980be60cae2aab75e90cdfb9` üzerinde çalıştırıldı. Teslim farkı bu tek rapor dosyasıyla sınırlı.
- Onay bağı. Plan blobu `12b5a75c48ce420393a7f2ebafd4b7170e5dd1af`, kabul edilen plan commit’i `b9cea2d2793ccc8a12b368f8a4898f18a490a963`, bağımsız birleşme `ca3d8d3b3f2480dfe8e6f1d6d404eaf725956535`. Issue tabanı `a6f42ad8fd7926bac1c5be4e64620a14a1901929` ile koşulan kaynak arasında `bridge/` farkı yok. [Plan kabulü](https://github.com/aktasilyas/founder-os/pull/224#issuecomment-7322109025)
- Sıradaki adım, iki hedef yöntemi seçen filtre onaylanınca aynı denetim zincirini tekrar çalıştırmak.

## Plandan sapmalar

Dal, onaylı kaynak tabanından sonra ilerleyen `origin/main` üzerinden açıldı. Plan blobu, planın ana dala birleşmesi ve `bridge/` girdilerinin eşliği doğrulandı. Onaylı komutlar ve bayrakları aynen kullanıldı. Koşu başında Cloud ortamında hazır bulunan SDK ve NuGet paket dizini seçildi. .NET CLI’nin oturum dosyaları bu koşuya özel geçici dizine yazıldı. Test aşamasındaki sıfır eşleşme nedeniyle test kabulü açık kaldı.

## Sorunlar

Codex Cloud, Debian 13.7 (Linux), .NET SDK 10.0.404, test hedefi `net10.0`.

| Dizin | Komut | Çıkış | Gözlem |
|---|---|---:|---|
| Depo kökü | `bash bridge/tests/restore-preflight.sh` | 0 | A58, geçici HTTP önbelleği ile çözümdeki iki projeyi geri yükledi. Betiğin `--locked-mode --force-evaluate -warnaserror` bayrakları kullanıldı. |
| `bridge/` | `dotnet restore --locked-mode -warnaserror` | 0 | İki projenin geri yükleme girdileri günceldi. |
| `bridge/` | `dotnet format --verify-no-changes --no-restore` | 0 | Biçim denetimi geçti. |
| `bridge/` | `dotnet build --no-restore -warnaserror` | 0 | Derleme geçti. 0 uyarı, 0 hata. |
| `bridge/` | `dotnet test --no-build --no-restore --filter "FullyQualifiedName~JobWorkerFeatureLoopTests\|FullyQualifiedName~JobWorkerCancellationTests"` | 0 | 1 test derlemesi bulundu. Filtreye 0 test eşleşti. Çalışan 0, geçen 0, başarısız 0, atlanan 0. |

**O7 / A58.** İlk çağrı öncesinde Cloud’da hazır bulunan paket dizini `NUGET_PACKAGES=/workspace/.founder-os/nuget/packages` olarak seçildi. A58 betiği yazılabilir geçici HTTP önbelleğini kendi oluşturdu. Bu ayarla her iki restore ilk denemede geçti. Başarısız restore, yeniden deneme ve hata sonrası elle restore müdahalesi sayısı 0. Varsayılan paket dizini bu koşuda denenmedi.

**Açık engel.** VSTest, `No test matches the given testcase filter` yazdı. Filtredeki `JobWorkerFeatureLoopTests` ve `JobWorkerCancellationTests` kaynak dosyaların adlarıyla eşleşiyor. Her iki yöntem de `FounderOs.Bridge.Tests.Application.JobWorkerTests` adlı `partial` sınıfta tanımlı. Çıkış kodu 0 bu iki yöntemin çalıştığına kanıt sağlamıyor.

### Dayanıklılık ve duruş matrisi

İlk iki satır, kaynakta gözden geçirilen test düzeneklerini ve doğrulamaları gösterir. Bu koşuda ikisinin de yürütme sonucu açık. Duruş, süreç ve bütçe beklentileri [F0-6 kabul şartlarına](../specs/2026-11-26-revizyon-kararlari-design.md#L95) ve [iki kuyruk tasarımına](../specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md) dayanır.

| Senaryo | Beklenen sonuç | Bu SHA’da gözlenen kanıt ve sınırı |
|---|---|---|
| Doğrulama sürerken yeniden başlatma | `Running` doğrulama `Failed` olur, yeniden başlatma hatası kaydedilir, kalite sonucu ve düzeltme işi açılmaz. | Kaynak, doğrulama kaydını test deposunda `Running` yapıp tek bir worker başlatıyor. `RestartedMessage`, boş `Quality`, `AdvanceAsync` sonucunun boş olması ve iş sayısının 2 kalması doğrulanıyor. **Çalışmadı.** Gerçek çökme, süreç ağacı ve eşzamanlı çalışan ölçümü açık. [Yeniden başlatma testi](../../../bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerFeatureLoopTests.cs#L346) |
| İş başına iptal (#197) | Çalışan A işi iptal olur ve sonuç ya da ardıl aşama üretmez. Kuyruktaki B işi bir kez çalışır ve akışı sürer. | Kaynak, tek worker ve sahte ajan yürütücüsüyle A’nın iptalini, B beklerken iptal girişiminin reddini ve B’nin bir kez çalışıp sonucu yazarak `Scope/WaitingGate` aşamasına ulaşmasını doğruluyor. **Çalışmadı.** Canlı duruş kapsamı, yeni koşunun engellenmesi ve kapanma süresi açık. [İptal testi](../../../bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerCancellationTests.cs#L9) |
| Lease süresi dolmuş yazan | Eski sahip durum veya sonuç yazamaz. Güncel çit değerine sahip yazan ilerleyebilir. | **Açık.** Lease sona ermesi ve eski yazmanın reddi ölçülmedi. |
| İkinci çalışan | Çökme veya lease devrinde iş için aynı anda en fazla bir geçerli sahip yazabilir. | **Açık.** İki worker arasında sahiplik yarışı ölçülmedi. İptal testindeki A ve B aynı worker’ın ayrı işleridir. |
| Tekrar çağrıda yan etki | Aynı mantıksal işlemin yeniden çağrılması yan etkiyi veya ardıl iş kaydını çoğaltmaz. | **Açık.** Aynı çağrının yinelenmesi ölçülmedi. İptal edilmiş iş için ikinci iptal girişiminin kaynakta reddedilmesi yalnız o iptal yoluna ait bir doğrulamadır. |
| Global duruş | Etkin işler durur ve tüm projelerde yeni koşu talepleri reddedilir. | **Açık.** Global duruş veya yeni koşu reddi ölçülmedi. |
| Proje duruşu | Hedef projenin etkin işleri durur ve yeni koşuları reddedilir. Diğer projeler normal çalışır. | **Açık.** Proje düzeyinde duruş veya yeni koşu reddi ölçülmedi. Kaynaktaki iptal tek iş kimliğine uygulanıyor. |
| Süreç ağacının kapanışı | Duruştan sonra hedef süreç ağacında ≤5 saniye içinde canlı süreç kalmaz. | **Açık.** İşletim sistemi düzeyinde süreç ağacı ve geçen süre ölçülmedi. İptal düzeneğinin 15 saniyelik bekleme sınırı test senkronizasyonuna ait. |
| Bütçe aşımı | Sınırı aşan koşu durur ve bütçe kapısı kapalı kalır. | **Açık.** Bütçe rezervasyonu, aşımı ve ücret ölçülmedi. |

## Ertelenen bulgular

Canlı F0-6 ölçümü F0-2b/A54’e bağlı. Global ve proje düzeyinde yeni koşu reddi ile süreç ağacının ≤5 saniyede kapanması açık. Bağımsız aynı HEAD koşusu ve denetçi kabulü Y-031(3) teslim kapısında bekler.

## İlyas'tan beklenen

Sahip CTO’nun #223 için onaylı filtreyi iki gerçek yöntem adına bağlayan denetim düzeltmesini kaydetmesi. Uygulayıcı kaydı taslak PR ile teslim edilir.

## Mimara sorular

`[Uygulayan] CHALLENGE` — Onaylı filtre 0 test eşleştirdi. İki mevcut testin kapsamını doğrudan kodlayan öneri aşağıda. Bu koşunun komutları ve sayıları yukarıda kayıtlı.

```bash
dotnet test --no-build --no-restore --filter "FullyQualifiedName=FounderOs.Bridge.Tests.Application.JobWorkerTests.Verification_interrupted_by_a_restart_fails_without_quality_and_opens_no_fix|FullyQualifiedName=FounderOs.Bridge.Tests.Application.JobWorkerTests.Cancelling_running_job_does_not_cancel_next_projects_job"
```
