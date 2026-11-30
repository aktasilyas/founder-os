# BAKIM-2: köprüde istek gövdesi sınırı

Sınıf: `risk:orta` (her isteğin önünden geçen bir ara katman; yeni ileti var, uç davranışı değişmez). Yetki: `YETKILER.md` Y-027. Uygulayan: **Codex (Codex Cloud)**, tek görev. Dal: Codex'in açtığı `is/<no>-bakim-2`. Rapor: `docs/superpowers/reports/2026-11-30-bakim-2-istek-govdesi-siniri-rapor.md`, PR içinde.

## Beş satır

- **Sonuç:** Köprü 256 KB'tan büyük istek gövdesini okumadan reddeder: `413`, `{"error":"İstek gövdesi çok büyük."}`. Sınırın altındaki her istek bugünkü gibi çalışır.
- **Neden:** Köprü gövdeye kendi sınırını koymuyor; yalnız sunucunun 30 MB varsayılanı var. `POST /api/jobs/{id}/retry` gövdenin tamamını belleğe okuyor (`JobEndpoints.ReadRetryNoteAsync`). Denetçi MA-1 tesliminde bunu ileriki bakım konusu olarak not etti (PR #122). En büyük meşru istek, kaçışlı 8000 karakterlik fikir metniyle bile 64 KB'ın altında kalır.
- **Hazır çözüm:** sunucunun kendi sınırı (`KestrelServerLimits.MaxRequestBodySize`) ve küçük bir ara katman. Ara katman, `Content-Length` bilinen isteği Türkçe gövdeyle reddeder; sunucu sınırı ise testlerin kullandığı test sunucusunda geçerli olmadığı için yalnız ikinci savunma hattıdır.
- **Maliyet:** Codex'te tek görev, tahmin 30–45 dk. Kurucu yükü: görevi başlatmak.
- **Dur:** Mevcut bir test sınır yüzünden düşerse sınırı büyütme; rapora yaz ve dur.

## Sözleşme

1. **Sabit:** `ApiMessages.MaxRequestBodyBytes = 256 * 1024` ve `ApiMessages.RequestBodyTooLarge = "İstek gövdesi çok büyük."` (`Api/Contracts.cs`).
2. **Ara katman:** yeni `Api/RequestBodyLimitMiddleware.cs`. `Program.cs`'te `BearerTokenMiddleware`'den **önce** eklenir (belirteçsiz `POST /api/pair` dahil her istek). `Content-Length` > sınır ise gövde okunmadan `413` ve `ErrorResponse(ApiMessages.RequestBodyTooLarge)` JSON döner, sonraki katman çağrılmaz. `Content-Length` yoksa ya da sınırın altındaysa istek aynen geçer.
3. **Sunucu sınırı:** `Program.cs`'te `builder.WebHost.ConfigureKestrel(o => o.Limits.MaxRequestBodySize = ApiMessages.MaxRequestBodyBytes)`. Uzunluğu baştan bildirmeyen (parçalı) büyük gövdeyi gerçek sunucuda bu durdurur.
4. **Yeniden deneme ucu:** `ReadRetryNoteAsync` okurken `BadHttpRequestException` (`StatusCode == 413`) yakalanırsa uç `413` ve aynı `ErrorResponse`'u döner. Öteki hatalar bugünkü gibi.
5. SSE akışları, `GET` uçları, iş zinciri, `JobWorker`, şema ve telefon değişmez. Mevcut ileti metinleri değişmez.

## Kapsam

Değişir: `bridge/src/FounderOs.Bridge/Api/Contracts.cs`, yeni `Api/RequestBodyLimitMiddleware.cs`, `Api/JobEndpoints.cs` (yalnız `ReadRetryNoteAsync` ve onun çağrısı), `Program.cs` (yalnız iki satır: sunucu sınırı ve ara katman); `bridge/tests/FounderOs.Bridge.Tests/**` (yeni testler); rapor.

Dokunulmaz: `bridge/src/**` içindeki öteki dosyalar, `bridge/roles/**`, `bridge/AGENTS.md`, `mobile/**`, `src/**`, paket ve kilit dosyaları, `global.json`, yönetim belgeleri.

## Görevler

- [ ] **Görev 1, ara katman (sözleşme 1–2):** testler önce, yeni `Api/RequestBodyLimitTests.cs` (mevcut `BridgeFactory` ile). (a) `POST /api/projects`'e sınırdan 1 bayt büyük `Content-Length` → `413`, gövde `{"error":"İstek gövdesi çok büyük."}`; proje oluşmaz, klasör açılmaz. (b) Belirteçsiz `POST /api/pair`'e büyük gövde → `413` (`401` değil). (c) Tam sınırda gövde → `413` değil (uçun kendi yanıtı). (d) 8000 karakterlik Türkçe fikir metniyle proje açma bugünkü gibi `201`. (e) Gövdesiz `GET` ve SSE uçları etkilenmez (mevcut testler değişmeden geçer).
- [ ] **Görev 2, sunucu sınırı ve yeniden deneme (sözleşme 3–4):** `Program.cs` satırı. `RetryEndpointTests`: okuma sırasında `413` atan gövde akışı (test içinde `BadHttpRequestException` atan akış ya da düzenek) → `413` ve aynı ileti; iş yeniden sıraya girmez. Sunucu sınırının test sunucusunda sınanamadığını rapora yaz.
- [ ] **Görev 3, teslim:** `bridge` klasöründe `dotnet restore --locked-mode`, `dotnet build -warnaserror`, `dotnet format --verify-no-changes`, `dotnet test FounderOs.Bridge.sln` (Linux: 0 başarısız, 3 görünür atlama). Test sayısı önce ve sonra rapora. PR aç. `main`'e push etme, issue ya da PR yorumu yazma.

## Global Constraints

Kök `AGENTS.md` ve `bridge/AGENTS.md`. Köprü çalıştırılmaz, gerçek koşu yok. Yeni paket yok. Yeni kullanıcı metni yalnız `ApiMessages` içinde, Türkçe. En çok bir düzeltme turu. Sözleşmeyle kod çelişirse tahminle ilerleme: rapora "takıldı" yaz ve dur.

## Kabul

Mimar farkı okur, `dotnet test`'i Windows'ta kendi kopyasında koşar. `risk:orta`: aynı SHA için denetçinin ACCEPT'i de aranır. Birleştirme Y-027 şart 6 (Y-019'un 2–7. şartları).
