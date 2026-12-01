# C4 — Ders listesi üretici fikstürü

**İş ve sınıf.** #222, Platform Sprint 2, `risk:orta`, Y-027. Ortak üretici/tüketici sözleşmesi. Plan ve teslim denetçide, fixture yolu için iki CTO kapsam teyidi.

**Taban.** `JobWorkerPromptTests.Initial_prompts_include_only_repeated_fixed_lessons_from_active_and_archived_projects` bugünkü iç tüketimi ölçüyor. `CompanyMemory.Lessons`, tekrar için `(ProjectId, FeatureSeq)` çiftini kullanıyor. `LessonCategories.Of` sabit ders metnini üretiyor.

**Yazma kapsamı.** `docs/superpowers/reports/2026-12-01-c4-uretici-ders-fiksturu-rapor.md` ve `bridge/tests/FounderOs.Bridge.Tests/Fixtures/c4-lessons.v1.json`.

**Kabul.** Sentetik, sürümlü JSON fixture’da boş listeyi ve izinli bir dersin örneğini tanımla. Kaynak kimliğini mevcut proje/özellik çiftine bağla. Aynı özelliğin tekrarının eşiği tek başına geçmediğini ve ham bulgu metninin dışarı taşınmadığını ayrı örneklerle göster. Serileştirme şekli, kaynak gösterimi ve kategori değerleri ortak teyitten sonra sabitlenir. Üretici ve telefon tüketicisi aynı fixture sürümüne ve SHA’ya bağlanır.

**Denetim.** `bridge/` içinde `dotnet restore --locked-mode -warnaserror`, `dotnet format --verify-no-changes --no-restore`, `dotnet build --no-restore -warnaserror` ve `dotnet test --no-build --no-restore --filter "FullyQualifiedName~JobWorkerPromptTests|FullyQualifiedName~CompanyMemoryTests|FullyQualifiedName~LessonCategoriesTests"`. Rapor, test SHA’sını, ortamı, komutları ve sayıları içerir.

**Bağımlılık.** İki CTO fixture yolunu ve aynı sürümü GitHub’da teyit etmeden fixture uygulamasına geçilmez. `GET /api/memory/lessons` uygulaması, DTO, telefon ve iki ortak Domain dosyası kapsam dışı.
