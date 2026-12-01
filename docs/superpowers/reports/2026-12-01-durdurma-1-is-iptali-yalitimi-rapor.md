# DURDURMA-1 iş iptali yalıtımı raporu

## Durum

Bitti. Taslak teslim, İlyas'ın kabulünü ve Y-027 şart 6 incelemesini bekliyor.

## Kaldığı yer

- Son biten görev: #197 sentetik regresyonu, `76eaef437222bbe678ee0a88f648b80742fa8ffe`.
- Taban: `f0477ca6dfd0e682d5fc67b64038edeb5b5dc8c7`. Plan ucu: `962d71180fd92861f91a85efa8ff1c00296b5485`. Onaylı plan blob’u: `80a8cfc93d6339c1e5d87b50fafb4d961ab2b008`.
- Bağımsız plan birleşmesi: `7e6f84f41d76d695bd2e3be71d6e72c8bd77c3f0`. Başlangıç ve devam öncesinde taban, Y-027 ortamı, kapasite ve tek yazan kaydı doğrulandı.
- Sıradaki: Claude CTO farkı inceler ve teslim ucunu kendi Windows kopyasında denetler. Uygulamada yarım iş yok.

## Denetimler

Codex Cloud `founder-os`, Debian 13.7 x86_64, .NET SDK `10.0.404`, çalışma zamanı `10.0.15`. Koşular yukarıdaki test commit’inin içeriğiyle `bridge/` altında yapıldı.

| Denetim | Sonuç | Geçti / başarısız / atlandı |
|---|---|---:|
| `dotnet restore --locked-mode` | Geçti | — |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata | — |
| Odaklı `dotnet test`, yeni regresyon ve `Cancel_during_run_cancels_job` | Geçti | 2 / 0 / 0 |
| `dotnet format --verify-no-changes --no-restore` | Geçti | — |
| `dotnet test FounderOs.Bridge.sln --no-build --no-restore` | Geçti | 1.245 / 0 / 3 |

Atlanan üç vaka mevcut `WindowsFact` testleridir. Odaklı koşu tam test koşusundan önce tamamlandı.

## Plandan sapmalar

Test kapsamı planla aynı kaldı. Test, ayrı ve süre sınırlı başlama sinyalleriyle A koşarken B’nin kuyrukta ve başlamamış olduğunu doğrular. B’nin iptali reddedilir. A’nın kabul edilen iptalinden sonra sonuç, sonuç olayı, kapı olayı ve sonraki iş yoktur. B koşarken A’ya yönelik eski iptal reddedilir. B’nin araştırması proje ve rol bazında bir kez koşar, sonucu saklanır ve olağan Scope kapısına ilerler.

## Sorunlar

İlk restore sırasında NuGet audit’in varsayılan HTTP önbelleği salt okunurdu. `NU1900` ve `NU1905` uyarıları iki projenin `project.assets.json` dosyasına kaydoldu ve uyarıları hata sayan derlemeyi durdurdu. Geçici önbellekle ilk yeniden deneme, restore önceki çıktıyı güncel saydığı için aynı kayıtları kullandı. Kurucunun devam talimatından sonra süreç için yazılabilir geçici `NUGET_HTTP_CACHE_PATH` seçildi ve `dotnet restore --locked-mode --force-evaluate` çalıştırıldı. NuGet audit verisi indirildi, iki proje dosyasında sıfır restore tanısı doğrulandı ve istenen denetimler geçti.

## Ertelenen bulgular

Global ve proje durdurma, gerçek süreç ağacının en çok beş saniyede kapanması, lease ve bütçe kanıtları kendi F0-6 kabul kapılarında izlenir.

## İlyas'tan beklenen

Y-027 şart 6 incelemesi sonrasında kabul.

## Mimara sorular

Açık soru yok.
