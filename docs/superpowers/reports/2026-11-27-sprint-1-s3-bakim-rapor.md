# SPRINT-1 / S3 uygulama raporu

## Durum

Sürüyor. #31, `is/31-s3-bakim`, taslak PR #34. Uygulayan: Claude Code (27 Kasım 23:10'da Codex'ten devralındı; issue gövdesindeki Sahiplik tablosu).

## Kaldığı yer

Son biten görev: Görev 2, commit `a539140`. Sıradaki: Görev 3 (Projeler listesi yenilenir, özetlerde ham Markdown yok). Yarım kalan iş yok. Taban `4a755f8`.

## Görev kayıtları

- **Görev 1 (#8 madde 6), `08b6ee7`:** iki raporda dört satır. `2026-11-25-k3-mobil-kumanda-rapor.md` satır 74 ve 128'de tailnet adresi `<gizlendi>`, satır 126'da kullanıcı klasörü yolu `<kullanıcı klasörü>` oldu; `2026-11-25-m2-mobil-arastirma-dosyasi-rapor.md` satır 192'de kullanıcı klasörü yolu `<kullanıcı klasörü>` oldu. Yedek dosya adları ve SHA-1 değerleri yerinde. Denetim: planın iki `git grep` komutu önce eşleşme verdi (adres 2 satır; yol 1 + 1 satır), sonra ikisi de boş çıktı ve çıkış kodu 1; `git diff --stat` iki dosya, 4 ekleme ve 4 silme; `git diff --check` temiz.
- **Görev 2 (#8 madde 3), `a539140`:** madde 3 bugünkü kodda kapalı, kanıt: testler. Üretim koduna dokunulmadı (`ProjectEndpoints.cs` farkı boş). `ProjectEndpointsTests.cs`'e üç test eklendi (dört test durumu): iskelet commit'inde sahte `IGitClient` (`FakeGitClient.CommitError`) `ProtectedPathStagedException` ve `ProcessContainmentException` atar; yanıt `500`, `error` alanı "Proje klasörü kurulamadı: <asıl ileti>. " ile başlar ve "Proje klasörü yarım kaldı ve yerinde bırakıldı: <klasör adı>. …" ile biter; tam yol sızmaz, kayıt oluşmaz (`GET` 404, liste boş), klasör silinmez. Üçüncü test (iki tür için): hatadan sonra depoda iş yok, sıradaki iş yok; sonraki projenin ilk işi işçinin aldığı ilk ve tek iştir.
  - Testler kırmızı olabiliyor (commit edilmeyen iki geçici değişiklikle denendi, ikisi de geri alındı): `catch (ScaffoldIncompleteException)` yalnız `GitException` iç hatasını yakalayınca iki ileti testi kırmızı; hata yolunda kayıt ve kuyruk yazılınca beş testin beşi kırmızı.
  - Denetim (`bridge/` içinde): `dotnet format --verify-no-changes` çıkış 0; `dotnet build -warnaserror` 0 uyarı, 0 hata; `dotnet test` 826/826 geçti (taban 822 + 4 yeni durum), 1 dk 49 sn.

## Plandan sapmalar

- Planın başındaki "Uygulayan: Codex" satırı ve Global Constraints'in son maddesi (Codex'in onay komutları) uygulanmadı: issue gövdesindeki Sahiplik tablosu bunları geçersiz sayıyor. Planın geri kalanı aynen uygulanıyor.
- Codex klonundaki commit edilmemiş dört satır kullanılmadı; redaksiyon bu worktree'de baştan yapıldı.
- Kök `AGENTS.md`'deki `npm run typecheck && npm test` denetimi koşulmadı: plan `src/`'ye dokunmuyor, görev denetimleri planın kendi satırları (mimarın #31'deki 7227099827 ve 7227182046 yorumları; `AGENTS.md` düzeltmesi PR #35 ile `main`'de).

## Sorunlar

- Çözülen: önceki uygulayan (Codex) Görev 1'de `npm ci` sırasında `better-sqlite3@13.2.0` derlemesinde `missing any VC++ toolset` hatasıyla durmuştu (`943c918`). Hata plan dışı bir denetimden geliyordu; npm denetimi bu planın dışında bırakıldı, ortamda bir şey kurulmadı.
- Açık: yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Şimdilik yok.

## Mimara sorular

Yok.
