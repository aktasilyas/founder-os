# F1-2 günlük özet ucu, köprü — rapor

Plan: `docs/superpowers/plans/2026-11-30-f1-2-gunluk-ozet-kopru.md`. Issue #104. Dal `is/104-f1-2-gunluk-ozet`. Taslak PR #108. Uygulayan: Claude Code (Sonnet 5.5), CTO'nun Y-011 ile başlattığı oturum; yetki Y-017.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (`risk:dusuk`: mimar incelemesi; denetçi ACCEPT'i aranmaz; birleştirme Y-019).

## Kaldığı yer

- Başlangıç: 30 Kasım 2026 (UTC+3), taban `cc1630c`.
- Görev 1 (`DigestBuilder`) `99ee510`, Görev 2 (sorgu ve uç) `be87365`, Görev 3 (teslim) bu rapor commit'i.
- Sıradaki: yok. Düzeltme turu gelirse issue'daki tura göre.

## Teslim denetimleri (`bridge/` içinde, son koşu)

| Denetim | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | geçti |
| `dotnet format --verify-no-changes` | geçti (çıkış 0) |
| `dotnet build -warnaserror` | 0 uyarı, 0 hata |
| `dotnet test` | 1056/1056 |

## Test sayısı

- Taban (`main`, `cc1630c`): 1034/1034.
- Görev 1 sonrası: +12 (`DigestBuilderTests`: hepsi sıfır, her kalem tek başına, iki kalem, hepsi dolu ve satır sırası, 5 satır sınırı, pencere, negatif sayım).
- Görev 2 sonrası: 1056/1056 (+10: `SqliteJobStoreDigestTests` 7 — pencere öncesi sayılmaz, başlangıç hariç ve bitiş dahil, yalnız istenen durum, önce açılıp pencerede biten iş, son olmayan durum reddi ×3; `DigestEndpointsTests` 3 — sözleşme biçimi ve tek "hareket yok" satırı, ufka göre hedef sayısı, belirteçsiz 401).

## Ne yapıldı

- `Domain/DigestBuilder.cs`: `DigestCounts`, `Digest`, `DigestText` (sabit kalıplar), `DigestBuilder`. Pencere `(şimdi − 24 saat, şimdi]`. Satırlar sabit sırada: biten, kapıda bekleyen, başarısız, etkin proje, hedefler (yalnız sıfır olmayan ufuklar); sıfır kalem satır üretmez; hepsi sıfırsa tek satır "Son 24 saatte hareket yok."; en çok 5 satır; negatif sayım reddedilir.
- `IJobStore.CountMovedToAsync(status, since, until)` ve SQLite gerçeklemesi: yalnız son durumlar (çıkışı olmayan; `JobTransitions`'tan türetilir) kabul edilir, çünkü son durumdaki işin `updated_at`'i geçiş anıdır (tek yazan `TryMoveAsync`). Öteki durumlarda `ArgumentException`. Test sarmalayıcıları (`SlowReadStore`, `CreateProjectOverrideStore`) yöntemi iletir.
- `Api/DigestEndpoints.cs`: `GET /api/digest`. `waitingGate` mevcut `ListByStatusAsync(WaitingGate)` ile; etkin proje sayısı proje sınırının tanımıyla (`ProjectLimits.IsActive(ProjectPhases.Of(...))`, arşivsiz ve işi olan); hedefler mevcut `IGoalStore.ListActiveAsync` ile. Şimdi `IClock`'tan.
- `Contracts.cs`: `DigestView`, `DigestGoals`. `Program.cs`: `MapDigestEndpoints()`. Belirteç denetimi mevcut `BearerTokenMiddleware` ile.
- Şema, mevcut uçlar ve yanıtları değişmedi.

## Plandan sapmalar

- Etkin proje sayımı `ProjectEndpoints.ActiveProjectsAsync` (özel yöntem) ile aynı döngüyü `DigestEndpoints` içinde tekrarlar; `ProjectEndpoints.cs` plan kapsamında olmadığı için ortak yönteme çekilmedi.
- Uç testinde iş sayımı yok: `BridgeFactory` arka plandaki `JobWorker` ile çalışır, depoya doğrudan yazılan kuyruk işiyle yarışabilir. İş sayımları ve pencere sınırları depo testlerinde (`SqliteJobStoreDigestTests`) sabit saatle sınanır.

## Sorunlar

- Açık: yok.

## Ertelenen bulgular

- İki yerde aynı etkin proje döngüsü (yukarıda); istenirse ileride ortak bir `Application` yardımcısına alınabilir.

## İlyas'tan beklenen

- Yok.

## Mimara sorular

- Yok.
