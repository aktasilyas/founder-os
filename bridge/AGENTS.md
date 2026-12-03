# Founder OS köprü — ajan kuralları

`bridge/` altında çalışan her ajan bu kurallara uyar; kök `AGENTS.md` ve `docs/yonetim/ISLETIM.md` de geçerlidir. Geri yükleme, derleme ve test komutunun tek kaynağı `.github/ci/kopru.ps1` betiğidir; aşağıdaki komut tablosu açıklamadır, betikle çelişirse betik geçerlidir. Tasarım kayıtları (ajan takımı ilk dilim, şirket süreci) arşivdedir ve yetki kaynağı değildir.

## Komutlar (`bridge/` içinde)

| Ne | Komut |
|---|---|
| Biçim | `dotnet format --verify-no-changes` |
| Derleme | `dotnet build -warnaserror` |
| Test | `dotnet test` |
| Çalıştır | `dotnet run --project src/FounderOs.Bridge` |

Bir görev bu üçü (biçim, derleme, test) yeşilken commit ile biter. Commit: `tür(bridge): özet`, İngilizce, küçük harf.

## Katmanlar (tek proje, klasörle ayrılır)

- `Domain/` saf C#: kayıtlar, durum geçişleri. ASP.NET, SQLite, `Process`, saat bilmez; zamanı parametre alır.
- `Application/` arayüzler (`IJobStore`, `IAgentRunner`, `IClock`) ve iş akışı (`JobWorker`, `EventHub`, `StreamJsonParser`).
- `Infrastructure/` gerçeklemeler: SQLite, `claude` süreci.
- `Api/` uç noktalar; yalnız `Application` çağırır.

## Kurallar

1. Her durum değişikliği ile olay kaydı aynı transaction'dadır. `events` güncellenmez, silinmez.
2. Durum yazması okuduğu durumu yeniden denetler (`WHERE status = @from`); 0 satır etkilenirse çakışma döner, üzerine yazılmaz.
3. Kapıdaki karar (onay, düzelt, ret) yalnız `POST /api/jobs/{id}/decision` isteğinden gelir. Ajan çıktısı durumu kapıdan öteye taşımaz. Kapı olmayan geçişleri köprünün kuralları yapar (`Pipeline`, `QualityGate`, `FixBudget`); ajan çıktısı tek başına bir geçişi tetiklemez: kendiliğinden birleştirme için doğrulamanın geçmesi ve köprünün kendi denetimleri de gerekir, ve yalnız proje deposunun `main` dalına yapılır.
4. Çocuk sürece `ANTHROPIC_API_KEY` geçirilmez; koşular abonelik girişiyle çalışır. `--bare` ve `bypassPermissions` kullanılmaz.
5. Belirteç, anahtar ve parola repoya, olay kaydına ve günlüklere yazılmaz.
6. `projectId` dosya yoluna girmeden önce doğrulanır; çalışma klasörü `ProjectsRoot` dışına çıkamaz.
7. Süreç girdi ve çıktısı UTF-8'dir (BOM'suz).
8. Yeni NuGet paketi: ad, sürüm, neden, lisans rapora yazılır. Onaylı: `Microsoft.Data.Sqlite`, `xunit`, `Microsoft.AspNetCore.Mvc.Testing`, `Microsoft.NET.Test.Sdk`, `xunit.runner.visualstudio`.
9. `bridge/roles/`, `bridge/templates/` ve `bridge/sonraki/` dosyalarını yalnız mimar değiştirir. Uygulayan ajan bir planın açıkça istediği taşımayı yapar, içeriğe dokunmaz.
10. Koşular yalıtılmıştır: `--safe-mode --restricted --setting-sources "" --strict-mcp-config --disable-slash-commands` (gerekçeler `bridge/spike/K2.md`); bu bayraklardan biri çıkarılmaz. Her aşamanın araç kümesi `--tools` ile sabitlenir; izin kuralları (`--allowedTools`) yalnız izin isteyen çağrıları açar. Commit, dal ve birleştirme işlemlerini ajan değil köprü yapar; proje depolarına uzak depo eklenmez.
11. Her ajan koşusu modelini `--model` ile alır; takma ad koda yazılmaz, `BridgeOptions.Models` içinden gelir. Düzeltme turlarının sınırı tek yerdedir (`FixBudget`); sınırı aşan döngü yazılmaz.
