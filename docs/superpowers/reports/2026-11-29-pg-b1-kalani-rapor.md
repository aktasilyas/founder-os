# P-G: B-1 bakımının kalanı — rapor

Plan: `docs/superpowers/plans/2026-11-29-pg-b1-kalani.md`. Issue #96. Dal `is/96-pg-b1-kalani`. Yetki Y-017. Uygulayan: Claude Code (Sonnet 5.5), CTO'nun başlattığı oturum (Y-011).

## Durum

Bitti — İlyas'ın kabulünü bekliyor (Y-019 ile mimar birleştirebilir). Taslak PR #98.

## Kaldığı yer

Görev 3 bitti (teslim). Sıradaki görev yok; mimar incelemesi bekleniyor. Yarım iş yok.

## Ölçüm

- Başlangıç: 29 Kasım 2026, 22:15 (UTC+3).
- Bitiş: 29 Kasım 2026, 22:45 (UTC+3); yaklaşık 30 dk.
- Test sayısı: başlangıç 973/973 (`net10.0`; Görev 1 sonrası koşu, davranış değişmedi), bitiş 976/976 (+3).

## Görevler

### Görev 1: istisnanın katmanı

- `ProcessContainmentException` aynı ad, iki kurucu ve XML açıklamasıyla `Application/ProcessContainmentException.cs`'e taşındı; ileti sabitleri `ChildProcessJob`'da kaldı.
- `JobWorker.cs`'ten `using FounderOs.Bridge.Infrastructure;` kalktı (başka kullanımı yoktu); `ChildProcessJob.cs` ve `ProcessContainmentTests.cs`'e `using FounderOs.Bridge.Application;` eklendi. İstisna listesi aynı.
- `grep -rn "Infrastructure" bridge/src/FounderOs.Bridge/Application/` boş: Application'da Infrastructure'a hiçbir başvuru kalmadı.
- Denetimler: restore, format, build `-warnaserror`, test 973/973 yeşil.

### Görev 2: index önkoşulu iletisi

- `IndexNotOwnedException` birincil kurucudan açık sınıfa döndü: `DefaultMessage` ve parametresiz kurucu korundu; yeni kurucu aşamalanmış yolları alır, `StagedPaths` özelliğinde tutar. İleti `DefaultMessage + " Aşamalanmış: a, b"`; en çok beş yol (`ListedPathLimit`), fazlası `ve N dosya daha`; `ProtectedPaths.IsProtectedPath` tutan yolun yanında `(korumalı)`. Boş liste eski iletiyi verir.
- `GitCliClient.CommitAllAsync`: index boş değilse mevcut `StagedChangesAsync` (salt okuma, `diff --cached --name-status`) ile yollar okunur; `GitException` olursa parametresiz kurucu (eski ileti). Önkoşul davranışı aynı: `add` ve `commit` çağrılmaz.
- Testler (`GitCliClientTests`): (a) mevcut `Index_filled_outside_the_bridge_is_refused_and_left_untouched` testinin ileti beklentisi yeni biçime güncellendi (`... Aşamalanmış: lib/a.dart`); (b) `.env (korumalı)`, içerik iletide yok; (c) altı yolda beşi ve `ve 1 dosya daha`; (d, planın üstüne) okuma başarısızken eski ileti, `add`/`commit` çağrısı yok. Hepsinde index, `status` ve `HEAD` değişmedi.
- HTTP yanıtı, olay türü ve JSON alanı değişmedi; yalnız hata metninin içeriği uzadı (planın amacı).

### Görev 3: teslim

- Dört denetim yeşil: `dotnet restore --locked-mode`, `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test` 976/976.

## Plandan sapmalar

Yok.

## Sorunlar

Yok.

## Ertelenen bulgular

- Okuma başarısızlığında yalnız `GitException` yakalanır; iptal ve `ProcessContainmentException` eskisi gibi yükselir (kapsama hatasını iletiye gömmemek için bilinçli seçim).
- Silinmiş (`D`) aşamalanmış bir korumalı yol da iletide `(korumalı)` diye işaretlenir; `ThrowIfProtected`'ın aksine. Bilgi amaçlı, davranışa etkisi yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

- Öneri (B-1 madde 5'in kalanı): IPv6 `ScopeId` denetimi ve gövde bağlamanın 403 denetiminden önce çalışması tek küçük plan olarak `risk:guvenlik` sınıfında, kurucu başlatmalı (Seçenek A) ayrı iş olsun; ikisi de istek kabul yolunu değiştirir.
