# F1-1 hedef kaydı, köprü — rapor

Plan: `docs/superpowers/plans/2026-11-30-f1-1-hedef-kaydi-kopru.md`. Issue #102. Dal `is/102-f1-1-hedef-kaydi`. Taslak PR #106. Uygulayan: Claude Code (Sonnet 5.5), CTO'nun Y-011 ile başlattığı oturum; yetki Y-017.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (`risk:orta`: mimar incelemesi ve aynı SHA için denetçi ACCEPT'i; birleştirme Y-019).

## Kaldığı yer

- Başlangıç: 29 Kasım 2026 23:52 (UTC+3), taban `b3f33a7`. Bitiş: 30 Kasım 2026 00:07 (UTC+3).
- Görev 1 (alan) `1dcbc2a`, Görev 2 (şema v5) `a092d7d`, Görev 3 (uçlar) `5353129`, Görev 4 (teslim) bu rapor commit'i.
- Sıradaki: yok. Düzeltme turu gelirse issue'daki tura göre.

## Teslim denetimleri (`bridge/` içinde, son koşu)

| Denetim | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | geçti |
| `dotnet format --verify-no-changes` | geçti (çıkış 0) |
| `dotnet build -warnaserror` | 0 uyarı, 0 hata |
| `dotnet test` (tek başına) | 1034/1034 |

## Test sayısı

- Taban (`main`, `b3f33a7`): 976.
- Görev 1 sonrası: 1001/1001 (alan: ufuk ayrıştırma, başlık kırpma ve uzunluk, ufuk başına sınır).
- Görev 2 sonrası: 1007/1007 (v4 fikstürü, v4 → v5 geçişi, ikinci açılış, CHECK kısıtı; mevcut sürüm testleri 4 → 5).
- Görev 3 sonrası: 1034/1034 (depo: sıra, sınır, eşzamanlı ekleme, arşiv; uçlar: sözleşme biçimi, sıra, 400, 409, eşzamanlı 409, arşiv, ikinci arşiv, 404, belirteçsiz 401).

## Ne yapıldı

- `Domain/Goal.cs`: `Goal`, `GoalHorizon`, `Goals` (`MaxTitleLength = 120`, `MaxActivePerHorizon = 3`, `TryParseHorizon` yalnız küçük harfli tel adlarını kabul eder, `NormalizeTitle`, `HasRoom`).
- Şema v5: `goals` tablosu ve `goals_active (archived_at, horizon, created_at)` dizini; boş veritabanı doğrudan v5, v1–v4 sırayla v5'e geçer. Mevcut tablolar, sütunlar ve tetikleyiciler değişmedi (v4 → v5 testi tablo içeriklerini ve `sqlite_master` tanımlarını karşılaştırır).
- `Application/IGoalStore.cs` ve `Infrastructure/SqliteGoalStore.cs`: ayrı depo; `IJobStore` değişmedi. Sayım ve ekleme tek `BEGIN IMMEDIATE` transaction'ında; zaman `IClock`'tan, milisaniyeye yuvarlanır. Arşiv ilk arşiv zamanını korur.
- `Api/GoalEndpoints.cs`: `GET /api/goals`, `POST /api/goals`, `POST /api/goals/{id}/archive`. Kimlik metin alınır; Guid olmayan kimlik de 404 ve aynı gövde. İletiler `ApiMessages` içinde; DTO'lar (`CreateGoalRequest`, `GoalView`, `GoalList`) `Contracts.cs` içinde.
- `Program.cs`: `IGoalStore` kaydı (şemayı kuran `IJobStore` önce çözülür) ve `MapGoalEndpoints()`. Belirteç denetimi mevcut `BearerTokenMiddleware` ile.

## Plandan sapmalar

- v4 → v5 geçiş testi için yeni bir v4 veritabanı fikstürü eklendi (`bridge/tests/FounderOs.Bridge.Tests/Fixtures/bridge-v4.db` ve içeriği `bridge-v4-data.sql`; eski fikstürlerle aynı desen). `main` `b3f33a7`'deki v4 `Schema.sql` ile Python `sqlite3` üzerinden üretildi, `user_version = 4`. Test projesine `Content` satırı eklendi. Kapsam içi (`bridge/tests/**`).
- Mevcut göç testlerinde beklenen sürüm 4 → 5 ve "yeni sürüm reddedilir" testi 5 → 6 yapıldı (şema sürümü artışının zorunlu sonucu; test sayısı azalmadı).

## Sorunlar

- Çözülen: test projesine `Content` satırını eklemeye yönelik ilk `sed` denemesi eşleşmedi (ters bölü kaçışı); v4 fikstürünü kullanan 5 test "dosya yok" ile düştü. Satır elle eklendi, testler geçti.
- Açık: yok.

## Ertelenen bulgular

- Gövdesi bozuk JSON olan istek (ör. `horizon` sayı) ASP.NET bağlamasında gövdesiz 400 alır; öteki `/api` uçlarıyla aynı davranış. Sözleşme Türkçe `error` gövdesini doğrulama hataları için tanımlıyor; bu durumda gövde yok.

## İlyas'tan beklenen

Yok (kabul, birleştirme süreciyle).

## Mimara sorular

Yok.
