# BAKIM-1: köprü test paketi Linux'ta yeşil (üç test görünür atlanır, üçü taşınabilir olur)

Sınıf: `risk:dusuk` (yalnız test kodu; Windows'ta davranış değişmez). Yetki: `YETKILER.md` Y-027. Uygulayan: **Codex (Codex Cloud)**, tek görev. HAFIZA-2 (#130) birleştikten sonra başlar (aynı test projesi). Dal: Codex'in açtığı `is/<no>-bakim-1`. Rapor: `docs/superpowers/reports/2026-11-30-bakim-1-linux-test-uyumu-rapor.md`, PR içinde.

## Beş satır

- **Sonuç:** Codex ortamında (Linux) `dotnet test` sıfır başarısızlıkla biter. Gerçekten Windows komutu kullanan 3 test Linux'ta "atlandı" olarak görünür. Öteki 3 güvenlik testi (git kancaları, fsmonitor, çocuk süreç ortamı) Linux'ta da gerçekten koşar ve geçer. Windows'ta altısı da bugünkü gibi koşar.
- **Neden:** HAFIZA-1 raporu, tam paketin Linux'ta 6 testte düştüğünü gösterdi; değişikliksiz `main`'de de aynı. Bu yüzden her Codex teslimi "bilinen 6 hata" diye elle karşılaştırılıyor. Gelecekteki CI için de ön koşul.
- **En küçük kanıt:** Linux'ta `Failed: 0` ve `Skipped: 3`. Windows'ta (mimarın koşusu) `Skipped: 0` ve toplam test sayısı aynı.
- **Maliyet:** Codex'te tek görev, tahmin 15–30 dk. Kurucu yükü: görevi başlatmak.
- **Dur:** Sözleşme 3'teki testlerden biri test kodu düzeltildikten sonra da Linux'ta düşüyorsa üretimde gerçek bir fark olabilir. Atlama ekleme, üretim koduna dokunma; rapora yaz ve dur.

## Sözleşme

1. Yeni dosya `bridge/tests/FounderOs.Bridge.Tests/WindowsFactAttribute.cs`: `public sealed class WindowsFactAttribute : FactAttribute`. Kurucusunda `!OperatingSystem.IsWindows()` ise `Skip = "Yalnız Windows: <neden>"` olur. Gerekirse aynı biçimde `WindowsTheoryAttribute`. xUnit sürümü değişmez (2.5.3).
2. Yalnız şu üç testin `[Fact]`'i `[WindowsFact]` olur (gerçek Windows komutu: `cmd`, Windows `ping`); her birine tek satırlık neden yazılır:
   - `Infrastructure/ClaudeCliRunnerTests.Job_add_failure_throws_containment_exception`
   - `Infrastructure/ProcessCommandRunnerTests.Child_does_not_see_parent_canary_variable`
   - `Infrastructure/ProcessCommandRunnerTests.Timeout_kills_and_throws`
3. Şu üç güvenlik testi **atlanmaz**; yalnız test kodunda taşınabilir yapılır (denetçi `BAKIM-1/PLAN` T1, PR #132 yorum 7274124804):
   - `GitCliClientTests.Repository_hooks_do_not_run_for_bridge_operations` ve `Repo_fsmonitor_hook_does_not_run_for_bridge_operations`: kanca ve fsmonitor betikleri yazıldıktan sonra Windows dışında `File.SetUnixFileMode` ile çalıştırılabilir yapılır (`OperatingSystem.IsWindows()` koruması). Denetim adımı ("köprü dışında çalışmalı") Linux'ta da gerçekten geçer.
   - `GitCliClientTests.Git_child_does_not_see_parent_canary_variable`: `envdump` takma adı kabuğa göre biçim değiştirmeyen bir çıktı verir (ör. `!env`). Hem kanarya yokluğu hem `GIT_TERMINAL_PROMPT=0` doğrulaması korunur.
   - Neden tahmini Codex tarafından doğrulanır. Sorun test kodunda değil üretim kodundaysa üretim koduna dokunulmaz; dur ve rapora yaz.
4. Doğrulamaların anlamı değişmez. Üretim kodu değişmez. Mevcut `if (!OperatingSystem.IsWindows()) return;` örüntülerine dokunulmaz.

## Kapsam

Değişir: yeni `WindowsFactAttribute.cs`; `ClaudeCliRunnerTests.cs`, `ProcessCommandRunnerTests.cs`, `GitCliClientTests.cs` (yalnız sözleşme 3'teki üç testin betik izni ve `envdump` satırları); rapor.

Dokunulmaz: `bridge/src/**`, öteki testler, paket ve kilit dosyaları, `global.json`, yönetim belgeleri.

## Görevler

- [ ] **Görev 1, taban:** Linux'ta `dotnet test`. Düşen testlerin adlarını ve hatalarını rapora yaz; listenin yukarıdaki altıyla aynı olduğunu doğrula. Farklıysa dur.
- [ ] **Görev 2, öznitelik:** `WindowsFactAttribute` ve üç testte kullanımı.
- [ ] **Görev 2b, taşınabilirlik:** sözleşme 3'teki üç test; Linux'ta geçtiklerini göster.
- [ ] **Görev 3, teslim:** `dotnet restore --locked-mode`, `dotnet build -warnaserror`, `dotnet format --verify-no-changes`, `dotnet test`. Linux'ta beklenen: `Failed: 0`, `Skipped: 3`. Rapora komutlar ve son satırlar yazılır. PR açılır, birleştirilmez.

## Global Constraints

Kök `AGENTS.md` ve `bridge/AGENTS.md`. Sır yok, yeni paket yok, yalnız "Kapsam"daki dosyalar. En çok bir düzeltme turu; ikinci tur gerekirse iş Claude Code'a devredilir (K-046).

## Kabul

Mimar farkı okur ve Windows'ta tam paketi koşar (`Skipped: 0`, toplam aynı). `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme: Y-027 şart 6.
