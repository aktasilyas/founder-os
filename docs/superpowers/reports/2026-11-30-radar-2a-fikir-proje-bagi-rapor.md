# RADAR-2a uygulama raporu

## Durum

Bitti. Mimar incelemesi ve Windows test koşusu bekleniyor.

## Kaldığı yer

Görev 1 şema ve depo değişiklikleriyle tamamlandı (`6ee74bc`). Görev 2 API değişiklikleri ve testleriyle tamamlandı (`2497d6f`). Görev 3 teslim doğrulaması bu rapor commit'inde tamamlandı.

## Doğrulama

- Başlangıç (`46e2560`, Linux): 1124 geçti, 3 atlandı, 0 başarısız (1127 toplam).
- Görev 1, uygulamadan önce: göç testlerinde 9 başarısızlık (`Expected: 6`, `Actual: 5`), 18 geçiş. Depo testleri yeni parametre ve özellik eklenmeden önce `CS1739` ve `CS1061` ile derlenmedi.
- Görev 1, uygulamadan sonra: derleme ve biçim denetimi geçti. Tam pakette 1127 geçti, 3 atlandı, 0 başarısız (1130 toplam).
- v5 göç testi, projeleri, işleri, olayları, yol haritasını ve hedefleri göç öncesi ve sonrasında karşılaştırır. Yeni sütun mevcut projelerde `NULL` kalır. `foreign_key_check` temizdir.
- Görev 2, uygulamadan önce: API testlerinde 19 başarısızlık, 2 geçiş (21 toplam). Eşzamanlı istekler iki `201` üretiyordu.
- Görev 2, uygulamadan sonra: derleme ve biçim denetimi geçti. Tam pakette 1148 geçti, 3 atlandı, 0 başarısız (1151 toplam).
- Eşzamanlı isteklerde bir `201` ve bir `409 ideaHasProject` ile tek proje, tek ilk araştırma işi ve tek klasör doğrulandı. Teklik `CreateLock` ile tek köprü sürecinde sağlanır. `sourceIdeaId` opak bir bağdır.

Son Linux doğrulaması .NET SDK 10.0.404 ile `bridge` klasöründe yapıldı.

| Komut | Sonuç |
| --- | --- |
| `dotnet restore --locked-mode` | Geçti. |
| `dotnet build -warnaserror` | Geçti. 0 uyarı, 0 hata. |
| `dotnet format --verify-no-changes` | Geçti. |
| `dotnet test FounderOs.Bridge.sln` | 1148 geçti, 3 atlandı, 0 başarısız (1151 toplam). Başlangıca göre 24 yeni test. |

Linux'ta görünen üç atlama, başlangıç koşusundaki testlerle aynı.

- `ClaudeCliRunnerTests.Job_add_failure_throws_containment_exception`
- `ProcessCommandRunnerTests.Timeout_kills_and_throws`
- `ProcessCommandRunnerTests.Child_does_not_see_parent_canary_variable`

## Plandan sapmalar

Taze veritabanı gömülü v5 başlangıç şemasını kurar ve aynı transaction içinde `V5ToV6` ile v6'yı tamamlar. Sütun tanımı `Migrations.cs` içindedir.

## Sorunlar

SDK PATH'e eklenince `dotnet: command not found` giderildi. Geri yüklemedeki `NU1900` (`Read-only file system`) ve `NU1905` uyarıları, NuGet HTTP önbelleği için geçici yazılabilir bir dizin kullanılıp `dotnet restore --locked-mode --force` ile geri yükleme yenilenince giderildi.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
