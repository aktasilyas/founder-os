# F0-6a — Sentetik dayanıklılık ve duruş matrisi

**İş ve sınıf.** #223, Platform Sprint 2, `risk:orta`, Y-027. F0-6 kurtarma ve duruş kapısına bağlı sentetik ölçüm. Plan ve teslim denetçide.

**Taban.** `JobWorkerTests.Verification_interrupted_by_a_restart_fails_without_quality_and_opens_no_fix` yeniden başlatma zincirini, #197’den `JobWorkerTests.Cancelling_running_job_does_not_cancel_next_projects_job` iş başına iptali ölçüyor.

**Yazma kapsamı.** `docs/superpowers/reports/2026-12-01-f0-6a-sentetik-dayaniklilik-matrisi-rapor.md`.

**Kabul.** Rapora mevcut yeniden başlatma ve iptal testlerini aynı SHA’da, çalıştırma sonucu ve kanıt sınırıyla yaz. Lease süresi dolmuş yazan, ikinci çalışan, tekrar çağrıda yan etki, global/proje duruşu ve süreç ağacı kapanışı için ayrı satırlar tut. Beklenen sonucu testin kanıtından ayır. ≤5 saniye ve yeni koşunun engellenmesi canlı ölçüm yoksa açık kalır.

**Denetim.** `bridge/` içinde `dotnet restore --locked-mode -warnaserror`, `dotnet format --verify-no-changes --no-restore`, `dotnet build --no-restore -warnaserror` ve `dotnet test --no-build --no-restore --filter "FullyQualifiedName=FounderOs.Bridge.Tests.Application.JobWorkerTests.Verification_interrupted_by_a_restart_fails_without_quality_and_opens_no_fix|FullyQualifiedName=FounderOs.Bridge.Tests.Application.JobWorkerTests.Cancelling_running_job_does_not_cancel_next_projects_job"`. Denetimin geçmesi için filtre iki hedef testi çalıştırmalı ve ikisi de geçmeli. Sıfır eşleşme, çıkış kodu 0 olsa bile başarısız denetim sayılır. Rapor, test SHA’sını, ortamı, komutları ve sayıları içerir.

**Bağımlılık.** Üretim worker’ı, süreç çalıştırma, veritabanı şeması, lease/çit ve duruş sözleşmesi değişikliği kapsam dışı. Gerçek F0-6 ölçümü F0-2b/A54’e bağlı.
