# K1 köprü çekirdeği — rapor

Plan: `docs/superpowers/plans/2026-11-25-k1-kopru-cekirdegi.md`

## Durum

**Sürüyor** — Görev 1–6 bitti.

## Kaldığı yer

- Son biten: Görev 6 (API, SSE ve belirteç). Commit: `feat(bridge): job api, sse stream and bearer token`. Önceki: Görev 5 `0249c26`, Görev 4 `3d32b93`, Görev 3 `a4c3bf1`, Görev 2 `8460e15`, Görev 1 `ee14f95`.
- Sıradaki: Görev 7 (gerçek koşu ve kabul).
- Yarım kalan: yok.

## Plandan sapmalar

- Görev 1: deneme koşuları ortamdan yalnız iki `ANTHROPIC_*` değişkeni değil, bütün `ANTHROPIC_*` ve `CLAUDE*` değişkenleri çıkarılarak yapıldı. Neden: ajan masaüstü uygulamasının içinde çalışıyor; ortamda ana oturuma ait `ANTHROPIC_BASE_URL`, `CLAUDE_CODE_*` değişkenleri vardı. Köprünün başlatacağı süreci temsil etmek için temiz ortam gerekiyordu. Köprünün kendisi (Görev 5) de aynı nedenle `CLAUDE_CODE_*`/`CLAUDECODE` değişkenlerini çıkaracak; böylece köprü bir Claude oturumunun içinden başlatılsa bile çocuk süreç kendi girişini kullanır.
- Görev 1: `alt-ajan.jsonl` ve `hata.jsonl` rol dosyalarıyla değil nötr bir sistem istemiyle alındı; rol dosyalarıyla araştırmacı isteği kendisi reddetti ve gerçek alt ajan/izin reddi satırı oluşmadı. Ek örnek `giris-yok.jsonl` (düşmüş giriş).
- `net10.0` SDK'sı yok; `net8.0` hedeflendi (plan bunu öngörüyor).
- Görev 2: `dotnet new xunit` şablonunun eklediği `coverlet.collector` onaylı paket listesinde olmadığı için kaldırıldı. Test paketleri şablonun sürümleri: `Microsoft.NET.Test.Sdk` 17.8.0, `xunit` 2.5.3, `xunit.runner.visualstudio` 2.5.3 (onaylı listede). `SystemClock` (`IClock` gerçeklemesi) `Application/IClock.cs` içinde. `ProjectId` deseni `$` yerine `\z` ile bitiyor (sondaki `\n` kabul edilmesin diye; teste `"a\n"` eklendi).
- Görev 3: alt ajan adı önce satırdaki `subagent_type` alanından, yoksa `Agent`/`Task` `tool_use.id` eşlemesinden, o da yoksa `alt-ajan` olarak okunuyor (örnekler alanı doğrudan taşıdığı için). `thinking` blokları ve boş `text` olay üretmiyor. Araç özeti girdideki `query`, `url`, `pattern`, `file_path`, `path`, `command`, `description`, `prompt` alanlarından ilk dolu olan; hiçbiri yoksa ham JSON. Sonuç satırında `result` boşsa olay metni "Koşu bitti." / "Ajan hata bildirdi.". Planın testlerine ek: `giris-yok` örneği `Error` + `IsFinal`, tuhaf biçimli satırlar istisna atmaz, eşleme/varsayılan alt ajan adı.
- Görev 4: saklanan enum metinleri camelCase (`queued`, `waitingGate`, `research`, `status`…; API ile aynı), dönüşüm `Domain/Names.cs`. `TryMoveAsync` izinsiz geçişte (`JobTransitions.CanMove` yanlış) `InvalidOperationException` fırlatır; durum eşleşmezse plandaki gibi `null`. `CreateAsync` olayının ajanı `kopru`. Veritabanı WAL kipinde. `EventHub`'a testler için `SubscriberCount(jobId)` eklendi; kanal bir olayı atlayarak getirirse aradakiler depodan tamamlanır (ek güvence). `ListByStatusAsync` eski → yeni sıralar (açılışta kuyruğa sırayla girmesi için).
- Paket: `Microsoft.Data.Sqlite` 8.0.11 (onaylı listede; MIT; SQLite deposu için).
- Görev 5:
  - `ClaudeCliRunner` ortamdan iki `ANTHROPIC_*` değişkeni yerine bütün `ANTHROPIC_*`, `CLAUDE_CODE_*` ve `CLAUDECODE` değişkenlerini çıkarır (Görev 1'deki neden: köprü bir Claude oturumunun içinden başlatılırsa ana oturumun `ANTHROPIC_BASE_URL` gibi değişkenleri çocuk koşuyu bozar).
  - `Bridge__ClaudePath` varsayılanı `claude`: PATH'te önce `claude.exe`, sonra `claude.cmd` aranır; npm `claude.cmd` bulunursa yanındaki `node_modules\@anthropic-ai\claude-code\bin\claude.exe` doğrudan başlatılır.
  - İstem = fikir metninin kendisi (ek sarmalama yok); rol talimatları sistem istemi dosyasında. Sistem istemi dosyası koşudan sonra silinir.
  - Çıkış kodu 0 değil ama sonuç satırı hatasızsa: "Koşu hata koduyla bitti (çıkış kodu N)." (planda bu durum tanımlı değildi). `is_error` sonucu çıkış kodu 0 olsa da `Failed`.
  - Koşu başlatılamazsa (ör. `claude` bulunamadı): `Failed`, "Koşu başlatılamadı: <istisna iletisi>".
  - Köprü kapanırken koşan iş `Running` bırakılır (süreç ağacı öldürülür); açılış kurtarması onu "Köprü yeniden başladı, koşu yarıda kaldı." ile `Failed` yapar.
  - `SessionId` işe koşu bitiminde (kapı, hata ya da iptal geçişiyle aynı transaction'da) yazılır; koşu sürerken ayrı bir yazma yok.
  - `JobQueue`'ya işçinin kullandığı `BeginRun`/`EndRun`/`DequeueAsync` (internal) eklendi. İşçi geçersiz `projectId`'yi ve `ProjectsRoot` dışına çıkan yolu ikinci kez denetler ("Proje kimliği geçersiz.").
  - `BridgeOptions`'a `TempDir` ve `RunTimeout` (30 dk) eklendi; `Validate()` Görev 6'da kullanılacak. `RolesDir` varsayılanı: çalışan dosyadan yukarı doğru `roles/degismez-kurallar.md` taşıyan ilk klasör (repo içindeki `bridge/roles`).
- Görev 5 Step 4 (elle, `dotnet test` dışında): `ClaudeCliRunner` scratchpad'deki atılabilir bir konsoldan, rol dosyalarıyla ve "İki cümleyle Ankara'yı anlat." istemiyle çalıştırıldı: çıkış 0, `Status` 3090 ms'de, `Message` 6548 ms'de, `Result` 6585 ms'de geldi (akış canlı), atlanan satır 0, stderr boş, Türkçe karakterler doğru. Bu, ajanın masaüstü uygulamasındaki oturumunun içinden başlatıldı; ortam temizliği sayesinde çocuk süreç kendi abonelik girişini kullandı.

- Görev 6:
  - Ayarlar `app.Build()` sonrasında DI'daki `BridgeOptions` üzerinden doğrulanır (test sunucusunun ayarları da görülsün diye); geçersizse nedenler stderr'e Türkçe yazılır ve `InvalidOperationException` ("Köprü ayarları geçersiz, servis açılmadı: …") fırlatılır. Rol dosyalarının varlığı da denetlenir.
  - Belirteç karşılaştırması iki tarafın SHA-256 özeti üzerinden `CryptographicOperations.FixedTimeEquals` ile (uzunluk da sızmaz).
  - Ek doğrulama iletileri (planda yoktu): boş gövde "İstek gövdesi boş olamaz.", `approve` alanı yoksa "Karar (approve) belirtilmeli.", iptal edilemeyen iş "Bu iş iptal edilemez." (409), bulunamayan iş `404 {"error":"İş bulunamadı."}`.
  - Karar ve iptal olaylarının ajanı `kullanici`; metin "Onaylandı." / "Onaylandı: <not>" / "Reddedildi: <not>" / "İptal edildi.". Onayda not isteğe bağlı.
  - Koşan işin iptali: `JobQueue.TryCancel` ile süreç durdurulur, uç durum `Running`'den çıkana dek en çok 10 sn bekleyip işi döner (`200`, `cancelled`).
  - SSE `Content-Type: text/event-stream; charset=utf-8`, `Cache-Control: no-cache`; `Last-Event-ID` başlığı; akış istemci kapatana dek açık kalır (iş bitince kapanmaz).
- Paket: `Microsoft.AspNetCore.Mvc.Testing` 8.0.11 (onaylı listede; MIT; `WebApplicationFactory` ile API testleri için; yalnız test projesinde).

## Sorunlar

Çözülen:
- İlk denemede `claude -p` çıkış 1: `"is_error":true,"result":"Failed to authenticate: OAuth session expired and could not be refreshed"`; `claude auth status` → `loggedIn: false`. İlyas `claude auth login` ile yeniden girdi; ardından `loggedIn: true, authMethod: "claude.ai", subscriptionType: "max"` ve bütün koşular çıkış 0.

Açık: yok.

## Ertelenen bulgular

- `claude.cmd` yalnız `node_modules\@anthropic-ai\claude-code\bin\claude.exe`'yi çağırıyor. Görev 5'te `claude.cmd` verilirse yanındaki `claude.exe` çözülecek; `cmd.exe` tırnaklama sorunları ve süreç ağacı öldürme böylece sadeleşir.
- `result.subtype` hata durumunda da `"success"`; hata tespiti `is_error` ile yapılmalı (Görev 3).
- Alt ajan `assistant` satırları `subagent_type` alanını doğrudan taşıyor; Görev 3 adı önce buradan, yoksa `tool_use.id` eşlemesinden okuyacak.
- `thinking` blokları metinsiz geliyor; olay üretmeyecek.

## İlyas'tan beklenen

Şimdilik yok.

## Mimara sorular

1. **Liste dışı araçlar:** `--allowedTools Read,Glob,Grep,WebSearch,WebFetch` ve `dontAsk` ile araştırma koşusu `Agent` (alt ajan) ve `ToolSearch` araçlarını izin reddi olmadan kullandı (`samples/arac.jsonl`). Alt ajan aynı izin listesine tabi (Bash/PowerShell/Write reddedildi), yani dosya yazamıyor; ama araç listesinin "başka araç eklenmez" kuralı pratikte `Agent`'ı dışarıda tutmuyor. `--disallowedTools Agent` eklensin mi, yoksa alt ajan kabul mü (spec şef/alt ajan ayrımını zaten bekliyor)?
2. **Kullanıcı ayarlarının sızması:** çocuk koşuya kullanıcının global eklentileri, hook'ları (superpowers `SessionStart` çıktısı sistem istemine giriyor) ve MCP sunucuları giriyor. Sabit komuta `--strict-mcp-config` ve `--setting-sources project` (ya da eşdeğeri) eklenmesi düşünülsün mü? Görev 5 şimdilik plandaki sabit komutla yazılacak.
