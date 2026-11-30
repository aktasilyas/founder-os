# BAKIM-1 Linux test uyumu raporu

## Durum

Bitti. Mimarın Windows koşusu ve kabulü bekleniyor.

## Kaldığı yer

Görev 1, `main` tabanı `c6f9016b2892decbdf3e2868c5503e1c01b287db` üzerinde tamamlandı (`bbca88e`). Görev 2 `7cdf8bf`, Görev 2b `31c4bee` ile tamamlandı. Görev 3'ün Linux doğrulaması `31c4bee` üzerinde yapıldı ve bu rapor güncellemesiyle kayda geçti.

## Görev 1 — Linux tabanı

Codex Cloud Linux ortamında .NET SDK `10.0.404` ve Git `2.56.1` kullanıldı. `bridge/` içindeki `dotnet test --logger 'console;verbosity=normal'` çalıştırması `Test Run Failed.` ile bitti. Sonuç 6 başarısız, 1.121 başarılı, 0 atlanan ve toplam 1.127 testti. Başarısız testlerin listesi planla birebir eşleşti.

| Test | Hata |
| --- | --- |
| `ClaudeCliRunnerTests.Job_add_failure_throws_containment_exception` | `Assert.Throws() Failure: Exception type was not an exact match`. Beklenen `ProcessContainmentException`, alınan `Win32Exception` (`cmd`: `No such file or directory`). |
| `ProcessCommandRunnerTests.Child_does_not_see_parent_canary_variable` | `Win32Exception` (`cmd`: `No such file or directory`). |
| `ProcessCommandRunnerTests.Timeout_kills_and_throws` | `Assert.Throws() Failure: Exception type was not an exact match`. Beklenen `TimeoutException`, alınan `Win32Exception` (`ping`: `No such file or directory`). |
| `GitCliClientTests.Repository_hooks_do_not_run_for_bridge_operations` | `Denetim: hook'lar köprü dışında çalışmalı.` |
| `GitCliClientTests.Repo_fsmonitor_hook_does_not_run_for_bridge_operations` | `Denetim: core.fsmonitor betiği köprü dışında çalışmalı.` |
| `GitCliClientTests.Git_child_does_not_see_parent_canary_variable` | `Assert.Contains() Failure: Sub-string not found`. Beklenen `GIT_TERMINAL_PROMPT=0`. |

Linux'ta yeni betik dosyasının kipinde çalıştırma biti bulunmadığı `stat` ile görüldü. Git'in takma adı temiz bir örnek ortamda denendi. `!set; :` ile `GIT_TERMINAL_PROMPT='0'`, `!env` ile `GIT_TERMINAL_PROMPT=0` yazdırıldı.

## Görev 2 — Windows özniteliği

Üç Windows komutu testi `WindowsFact` özniteliğini kullanıyor. Linux'taki filtreli koşuda xUnit üçünü de `Yalnız Windows:` gerekçeleriyle `[SKIP]` olarak gösterdi. Sonuç `Test Run Successful.`, `Total tests: 3`, `Skipped: 3`. Uyarıları hata sayan derleme ve biçim denetimi geçti.

## Görev 2b — Git testleri

Linux'ta depo kancaları ve fsmonitor betiğine dosya sahibinin çalıştırma biti eklendi. İki testin köprü içindeki engelleme ve köprü dışındaki çalıştırma doğrulamaları geçti. `envdump` için Linux'ta `!env`, Windows'ta mevcut `!set; :` kullanılır. Git çocuk sürecinde hem kanaryanın yokluğu hem `GIT_TERMINAL_PROMPT=0` doğrulandı.

Üç testi seçen `dotnet test --no-build --filter … --logger 'console;verbosity=normal'` koşusu her birini adıyla `Passed` olarak gösterdi. Sonuç `Test Run Successful.`, `Total tests: 3`, `Passed: 3`. Uyarıları hata sayan derleme ve biçim denetimi geçti.

## Görev 3 — Linux teslim doğrulaması

Komutlar `bridge/` dizininde aşağıdaki sırayla çalıştırıldı. Dördü de çıkış kodu 0 ile bitti. Tablodaki geri yükleme satırında mutlak yol kısaltıldı.

| Komut | Son çıktı |
| --- | --- |
| `dotnet restore --locked-mode` | `Restored …/FounderOs.Bridge.Tests.csproj (in 336 ms).` |
| `dotnet build -warnaserror` | `Build succeeded.`, `0 Warning(s)`, `0 Error(s)`, `Time Elapsed 00:00:11.70` |
| `dotnet format --verify-no-changes` | Çıktı yok. |
| `dotnet test` | `Passed!  - Failed:     0, Passed:  1124, Skipped:     3, Total:  1127, Duration: 20 s - FounderOs.Bridge.Tests.dll (net10.0)` |

Tam koşuda atlanan üç test Görev 2'deki Windows komutu testleriydi. Toplam 1.127 test, Linux tabanıyla aynı. Windows kabul koşusunda mimar `Skipped: 0` ve toplam 1.127 testi doğrulayacak.

## Plandan sapmalar

Yok.

## Sorunlar

Hazır .NET SDK dizini komutun PATH'ine eklendi. Taban koşusunun geri yüklemesinde NuGet HTTP önbelleği salt okunur olduğu için `NU1900` (`Read-only file system`) ve `NU1905` uyarıları görüldü. `NUGET_HTTP_CACHE_PATH` yazılabilir bir geçici dizine ayarlanıp `dotnet restore --locked-mode --force` çalıştırılınca uyarılar giderildi.

Test çıktısında sonuç satırından sonra `VSTEST_ARTIFACTS_DIRECTORY environment variable was not found, falling back to a user-private temporary directory.` bildirimi yer aldı. Test komutu başarıyla tamamlandı.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
