# HAFIZA-1 uygulama raporu

## Durum

Bitti. Mimarın incelemesi ve kendi kopyasındaki test koşusu bekleniyor.

## Kaldığı yer

Görev 1 SDK doğrulamasıyla tamamlandı (`d78b44a`). Görev 2'de sözleşme testleri yazıldı ve uygulama öncesi koşuldu. Görev 3'te `CompanyMemory.Lessons` eklendi (`bb3e7bd`). Görev 4'te doğrulamalar tamamlandı.

Eşit `At` değerlerinde gösterim için kırpılmış metinler arasından ordinal sıradaki ilk metin seçilir. Bu seçim, giriş sırası değiştiğinde de aynı sonucu verir.

## Ortam ve doğrulama

| Komut | Çıktının son satırı | Test sayısı |
| --- | --- | --- |
| `dotnet --version` (hazır SDK dizini PATH'e eklendikten sonra) | `10.0.404` | — |
| `dotnet test --filter FullyQualifiedName~CompanyMemoryTests` (uygulama öncesi) | `error CS0246: The type or namespace name 'LessonSource' could not be found` | 0 (derleme beklenen yerde durdu) |
| `dotnet restore --locked-mode` | `All projects are up-to-date for restore.` | — |
| `dotnet build -warnaserror` | `Time Elapsed 00:00:02.63` (0 uyarı, 0 hata) | — |
| `dotnet format --verify-no-changes` | Çıktı yok (çıkış kodu 0) | — |
| `dotnet test --no-restore --filter FullyQualifiedName~CompanyMemoryTests` | `Passed!  - Failed:     0, Passed:    10, Skipped:     0, Total:    10, Duration: 199 ms - FounderOs.Bridge.Tests.dll (net10.0)` | 10/10 geçti |
| `dotnet test` (iş dalı) | `Failed!  - Failed:     6, Passed:  1060, Skipped:     0, Total:  1066, Duration: 18 s - FounderOs.Bridge.Tests.dll (net10.0)` | 1060/1066 geçti |
| `dotnet test` (değişikliksiz `main`, `9bb06db`) | `Failed!  - Failed:     6, Passed:  1050, Skipped:     0, Total:  1056, Duration: 19 s - FounderOs.Bridge.Tests.dll (net10.0)` | 1050/1056 geçti |
| `dotnet test` (güncel `main`, `6ecb763`) | `Failed!  - Failed:     6, Passed:  1081, Skipped:     0, Total:  1087, Duration: 41 s - FounderOs.Bridge.Tests.dll (net10.0)` | 1081/1087 geçti |
| `dotnet test` (`6ecb763` üzerine HAFIZA-1 uygulanmış hâli) | `Failed!  - Failed:     6, Passed:  1091, Skipped:     0, Total:  1097, Duration: 20 s - FounderOs.Bridge.Tests.dll (net10.0)` | 1091/1097 geçti |

MA-1 birleştikten sonra planın blob SHA'sı ve kapsam klasörleri yeniden denetlendi. HAFIZA-1'in iki kod dosyasını güncel `main` üzerine uygulayan geçici kopyada `dotnet restore --locked-mode`, `dotnet build -warnaserror` (0 uyarı, 0 hata) ve `dotnet format --verify-no-changes` geçti. Tam pakette aynı altı hata iki güncel kopyada da tekrarlandı.

## Plandan sapmalar

Görev 2 ve 3 aynı commit'te. Uygulama öncesi derleme hatası doğrulandıktan sonra testler çalışan uygulamayla birlikte commit'lendi.

## Sorunlar

İlk SDK denemesi `dotnet: command not found` ile sonuçlandı. Ortamdaki hazır SDK dizini komutun PATH'ine eklenince sürüm doğrulandı.

İlk geri yükleme salt okunur NuGet HTTP önbelleği nedeniyle `NU1900` (`Read-only file system`) ve `NU1905` uyarıları verdi. `NUGET_HTTP_CACHE_PATH` yazılabilir bir dizine ayarlandı ve `dotnet restore --locked-mode --force` ile eski sonuç temizlendi. Ardından kilitli geri yükleme ve uyarıları hata sayan derleme geçti.

Tam pakette aşağıdaki altı altyapı testi hem iş dalında hem değişikliksiz tabanda aynı hatayla sonuçlandı.

| Test | Hata |
| --- | --- |
| `ClaudeCliRunnerTests.Job_add_failure_throws_containment_exception` | `Win32Exception`, `cmd` başlatılamadı (`No such file or directory`). |
| `ProcessCommandRunnerTests.Child_does_not_see_parent_canary_variable` | `Win32Exception`, `cmd` başlatılamadı (`No such file or directory`). |
| `ProcessCommandRunnerTests.Timeout_kills_and_throws` | `Win32Exception`, `ping` başlatılamadı (`No such file or directory`). |
| `GitCliClientTests.Repository_hooks_do_not_run_for_bridge_operations` | `Denetim: hook'lar köprü dışında çalışmalı.` |
| `GitCliClientTests.Repo_fsmonitor_hook_does_not_run_for_bridge_operations` | `Denetim: core.fsmonitor betiği köprü dışında çalışmalı.` |
| `GitCliClientTests.Git_child_does_not_see_parent_canary_variable` | `Assert.Contains() Failure: Sub-string not found`, beklenen `GIT_TERMINAL_PROMPT=0`. |

## Ertelenen bulgular

Tam pakette iki dalda da görülen altyapı hataları HAFIZA-1 kapsamı dışında.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
