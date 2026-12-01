# DURDURMA-1: iş iptalinin sıradaki işe taşınmaması

**Kapsam ve yetki.** P1, `risk:dusuk`, Y-027. Kurucunun başlatacağı tek Codex Cloud görevi. Yalnız `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerCancellationTests.cs` ve `docs/superpowers/reports/2026-12-01-durdurma-1-is-iptali-yalitimi-rapor.md`. [Issue #197](https://github.com/aktasilyas/founder-os/issues/197)

**Amaç.** Mevcut tek iş iptali davranışını iki sentetik proje ile sınamak. Kullanıcı iptali doğru işi bitirir. Kuyruktaki başka proje işinin koşusu ve sonucu etkilenmez.

## Kabul

1. Mevcut `JobWorkerTests` kısmi sınıfını yeni izinli dosyadan genişlet. Aynı `JobQueue`, `JobWorker`, `TempDb` ve `FakeAgentRunner` kullan. A ve B farklı projelerde araştırma işleridir. Sahte koşucu A ve B için ayrı başlama sinyali ve bekleme belirteci kullanır. Beklemeler için belirleyici sinyal ve takılmayı önleyen son süre kullan.
2. A koşarken B kuyruktadır. B için `TryCancel` reddedilir. A için `TryCancel` kabul edilir ve A `Cancelled` olur. A’nın sonuç gövdesi, kapı olayı ve sonraki işi oluşmaz.
3. B’nin sahte koşucusunun başladığını bekle. A için eski veya yinelenen `TryCancel` reddedilir. B’nin beklemesini kaldır. B bir araştırma koşusu ile `Done` olur ve sahte başarılı kapanışın sonucu saklanır. Mevcut iptal, sıra ve kurtarma testleri korunur.

## Denetim ve teslim

`bridge/` içinde `dotnet restore --locked-mode`, `dotnet build -warnaserror --no-restore`, `dotnet format --verify-no-changes --no-restore`, `dotnet test FounderOs.Bridge.sln --no-build --no-restore`. Tam testten önce yeni iptal regresyonuna ve mevcut tek iş iptali testine odaklı koşu yap. Rapora ortamı, SHA’ları ve geçti, başarısız, atlandı sayılarını yaz. Bir düzeltme turu. Taslak teslim PR’ı, Claude CTO’nun ayrı kopyada aynı SHA doğrulaması ve Y-027 şart 6.

Test kanıtı, süreç içindeki iş kimliği ve sıra davranışını kapsar. Global veya proje durdurma, yeni koşuyu reddetme, gerçek süreç ağacının en çok beş saniyede kapanması, lease ve bütçe ayrı F0-6 kanıtlarıdır.

[JobQueue](https://github.com/aktasilyas/founder-os/blob/0f3a6579a43e37bd7436998587450f0dd257e93c/bridge/src/FounderOs.Bridge/Application/JobQueue.cs) · [Mevcut işçi testleri](https://github.com/aktasilyas/founder-os/blob/0f3a6579a43e37bd7436998587450f0dd257e93c/bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerTests.cs) · [F0-6 kabulü](https://github.com/aktasilyas/founder-os/blob/0f3a6579a43e37bd7436998587450f0dd257e93c/docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md#L95)
