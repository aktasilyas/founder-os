# F0-4a — Sentetik onay sözleşmesi matrisi

**İş ve sınıf.** #221, Platform Sprint 2, `risk:orta`, Y-027. F0-4 kimlik/onay kapısına bağlı sentetik ölçüm. Plan ve teslim denetçide.

**Taban.** `PairEndpointsTests.Right_code_returns_token_without_authorization_and_then_is_spent` eşleştirme kodunun bir defa kullanılmasını ölçüyor. `JobEndpointsTests.Local_decision_is_rejected_without_touching_the_job` ve `Revise_with_note_reruns_the_stage_with_the_note_and_second_decision_is_409` mevcut karar yolunu ölçüyor.

**Yazma kapsamı.** `docs/superpowers/reports/2026-12-01-f0-4a-sentetik-onay-matrisi-rapor.md`.

**Kabul.** Rapora mevcut eşleştirme ve karar testlerinin komutunu ve sonucu yaz. Sentetik matriste geçerli, süresi geçmiş, parametresi veya artefakt özeti değişmiş, tekrarlanan ve ajan kaynaklı onay için beklenen durum ve yan etkiyi belirt. Mevcut testin kanıtlamadığı her satır açık kalsın. İmzalı isteğin üreticisi ve telefon tüketicisi için ortak sözleşme kapısını kaydet.

**Denetim.** `bridge/` içinde `dotnet restore --locked-mode -warnaserror`, `dotnet format --verify-no-changes --no-restore`, `dotnet build --no-restore -warnaserror` ve `dotnet test --no-build --no-restore --filter "FullyQualifiedName~PairEndpointsTests|FullyQualifiedName~JobEndpointsTests"`. Rapor, test SHA’sını, ortamı, komutları ve sayıları içerir.

**Bağımlılık.** Kimlik, cihaz ve ağ ayarları ile `Api/Contracts.cs` ve üretim onay yolu kapsam dışı. F0-4 uygulaması bağımsız sözleşme ve güvenlik incelemesine bağlı.
