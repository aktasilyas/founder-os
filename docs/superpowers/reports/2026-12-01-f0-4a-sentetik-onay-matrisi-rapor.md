# F0-4a · Sentetik onay sözleşmesi matrisi (#221)

## Durum

Bitti — İlyas'ın kabulünü bekliyor. Teslim ucunda denetçinin bağımsız kabulü ve Claude CTO'nun bağımsız koşusu bekleniyor. F0-4 imzalı onay kabulü açık.

## Kaldığı yer

- Onaylı plan commit'i `b9cea2d2793ccc8a12b368f8a4898f18a490a963`, plan blob'u `bbb2b28b60ed2aa45008f61bd244a5153c4bca93`, bağımsız plan birleşmesi `ca3d8d3b3f2480dfe8e6f1d6d404eaf725956535`. [Issue #221](https://github.com/aktasilyas/founder-os/issues/221) · [Plan PR #224](https://github.com/aktasilyas/founder-os/pull/224)
- Test edilen SHA `f5e714b9b9016672ee2f068bbc29d50a088f7314`. Issue'daki taban `79e101d5a82bd0a3fdc7e0c2eb95dcb8d2a0743a` ile arasında yalnız #208'in raporu eklendi. `bridge/` farkı boş ve plan blob'u eşleşiyor.
- Son iş, hedefli test koşusu ve matrisi içeren bu raporun `is/221-f0-4a-sentetik-onay-matrisi` dalındaki teslimidir. Aşağıdaki koşu rapor commit'inin ebeveynine aittir. Sıradaki adım teslim ucunda bağımsız inceleme ve koşudur.

## Denetimler

Codex Cloud `founder-os`, Debian GNU/Linux 13 x86_64, .NET SDK `10.0.404`, .NET ve ASP.NET Core çalışma zamanı `10.0.15`. Komutlar aynı SHA'nın temiz çalışma ağacında aşağıdaki sırayla koşuldu. Kurulu SDK ve paket önbelleği komut oturumunda `PATH` ve `NUGET_PACKAGES` ile seçildi.

| Dizin | Komut | Gözlenen sonuç |
|---|---|---|
| Depo kökü | `bash bridge/tests/restore-preflight.sh` | A58 ilk koşuda geçti, iki proje restore edildi, çıkış 0. |
| `bridge/` | `dotnet restore --locked-mode -warnaserror` | İki proje günceldi, çıkış 0. |
| `bridge/` | `dotnet format --verify-no-changes --no-restore` | Geçti, çıkış 0. |
| `bridge/` | `dotnet build --no-restore -warnaserror` | Geçti, 0 uyarı, 0 hata. |
| `bridge/` | `dotnet test --no-build --no-restore --filter "FullyQualifiedName~PairEndpointsTests\|FullyQualifiedName~JobEndpointsTests"` | 32 geçti, 0 başarısız, 0 atlandı. Çıkış 0. |

**O7.** Mevcut A58 betiği geçici yazılabilir NuGet HTTP önbelleğiyle kilitli restore'u yeniden değerlendirdi. Aynı SHA'daki bu koşuda gözlenen elle restore müdahalesi 0.

## Mevcut testlerin kanıtı

| Test | Ölçülen davranış |
|---|---|
| `Right_code_returns_token_without_authorization_and_then_is_spent` | Doğru eşleştirme koduyla ilk istek HTTP 200 ve köprü belirtecini aldı. Sonraki eşleştirme isteği HTTP 403 aldı. [PairEndpointsTests](https://github.com/aktasilyas/founder-os/blob/f5e714b9b9016672ee2f068bbc29d50a088f7314/bridge/tests/FounderOs.Bridge.Tests/Api/PairEndpointsTests.cs#L19) |
| `Local_decision_is_rejected_without_touching_the_job` | Yerel kararlar kapalıyken yetkili test istemcisinin yerel onay isteği HTTP 403 aldı. İş `waitingGate` durumunda kaldı, olay sayısı değişmedi. [JobEndpointsTests](https://github.com/aktasilyas/founder-os/blob/f5e714b9b9016672ee2f068bbc29d50a088f7314/bridge/tests/FounderOs.Bridge.Tests/Api/JobEndpointsTests.cs#L210) |
| `Research_is_done_then_scope_waits_at_gate_and_approval_is_final` | Kapsam onayı HTTP 200 ile işi `approved` durumuna taşıdı. Aynı işte sonraki ret kararı HTTP 409 aldı. İlk durum ve karar notu korundu. [JobEndpointsTests](https://github.com/aktasilyas/founder-os/blob/f5e714b9b9016672ee2f068bbc29d50a088f7314/bridge/tests/FounderOs.Bridge.Tests/Api/JobEndpointsTests.cs#L158) |
| `Revise_with_note_reruns_the_stage_with_the_note_and_second_decision_is_409` | Notlu düzeltme HTTP 200 ve `revised` döndürdü, kullanıcı olayını yazdı ve aynı aşamayı notla bir kez daha çalıştırdı. İlk işe ikinci düzeltme HTTP 409 aldı ve iş sayısı artmadı. [JobEndpointsTests](https://github.com/aktasilyas/founder-os/blob/f5e714b9b9016672ee2f068bbc29d50a088f7314/bridge/tests/FounderOs.Bridge.Tests/Api/JobEndpointsTests.cs#L398) |

Bugünkü `DecisionRequest` alanları `Approve`, `Note` ve `Action`. Yerel karar denetimi bağlantı adresini değerlendiriyor. İşin `waitingGate` durumundan geçebilmesi mevcut karar yolunu ölçüyor. Bu testlerde cihaz imzası, onay süresi, nonce, işlem parametresi ve artefakt özeti doğrulaması çalıştırılmadı. [Karar DTO'su](https://github.com/aktasilyas/founder-os/blob/f5e714b9b9016672ee2f068bbc29d50a088f7314/bridge/src/FounderOs.Bridge/Api/Contracts.cs#L21) · [Karar ucu](https://github.com/aktasilyas/founder-os/blob/f5e714b9b9016672ee2f068bbc29d50a088f7314/bridge/src/FounderOs.Bridge/Api/JobEndpoints.cs#L43)

## Sentetik imzalı onay matrisi

Her satır, F0-4 için beklenen sözleşme davranışıdır. Retler için HTTP kodu ve hata gövdesi ortak sözleşmede belirlenecek. [F0-4 ve P0 kabul şartları](https://github.com/aktasilyas/founder-os/blob/f5e714b9b9016672ee2f068bbc29d50a088f7314/docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md#L93)

| Vaka | Beklenen durum | Beklenen yan etki | F0-4 kanıtı |
|---|---|---|---|
| Geçerli | Etkin cihazın doğrulanan imzası, geçerlilik süresi, kullanılmamış nonce, hedef işlem ve özet eşleşir. Bekleyen onay bir kez kabul edilir. | Onay tüketilir. Onaylı durum geçişi ve başarı kaydı bir kez oluşur. Yalnız onaya bağlı işlem başlatılabilir. | **Açık.** Bugünkü HTTP 200, mevcut iş kararı yoluna aittir. |
| Süresi geçmiş | Süresi dolmuş onay reddedilir. Bekleyen durum korunur. | İşlem başlamaz, başarı kaydı oluşmaz. | **Açık.** İmzalı onayın süre sınırı ölçülmedi. |
| İşlem parametresi değişmiş | Onaydan sonra parametre değişirse istek reddedilir. Bekleyen durum korunur. | Değiştirilmiş işlem başlamaz, başarı kaydı oluşmaz. | **Açık.** İmzanın parametrelere bağı ölçülmedi. |
| Artefakt özeti değişmiş | Onaydan sonra artefakt özeti değişirse istek reddedilir. Bekleyen durum korunur. | Farklı artefaktla işlem başlamaz, başarı kaydı oluşmaz. | **Açık.** İmzanın artefakt özetine bağı ölçülmedi. |
| Tekrarlanan | Tüketilmiş imzalı onayın yeniden gönderimi reddedilir. İlk karar korunur. Eşzamanlı iki gönderimde en çok biri kabul edilir. | İkinci durum geçişi, işlem veya başarı kaydı oluşmaz. | **Açık.** Eşleştirme kodunun tek kullanımı ve iş durumunun HTTP 409 vermesi, imzalı onayın yeniden kullanımını ölçmüyor. |
| Ajan kaynaklı | Yetkili cihaz onayı olmayan ajan isteği, çıktısı veya durum kaydı işlemi onaylayamaz. Yetkili onay beklenir. | İşlem başlamaz ve geçerli cihaz onayı kaydı oluşmaz. | **Açık.** Yerel isteğin HTTP 403 alması, güvenilir cihaz kimliğini veya ajanın kimliğini doğrulamıyor. |

## Ortak sözleşme kapısı

İmzalı onay isteği için ayrı bir F0-4 sözleşme issue'su açılıp sürümlü örnek üzerinde anlaşılması gerekiyor. Codex CTO üreticinin sözleşmesini ve sentetik fixture'ı, Claude CTO telefon tüketicisinin aynı sürüm ve aynı SHA'daki uyum koşusunu sahiplenir. İki CTO kendi tarafını onaylar ve tek yazan kaydedilir. Ortak DTO, uç nokta veya fixture değişikliği o issue'da açık yazma kapsamı ister. F0-4 uygulaması bağımsız sözleşme ve güvenlik incelemesine bağlıdır. [Ortak sözleşme kuralı](https://github.com/aktasilyas/founder-os/blob/f5e714b9b9016672ee2f068bbc29d50a088f7314/docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md#L52)

## Plandan sapmalar

Issue'daki O7 şartı uyarınca dört plan komutundan önce A58 betiği aynı SHA'da çalıştırıldı. Yazma kapsamı bu raporla sınırlı kaldı.

## Sorunlar

VSTest, `VSTEST_ARTIFACTS_DIRECTORY` tanımlı olmadığı için geçici dizine döndüğünü bildirdi. Test koşusu çıkış 0 ile tamamlandı.

## Ertelenen bulgular

Matrisin altı satırı açık. Cihaz kaydı, iptal ve döndürme, cihaz kaybından kurtarma, ağ ve üretim onay yolu F0-4'ün ayrı incelemelerine bağlı.

## İlyas'tan beklenen

Bağımsız teslim incelemesi ve koşusundan sonra kabul.

## Mimara sorular

Açık soru yok.
