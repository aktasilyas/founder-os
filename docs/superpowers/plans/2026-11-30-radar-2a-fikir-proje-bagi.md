# RADAR-2a: fikir ile proje arasında kalıcı bağ (köprü)

Sınıf: `risk:orta` (şema geçişi v5 → v6; API alanı eklenir, var olan alan değişmez). Yetki: `YETKILER.md` Y-027. Uygulayan: **Codex (Codex Cloud)**, tek görev. Dal: Codex'in açtığı `is/<no>-radar-2a`. Rapor: `docs/superpowers/reports/2026-11-30-radar-2a-fikir-proje-bagi-rapor.md`, PR içinde.

## Beş satır

- **Sonuç:** Proje açma isteği isteğe bağlı `sourceIdeaId` alır, köprü onu projeyle saklar ve proje listesinde ve ayrıntısında döner. Aynı fikirden arşivlenmemiş bir proje varsa ikinci proje açılmaz: 409, kural `ideaHasProject`, var olan projenin kimliğiyle.
- **Neden:** RADAR-1 (#126) "go" fikirden proje açmayı bağladı, ama bağ kalıcı değil (planı: "fikir ile proje arasında kalıcı bağ bu dilimde yok"). Düğme proje açıldıktan sonra da durur; aynı fikirden ikinci proje açılır, aktif proje sınırından (2) bir yer daha gider. Ana akışın (fikir → ekip → ürün) en küçük açık eksiği budur.
- **En küçük kanıt:** API ve göç testleri yeşil; alanı göndermeyen istemci bugünkü davranışı görür (var olan testler değişmeden geçer).
- **Maliyet:** Codex'te tek görev, tahmin 30–45 dk. Kurucu yükü: görevi başlatmak.
- **Sonraki dilim (bu işin dışında):** RADAR-2b, telefon: "Projeye dönüştür" `sourceIdeaId` gönderir; fikrin aktif projesi varsa düğme "Projeye git" olur. Claude Code işi; sözleşme bu plandır.

## Sözleşme

1. **İstek:** `CreateProjectRequest`'e son alan olarak `string? SourceIdeaId = null`. Geçerli değer: yok ya da `null`, ya da 1–64 karakter, yalnız `A-Z a-z 0-9 - _`. Öteki her değer (boş dize dahil) 400, yeni ileti `ApiMessages.InvalidSourceIdea` ("Fikir kimliği geçersiz."). Doğrulama öteki alan denetimleriyle aynı yerde, kilitten önce.
2. **Çift proje:** `CreateLock` içinde, kimlik denetiminden (`IdTaken`) sonra ve aktif proje sınırından önce: `SourceIdeaId` doluysa ve `ListProjectsAsync` (arşivlenmemiş projeler) içinde aynı değerli bir proje varsa 409 döner, gövde yeni kayıt `IdeaHasProjectResponse(string Error, string Rule, string ProjectId)`: `Error = ApiMessages.IdeaHasProject` ("Bu fikirden açılmış bir proje var."), `Rule = "ideaHasProject"`, `ProjectId` var olan projenin kimliği. Klasör kurulmaz, kayıt yazılmaz. `overrideReason` bu denetimi aşmaz. Arşivlenmiş proje engel değildir.
3. **Model:** `Project` kaydına son alan olarak `string? SourceIdeaId = null`. `ProjectSummary` ve `ProjectDetail` sonuna `string? SourceIdeaId` eklenir ve `ProjectDetail.Of`/`ToSummary` taşır. JSON adı `sourceIdeaId`; alan yoksa `null` yazılır. Öteki alanların adı, sırası ve anlamı değişmez.
4. **Depo:** `IJobStore.CreateProjectAsync`'e son parametre olarak `string? sourceIdeaId = null`; `SqliteJobStore` onu `projects.source_idea_id`'ye yazar ve proje okuyan her sorgu (tekil, liste, arşiv listesi) okur. Yeni depo yöntemi yok. Test destek sınıfları (`Support/CreateProjectOverrideStore.cs`, `Support/SlowReadStore.cs` ve derlemenin istediği öteki sarmalayıcılar) yalnız yeni parametreyi geçirir.
5. **Şema v6:** `Migrations.CurrentVersion = 6`. Yeni adım `V5ToV6`: `ALTER TABLE projects ADD COLUMN source_idea_id TEXT;`. Taze şemada `projects` tablosu bu sütunu taşır. `Apply`: tanınan sürümler `0, 2, 3, 4, 5, 6`; v5 ve altı sırayla v6'ya gelir (v5 → yalnız `V5ToV6`). Var olan geçiş adımlarının metni değişmez. Dizin eklenmez (aktif proje en çok birkaç tane).
6. Telefon (`mobile/**`), rol dosyaları, `JobWorker`, `PipelineService` ve iş zinciri değişmez.

## Kapsam

Değişir: `bridge/src/FounderOs.Bridge/Api/Contracts.cs`, `Api/ProjectEndpoints.cs`, `Domain/Project.cs`, `Application/IJobStore.cs`, `Infrastructure/SqliteJobStore.cs`, `Infrastructure/Migrations.cs`; `bridge/tests/FounderOs.Bridge.Tests/**` (yeni testler ve derleme için zorunlu imza güncellemeleri); rapor.

Dokunulmaz: `bridge/src/**` içindeki öteki dosyalar, `bridge/roles/**`, `bridge/AGENTS.md`, `mobile/**`, `src/**`, paket ve kilit dosyaları, `global.json`, yönetim belgeleri.

## Görevler

- [ ] **Görev 1, şema ve depo (sözleşme 3–5):** testler önce. `MigrationTests`: taze veritabanı `user_version = 6` ve `projects.source_idea_id` sütunu; v5 veritabanı v6'ya geçer, var olan projeler ve işler aynen kalır, sütun `NULL`; v4'ten de v6'ya gelir; 7 tanınmaz. `SqliteJobStoreTests`: `sourceIdeaId` ile açılan proje tekil okumada, listede ve arşivden sonra arşiv listesinde aynı değeri taşır; verilmezse `null`.
- [ ] **Görev 2, API (sözleşme 1–3):** testler önce, `ProjectEndpointsTests`. (a) `sourceIdeaId` ile 201; yanıtta ve `GET /api/projects` ile `GET /api/projects/{id}`'de alan aynı. (b) Alan yoksa yanıtta `sourceIdeaId: null`, var olan testler değişmeden geçer. (c) Aynı fikirden ikinci istek 409, `rule = "ideaHasProject"`, `projectId` ilk proje; ikinci projenin klasörü oluşmaz, proje sayısı değişmez; `overrideReason` dolu olsa da 409. (d) İlk proje arşivlenince aynı fikirden yeni proje 201. (e) Geçersiz değerler 400 `InvalidSourceIdea`: boş dize, 65 karakter, `../x`, boşluk içeren. (f) Fikir denetimi aktif proje sınırından önce: sınır doluyken aynı fikir 409 `ideaHasProject` döner, `activeProjects` değil.
- [ ] **Görev 3, teslim:** `bridge` klasöründe `dotnet test FounderOs.Bridge.sln` (Linux'ta beklenen: 0 başarısız, 3 atlanan). Test sayısı önce ve sonra rapora. Rapor bölümleri kök `AGENTS.md`'deki gibi. PR aç. `main`'e push etme, issue ya da PR yorumu yazma.

## Global Constraints

Kök `AGENTS.md` ve `bridge/AGENTS.md`. Köprü çalıştırılmaz, gerçek koşu yok. Yeni paket yok. Yeni kullanıcı metni yalnız `ApiMessages` içinde, Türkçe. En çok bir düzeltme turu. Sözleşmeyle kod çelişirse tahminle ilerleme: rapora "takıldı" yaz ve dur.

## Kabul

Mimar farkı okur, `dotnet test`'i Windows'ta kendi kopyasında koşar. `risk:orta`: aynı SHA için denetçinin ACCEPT'i de aranır. Birleştirme Y-027 şart 6 (Y-019'un 2–7. şartları).
