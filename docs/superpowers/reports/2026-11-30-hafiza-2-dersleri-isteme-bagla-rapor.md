# HAFIZA-2 uygulama raporu

## Durum

Sürüyor.

## Kaldığı yer

Görev 0 `7ac3c9a` commit'inde tamamlandı. Görev 1 `06f93db` commit'inde tamamlandı. Görev 2 bu raporla aynı commit'te tamamlandı. Sırada Görev 3, teslim denetimleri var.

İşçi aktif ve arşivlenmiş projelerin geçmişinden sabit dersleri topluyor. Uygun iki aşamada da aynı kategorinin iki ayrı maddede tekrarlanmasıyla tek satır çıkıyor. Geçmiş okunamazsa o koşunun dersleri atılıyor ve uyarıya yalnız iş kimliği ile istisna türü yazılıyor.

## Doğrulama

Onaylı taban `f0edc31`, plan blob'u `39e60c666232a7185c89d50d0015d390702450ae`. Linux, .NET SDK `10.0.404`.

| Koşu | Geçen | Başarısız | Atlanan | Toplam |
| --- | ---: | ---: | ---: | ---: |
| Değişikliksiz taban | 1091 | 6 | 0 | 1097 |
| Görev 0 | 1108 | 6 | 0 | 1114 |
| Görev 1 | 1118 | 6 | 0 | 1124 |
| Görev 2 | 1121 | 6 | 0 | 1127 |
| Ders ve istem odaklı testler | 61 | 0 | 0 | 61 |

Görev 0–2'de kilitli geri yükleme, uyarıları hata sayan derleme ve biçim denetimi geçti. Altı testin adı ve hata mesajı tabanla eşleşti. Yalnız bir hata mesajında koşuya göre üretilen geçici klasör adı karşılaştırma dışında bırakıldı.

## Plandan sapmalar

Yok.

## Sorunlar

| Test | Taban ve iş dalındaki hata |
| --- | --- |
| `ClaudeCliRunnerTests.Job_add_failure_throws_containment_exception` | `ProcessContainmentException` beklendi. `cmd` bulunamadığı için `Win32Exception` oluştu. |
| `ProcessCommandRunnerTests.Child_does_not_see_parent_canary_variable` | `cmd` başlatılamadı (`Win32Exception`, `No such file or directory`). |
| `ProcessCommandRunnerTests.Timeout_kills_and_throws` | `TimeoutException` beklendi. `ping` bulunamadığı için `Win32Exception` oluştu. |
| `GitCliClientTests.Repository_hooks_do_not_run_for_bridge_operations` | `Denetim: hook'lar köprü dışında çalışmalı.` |
| `GitCliClientTests.Repo_fsmonitor_hook_does_not_run_for_bridge_operations` | `Denetim: core.fsmonitor betiği köprü dışında çalışmalı.` |
| `GitCliClientTests.Git_child_does_not_see_parent_canary_variable` | `Assert.Contains() Failure: Sub-string not found`. Beklenen `GIT_TERMINAL_PROMPT=0`. |

## Ertelenen bulgular

Linux'ta tabandan gelen altı altyapı testi kapsam dışında.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
