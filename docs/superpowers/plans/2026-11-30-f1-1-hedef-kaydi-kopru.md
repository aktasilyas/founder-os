# F1-1: hedef kaydı, köprü tarafı (`goals` tablosu, `/api/goals`)

Sınıf: `risk:orta` (şema geçişi). Yetki: `YETKILER.md` Y-017. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'si. Dal: `is/<no>-f1-1-hedef-kaydi`. Rapor: `docs/superpowers/reports/2026-11-30-f1-1-hedef-kaydi-kopru-rapor.md`. Dayanak: revizyon kararları §8, "F1'in ilk dilimi".

## Beş satır

- **Sonuç:** kurucu telefondan günlük, haftalık, aylık ve üç aylık hedef yazabilir; köprü hedefleri saklar, listeler ve arşivler. Mission Control'ün ilk girdisi budur.
- **Neden şimdi:** yerel yalıtım araştırması ertelendi (PR #93); ürün değeri F1'de. Bu dilim F0 kapısına bağlı değil: ajan çalıştırmaz, yalnız veri tutar.
- **En küçük kanıt:** geçiş ve uç testleri yeşil; v4 veritabanı v5'e veri kaybetmeden geçer.
- **Maliyet:** tek oturum, tahmin 40–60 dk. Kurucu yükü: yok.
- **Dur:** mevcut bir uç, tablo, olay ya da JSON alanı değişmek zorunda kalırsa dur ve rapora yaz.

## Sözleşme (telefon tarafı F1-3 buna göre yazılır; değiştirilmez)

- `GET /api/goals` → `200 {"goals": [Goal]}`. Yalnız arşivlenmemiş hedefler; sıra: ufuk (`day`, `week`, `month`, `quarter`), sonra `createdAt` artan.
- `POST /api/goals`, gövde `{"title": string, "horizon": "day"|"week"|"month"|"quarter"}` → `201 Goal`. Başlık kırpılır, 1–120 karakter. Ufuk bilinmiyorsa ya da başlık geçersizse `400 {"error": "<Türkçe ileti>"}`. Bir ufukta en çok 3 etkin hedef; dördüncüsü `409 {"error": "<Türkçe ileti>"}`.
- `POST /api/goals/{id}/archive` → `200 Goal`, `archivedAt` dolu. Zaten arşivliyse aynı yanıt. Yoksa `404`.
- `Goal` = `{"id": string (Guid), "title": string, "horizon": string, "createdAt": long (Unix ms, UTC), "archivedAt": long | null}`.
- Uçlar öteki `/api` uçları gibi belirteç ister (`BearerTokenMiddleware`). Hata iletileri `ApiMessages` içindedir.

## Kapsam

Değişir: `bridge/src/FounderOs.Bridge/Infrastructure/Migrations.cs` (v5), `Schema.sql`, `SqliteJobStore.cs` ya da yeni `SqliteGoalStore.cs`, yeni `Application/IGoalStore.cs`, yeni `Domain/Goal.cs` (kayıt ve ufuk enum'u, kurallar saf), yeni `Api/GoalEndpoints.cs`, `Api/Contracts.cs` (iletiler ve DTO), `Program.cs` (kayıt ve eşleme), ilgili yeni testler (`bridge/tests/**`), rapor.

Dokunulmaz: `bridge/AGENTS.md`, `bridge/roles/**`, `bridge/spike/**`, kilit dosyaları, `mobile/**`, `src/**`, mevcut tabloların sütunları ve mevcut uçların yanıtları.

## Görevler

- [ ] **Görev 1, alan:** `Goal`, `GoalHorizon` ve doğrulama (başlık kırpma ve uzunluk, ufuk ayrıştırma, ufuk başına sınır sabiti `MaxActivePerHorizon = 3`). Tablo güdümlü testler.
- [ ] **Görev 2, şema:** v5: `goals(id TEXT PRIMARY KEY, title TEXT NOT NULL, horizon TEXT NOT NULL CHECK (horizon IN ('day','week','month','quarter')), created_at INTEGER NOT NULL, archived_at INTEGER)` ve `goals_active (archived_at, horizon, created_at)` dizini. Boş veritabanı doğrudan v5. Testler: v4'ten geçiş (eski işler ve projeler aynı kalır), boş kurulum, CHECK kısıtı. Zaman `IClock`'tan gelir.
- [ ] **Görev 3, uçlar:** sözleşmedeki üç uç. Sınır denetimi ve ekleme tek transaction'da yapılır; aynı ufka eşzamanlı iki ekleme dördüncüyü geçiremez. Testler: başarılı ekleme, sıra, 400, 409, arşiv, ikinci arşiv, 404, belirteçsiz 401.
- [ ] **Görev 4, teslim:** `bridge/` içinde `dotnet restore --locked-mode`, `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test` (tek başına). Test sayısı önce ve sonra rapora (taban: `main`'deki sayı). Taslak PR; issue'ya tek satır; dur.

## Global Constraints

Kök `AGENTS.md` protokolü ve `bridge/AGENTS.md`. Köprü çalıştırılmaz, `claude` çağrılmaz, gerçek koşu yok. Yeni paket yok. En çok bir düzeltme turu. Başlangıç ve bitiş saati rapora.

## Kabul

Mimar farkı okur, dört denetimi kendi kopyasında koşar, sözleşmenin birebir uygulandığını testlerden doğrular. `risk:orta`: aynı SHA için denetçi ACCEPT'i. Birleştirme Y-019.
