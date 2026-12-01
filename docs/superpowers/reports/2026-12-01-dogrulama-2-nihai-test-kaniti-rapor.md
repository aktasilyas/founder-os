# DOĞRULAMA-2 nihai test kanıtı raporu

## Durum

Bitti. Y-027 şart 6 uyarınca bağımsız teslim incelemesi ve aynı PR ucunda Windows doğrulaması bekleniyor. [Issue #179](https://github.com/aktasilyas/founder-os/issues/179)

## Kaldığı yer

Doğrulanan `origin/main` tabanı `64e8a0aec55e6057d910d194ca14787644c9d492`. Ortamın hazır `work` kopyası `a88aa5f6ded1d416cea927c26ba83b00bae04686` ucundaydı. `is/179-dogrulama-2-nihai-test-kaniti` dalı onaylı tabandan ayrı ve temiz bir çalışma ağacında açıldı.

Plan blob’u `2822920f46d1be474d2ffa61999c933b9f23e2c3`, onaylı commit `9f58fc53a7d52193e26bd9dd3fbd1245643eb819`, bağımsız plan birleşmesi `aae0a6d4678f413d1eb43b2cb9074f48e50e2388`. Üç ağaçtaki plan blob’u eşleşti ve birleşmenin tabanın atası olduğu doğrulandı. [Plan PR #181](https://github.com/aktasilyas/founder-os/pull/181) · [Denetçi kabulü](https://github.com/aktasilyas/founder-os/pull/181#issuecomment-7303069998)

Platform kuyruğunda #179, 2/3 sırasında. #176’nın Codex Cloud oturumu kapandı. Bu görev için ikinci yazan, uygulama dalı veya açık uygulama PR’ı bulunmadı. Ayrık `mobile/` kapsamındaki #171 ile birlikte iki yazan sınırı içinde kalındı. [Tek yazan kaydı](https://github.com/aktasilyas/founder-os/issues/6#issuecomment-7304073922)

Test değişikliğinin commit’i `6c2f6450a4e5aeecb819fe133079befa4c8e0cbc`, denetlenen `bridge/` ağacı `ae8fc3cf303e6a9e8c1ccc32bc25fc7416492f14`. Sonraki commit bu raporu ekler. Sıradaki adım, Claude CTO’nun aynı teslim ucunu kendi kopyasında denetlemesi.

## Kabul matrisi

Her vakada `FakeCommandRunner` test adımına çıkış 0 döndürür. Sahte komut çağrılarının tam sırası ve rapordaki adımlar birlikte doğrulanır.

| Sentetik çıktı | Doğrulanan davranış |
|---|---|
| CRLF, ilerleme, geçerli `+3` özeti, sondaki boş satırlar | Rapor geçer, `TestsRan=3`. APK dördüncü çağrıdır ve bir kez çalıştırılır. |
| Olumlu özetten sonra uyarı | Rapor başarısızdır, `Missing` ve `TestsRan=null`. Son çağrı `flutter test`. |
| Olumlu özetten sonra ilerleme | Rapor başarısızdır, `Missing` ve `TestsRan=null`. Son çağrı `flutter test`. |
| Nihai özet `+3 ~1 -2` | Rapor başarısızdır, `Failures`, `TestsRan=3`, `Skipped=1` ve `FailedTests=2`. Markdown başarısızlık gerekçesini ve atlama sayısını taşır. Son çağrı `flutter test`. |

## Ortam ve denetimler

Codex Cloud `founder-os`, Debian GNU/Linux 13.7 x86_64, .NET SDK `10.0.404`. Ortamda tek bağlı depo `aktasilyas/founder-os`, kaynak dal `main`. Çalışan ve yayımlanmış ortam sürümleri eşleşti. Kısıtlı ağ uygulandı. Paket yöneticileri ön ayarına ek olarak `api.nuget.org`, `builds.dotnet.microsoft.com`, `dot.net`, `dotnetcli.azureedge.net` ve `www.nuget.org` tanımlıydı. Yapılandırılmış ortam değişkeni, sır veya giden erişim kimliği sayısı sıfırdı. [Y-027](https://github.com/aktasilyas/founder-os/blob/64e8a0aec55e6057d910d194ca14787644c9d492/docs/superpowers/YETKILER.md#L19)

Dört denetimin sonucu 4 geçti, 0 başarısız, 0 atlandı. Komutlar `bridge/` içinde çalıştırıldı.

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build --no-restore` | Geçti |

Odaklı koşuda çözüm testi komutuna `--filter FullyQualifiedName~FounderOs.Bridge.Tests.Application.VerifierTests` eklendi ve bu koşu tam çözümden önce tamamlandı.

| Test koşusu | Geçti | Başarısız | Atlandı | Toplam |
|---|---:|---:|---:|---:|
| Odaklı `VerifierTests` | 44 | 0 | 0 | 44 |
| Tam çözüm | 1.234 | 0 | 3 | 1.237 |

Linux’ta atlanan Windows testleri `Job_add_failure_throws_containment_exception`, `Timeout_kills_and_throws` ve `Child_does_not_see_parent_canary_variable`.

## Plandan sapmalar

Planın dört sentetik vakası uygulandı. Fark, `VerifierTests.cs` ve bu raporla sınırlı.

## Sorunlar

İlk restore, NuGet denetiminin salt okunur varsayılan HTTP önbelleğine yazamaması nedeniyle `NU1900` ve `NU1905` üretti. İlk derleme, uyarıları hata saydı. Yazılabilir geçici önbellek seçilince artımlı restore eski tanıları yeniden gösterdi. Önbellek yolunu yalnız komuta verip `dotnet restore --locked-mode --force` ile tanılar yenilendi. Ardından dört plan komutu ve odaklı koşu temiz tamamlandı. NuGet denetimi açık kaldı.

VSTest, `VSTEST_ARTIFACTS_DIRECTORY` ayarı için geçici dizine döndüğünü bildirdi. Her iki test komutu da başarılı çıkış koduyla tamamlandı.

## Ertelenen bulgular

A55’in tek-test vakası odaklı koşuda yer alıyor. İlk gözetimli gerçek Flutter koşusu ve test sayısındaki tabana göre azalmayı yakalama, A55’in açık kapsamındadır. [A55 kaydı](https://github.com/aktasilyas/founder-os/blob/64e8a0aec55e6057d910d194ca14787644c9d492/docs/superpowers/ACIK-KONULAR.md#L32)

## İlyas’tan beklenen

Bağımsız inceleme sonrasında teslim kararı.

## Mimara sorular

Açık soru yok.
