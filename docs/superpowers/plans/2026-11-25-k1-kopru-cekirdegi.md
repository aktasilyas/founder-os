# K1 Köprü Çekirdeği Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** İlyas'ın Windows bilgisayarında çalışan bir .NET servisi: bir fikir metni alır, kuyruğa koyar, `claude -p` ile araştırma koşusunu başlatır, olayları canlı akıtır, sonucu kaydeder ve İlyas'ın kararını bekler. `curl` ile uçtan uca çalışır.

**Architecture:** Tek ASP.NET Core projesi, klasörle ayrılmış katmanlar (`Domain`, `Application`, `Infrastructure`, `Api`). Aynı anda tek koşu; her koşu ayrı bir `claude` süreci, olaylar sürecin `stream-json` çıktısından ayrıştırılır. Durum ve olaylar SQLite'ta; canlı akış SSE.

**Tech Stack:** .NET (makinedeki en yeni LTS; `net10.0` yoksa `net8.0`), ASP.NET Core minimal API, `Microsoft.Data.Sqlite`, xUnit, `Microsoft.AspNetCore.Mvc.Testing`. Claude Code CLI (kurulu, abonelikle giriş yapılmış).

**Spec:** `docs/superpowers/specs/2026-11-25-ajan-takimi-ilk-dilim-design.md`. Kurallar: `bridge/AGENTS.md`. Roller: `bridge/roles/degismez-kurallar.md`, `bridge/roles/arastirmaci.md` (mimar yazdı, değiştirme).

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Kök `AGENTS.md` içindeki "yalnızca localhost", "ajanı uygulamanın başlatması kapsam dışı" satırları web uygulaması içindir, köprüye uygulanmaz.
- Rapor: `docs/superpowers/reports/2026-11-25-k1-kopru-cekirdegi-rapor.md`; her görevden sonra güncelle, commit et, push et.
- Bir görev `bridge/` içinde şu üçü yeşilken biter: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- `mobile/`, `src/` ve `bridge/roles/` değiştirilmez.
- Koşu komutu sabittir: `claude -p --output-format stream-json --verbose --permission-mode dontAsk --allowedTools <liste> --append-system-prompt-file <dosya>`; istem stdin'den UTF-8 verilir ve stdin kapatılır. `--bare`, `bypassPermissions` ve `--dangerously-skip-permissions` yasak.
- Çocuk sürecin ortamından `ANTHROPIC_API_KEY` ve `ANTHROPIC_AUTH_TOKEN` çıkarılır.
- Araştırma aşamasının araç listesi: `Read,Glob,Grep,WebSearch,WebFetch`. Başka araç eklenmez.
- Sınırlar: istem en çok 8000 karakter; olay metni en çok 2000 karakter, araç özeti en çok 200; koşu süresi en çok 30 dakika; aynı anda 1 koşu.
- `projectId` deseni `^[a-z0-9][a-z0-9-]{0,39}$`.
- Ayarlar ortam değişkeniyle: `Bridge__Token` (zorunlu, en az 32 karakter), `Bridge__ProjectsRoot` (zorunlu), `Bridge__DbPath` (varsayılan `%LOCALAPPDATA%\FounderOS\bridge.db`), `Bridge__ClaudePath` (varsayılan `claude`), `Bridge__Urls` (varsayılan `http://127.0.0.1:5080`), `Bridge__RolesDir` (varsayılan repo içindeki `bridge/roles`).
- Kullanıcıya dönen hata metinleri Türkçedir; kod tanımlayıcıları İngilizcedir.

## Review Focus

1. **Bozuk ya da tanınmayan çıktı satırı:** JSON olmayan, yarım ya da bilinmeyen `type` taşıyan satır koşuyu düşürmez; atlanır ve sayısı günlüğe yazılır. Test: Görev 3.
2. **Giriş yapılmamış ya da sınırı dolmuş abonelik:** `claude` sıfırdan farklı kodla ya da `is_error: true` sonuçla biterse iş `Failed` olur ve `error` alanı okunur bir Türkçe cümle + CLI'nin kendi iletisini taşır; iş kapıya gelmez. Test: Görev 5.
3. **Çift karar:** aynı işe iki kez karar gönderilirse ikincisi 409 alır ve ilk karar değişmez. Test: Görev 6.
4. **Akışa yeniden bağlanma:** `Last-Event-ID: n` ile bağlanan istemci `n`'den sonraki olayları eksiksiz ve yinelemesiz alır; yeniden oynatma ile canlı akış arasında boşluk kalmaz. Test: Görev 6.
5. **Koşu sırasında köprünün kapanması:** yeniden açılışta `Running` kalan iş "Köprü yeniden başladı, koşu yarıda kaldı." hatasıyla `Failed` olur, `Queued` işler sıraya geri girer. Test: Görev 5.
6. **Türkçe karakter:** istemdeki ve çıktıdaki `ç ğ ı ö ş ü İ` SQLite'a ve SSE'ye bozulmadan ulaşır. Test: Görev 5 (sahte koşucu) ve Görev 7 (gerçek koşu).

---

### Task 1: Deneme (atılabilir)

Amaç: araçların bu makinede beklendiği gibi davrandığını görmek ve ayrıştırıcı için gerçek örnek satırlar toplamak. Bu görevde ürün kodu yazılmaz.

**Files:**
- Create: `bridge/spike/README.md` (bulgular), `bridge/spike/samples/basit.jsonl`, `bridge/spike/samples/arac.jsonl`, `bridge/spike/samples/alt-ajan.jsonl`, `bridge/spike/samples/hata.jsonl`
- Create (atılabilir): `bridge/spike/Runner/` (tek dosyalık konsol uygulaması)

- [ ] **Step 1:** `claude --version`, `dotnet --version`, `where claude` çıktısını `README.md`'ye yaz. `claude` bir `.cmd` ise tam yolunu ve nasıl başlatıldığını not et.
- [ ] **Step 2:** Boş bir geçici klasörde, `ANTHROPIC_API_KEY` tanımsızken, Global Constraints'teki komutla "İki cümleyle Ankara'yı anlat." istemini çalıştır (araç listesi `Read`). Çıktıyı `basit.jsonl` olarak kaydet. Beklenen: ilk satırlarda `system`/`init`, son satırda `type: "result"`, `is_error: false`, Türkçe karakterler bozulmamış.
- [ ] **Step 3:** Aynı komutu araştırma araç listesiyle "Flutter'ın güncel kararlı sürümünü bul ve kaynağıyla yaz." istemiyle çalıştır → `arac.jsonl`. Beklenen: `WebSearch` ya da `WebFetch` için `tool_use` bloğu, izin reddi yok.
- [ ] **Step 4:** Bir alt ajan çağıran istemle çalıştır ("Bir alt ajan başlat; görevi bu klasördeki dosyaları saymak olsun.") → `alt-ajan.jsonl`. `parent_tool_use_id` dolu satır var mı, alt ajanın adı hangi alanda geliyor, README'ye yaz.
- [ ] **Step 5:** Hata yolunu kaydet: araç listesinde olmayan bir işi iste (dosya yazdır) → `hata.jsonl`. İzin reddinin akışta nasıl göründüğünü README'ye yaz.
- [ ] **Step 6:** `bridge/spike/Runner` içinde `System.Diagnostics.Process` ile Step 2 komutunu başlat: `RedirectStandardInput/Output/Error = true`, `StandardOutputEncoding = UTF8`, stdin'e BOM'suz UTF-8 yaz ve kapat, stdout'u satır satır oku ve her satırı varış saatiyle yazdır. Beklenen: satırlar koşu bitmeden, akarak geliyor; çıkış kodu 0.
- [ ] **Step 7:** `samples/` dosyalarında hesap e-postası, belirteç ya da kişisel yol varsa `<gizlendi>` ile değiştir. README'ye şu soruların yanıtını yaz: abonelikle çalıştı mı (init satırındaki kimlik alanı ne diyor); akış canlı mı; alt ajan ayrılabiliyor mu; `--append-system-prompt-file` kabul edildi mi; karşılaşılan sürüm farkları.
- [ ] **Step 8:** Commit (`chore(bridge): spike findings and stream samples`), raporu güncelle, push.

**Dur kuralı:** Step 2 ya da Step 6 beklendiği gibi çıkmazsa (abonelikle çalışmıyor, çıktı akmıyor, süreç başlatılamıyor) raporu "takıldı" yap, push et ve dur. Diğer adımlardaki sapmalar rapora yazılır ve devam edilir; örnek satırların biçimi bu plandaki tariften farklıysa **örnekler doğrudur**, Görev 3 onlara göre yazılır.

### Task 2: İskelet ve iş durum makinesi

**Files:**
- Create: `bridge/FounderOs.Bridge.sln`, `bridge/src/FounderOs.Bridge/FounderOs.Bridge.csproj`, `bridge/src/FounderOs.Bridge/Program.cs`, `bridge/src/FounderOs.Bridge/Domain/Job.cs`, `Domain/JobTransitions.cs`, `Domain/BridgeEvent.cs`, `Domain/ProjectId.cs`, `Application/IClock.cs`
- Test: `bridge/tests/FounderOs.Bridge.Tests/Domain/JobTransitionsTests.cs`, `Domain/ProjectIdTests.cs`

**Interfaces (Produces):**

```csharp
public enum JobStatus { Queued, Running, WaitingGate, Approved, Rejected, Failed, Cancelled }
public enum Stage { Research }
public enum EventType { Status, Message, Tool, Gate, Result, Error }

public sealed record Job(Guid Id, string ProjectId, Stage Stage, string Input, JobStatus Status,
    string? SessionId, string? Result, string? Error, string? DecisionNote,
    DateTimeOffset CreatedAt, DateTimeOffset UpdatedAt);

public sealed record BridgeEvent(Guid JobId, long Seq, DateTimeOffset Ts, string Agent, EventType Type, string Text);

public static class JobTransitions { public static bool CanMove(JobStatus from, JobStatus to); }
public static class ProjectId { public static bool IsValid(string? value); }
public interface IClock { DateTimeOffset UtcNow { get; } }
```

- [ ] **Step 1: Başarısız test.** `JobTransitionsTests`: 49 çiftin tamamını tablo olarak dene. İzinli olanlar yalnız şunlar: `Queued→Running`, `Queued→Cancelled`, `Running→WaitingGate`, `Running→Failed`, `Running→Cancelled`, `WaitingGate→Approved`, `WaitingGate→Rejected`. `ProjectIdTests`: geçerli `not-defteri`, `a`, `x1`; geçersiz `null`, `""`, `-a`, `A`, `a_b`, `../x`, `a/b`, `a b`, 41 karakter.
- [ ] **Step 2:** `dotnet test` → derleme hatasıyla kırmızı.
- [ ] **Step 3:** Türleri yaz. `Program.cs` şimdilik yalnız `GET /api/health` → `200 {"status":"ok"}`.
- [ ] **Step 4:** Üç komut yeşil.
- [ ] **Step 5:** Commit `feat(bridge): project skeleton and job state machine`, rapor, push.

### Task 3: stream-json ayrıştırıcı

**Files:**
- Create: `bridge/src/FounderOs.Bridge/Application/StreamJsonParser.cs`
- Test: `bridge/tests/FounderOs.Bridge.Tests/Application/StreamJsonParserTests.cs` (girdi: `bridge/spike/samples/*.jsonl`, test projesine içerik olarak bağlanır)

**Interfaces (Produces):**

```csharp
public sealed record ParsedLine(string Agent, EventType Type, string Text,
    string? SessionId = null, bool IsFinal = false, bool IsError = false, string? FullResult = null);

public sealed class StreamJsonParser   // koşu başına bir örnek; durum tutar
{
    public IReadOnlyList<ParsedLine> Parse(string line);
    public int SkippedLines { get; }
}
```

Eşleme (örnekler farklı gösterirse örnekler geçerli):

| Satır | Çıktı |
|---|---|
| `system` / `init` | `Status`, ajan `sef`, metin "Koşu başladı", `SessionId` dolu |
| `assistant`, içerik bloğu `text` | `Message`, metin 2000'de kesilir (sonuna `…`) |
| `assistant`, içerik bloğu `tool_use` | `Tool`, metin `<araç adı>: <girdinin tek satır özeti>`, 200'de kesilir. Alt ajan başlatan araçsa (`tool_use.id` → alt ajan adı) eşlemesi saklanır |
| `parent_tool_use_id` dolu satır | Ajan = saklanan alt ajan adı; eşleme yoksa `alt-ajan` |
| `parent_tool_use_id` boş | Ajan = `sef` |
| `result` | `Result` (`is_error` ise `Error`), `IsFinal = true`, `FullResult` = kesilmemiş sonuç metni |
| `user` (araç sonucu), `stream_event`, bilinmeyen tür | Olay yok |
| JSON değil / boş | Olay yok, `SkippedLines` artar |

- [ ] **Step 1: Başarısız testler.** `basit.jsonl` → ilk olay `Status` + `SessionId` boş değil; son olay `IsFinal`, `IsError == false`, `FullResult` Türkçe karakter içerir. `arac.jsonl` → en az bir `Tool` olayı, metni `WebSearch:` ya da `WebFetch:` ile başlar, 200 karakteri geçmez. `alt-ajan.jsonl` → ajanı `sef` olmayan en az bir olay. `hata.jsonl` → ayrıştırma istisna atmaz. Elle yazılmış satırlar: `"{bozuk"` ve `""` → 0 olay, `SkippedLines == 2`; `{"type":"gelecek_tur"}` → 0 olay, `SkippedLines == 0`; 5000 karakterlik `text` bloğu → metin uzunluğu 2000.
- [ ] **Step 2:** Kırmızıyı gör.
- [ ] **Step 3:** `System.Text.Json` (`JsonDocument`) ile yaz; hiçbir girdi istisna fırlatmaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): stream-json parser`, rapor, push.

### Task 4: SQLite deposu ve olay dağıtıcı

**Files:**
- Create: `Application/IJobStore.cs`, `Application/EventHub.cs`, `Infrastructure/SqliteJobStore.cs`, `Infrastructure/Schema.sql` (gömülü kaynak)
- Test: `tests/.../Infrastructure/SqliteJobStoreTests.cs`, `tests/.../Application/EventHubTests.cs`

**Interfaces (Produces):**

```csharp
public sealed record JobPatch(string? SessionId = null, string? Result = null, string? Error = null, string? DecisionNote = null);

public interface IJobStore
{
    Task<Job> CreateAsync(string projectId, Stage stage, string input, CancellationToken ct);
    Task<Job?> GetAsync(Guid id, CancellationToken ct);
    Task<IReadOnlyList<Job>> ListAsync(string? projectId, CancellationToken ct);   // yeni → eski
    // Durumu ve olayı tek transaction'da yazar. from eşleşmezse null döner, hiçbir şey yazmaz.
    Task<BridgeEvent?> TryMoveAsync(Guid id, JobStatus from, JobStatus to, JobPatch patch,
        string agent, EventType type, string text, CancellationToken ct);
    Task<BridgeEvent> AppendEventAsync(Guid id, string agent, EventType type, string text, CancellationToken ct);
    Task<IReadOnlyList<BridgeEvent>> ReadEventsAsync(Guid id, long afterSeq, CancellationToken ct);
    Task<IReadOnlyList<Job>> ListByStatusAsync(JobStatus status, CancellationToken ct);
}

public sealed class EventHub
{
    public void Publish(BridgeEvent e);
    // Önce depodan afterSeq sonrası, ardından canlı; yineleme ve boşluk yok.
    public IAsyncEnumerable<BridgeEvent> SubscribeAsync(Guid jobId, long afterSeq, CancellationToken ct);
}
```

Şema: `jobs(id TEXT PK, project_id, stage, input, status CHECK(...yedi değer...), session_id, result, error, decision_note, created_at INTEGER, updated_at INTEGER)`; `events(job_id REFERENCES jobs, seq INTEGER, ts INTEGER, agent, type, text, PRIMARY KEY(job_id, seq))`; `events` için UPDATE ve DELETE'i `RAISE(ABORT)` ile engelleyen iki tetikleyici. Zaman UTC milisaniye. `seq` iş başına 1'den artar. `CreateAsync` işi `Queued` yazar ve aynı transaction'da `Status` olayı "Sıraya alındı" ekler.

- [ ] **Step 1: Başarısız testler** (geçici dosya veritabanı, sabit saat): oluştur → oku aynı değerler, 1 olay; `TryMoveAsync(Queued→Running)` iki kez → ilki olay döner, ikincisi `null`, olay sayısı 2; `events` üzerinde ham `UPDATE` ve `DELETE` hata verir; geçersiz durum metni CHECK'e takılır; `"çğıöşüİ"` içeren girdi ve olay metni aynen okunur; `ReadEventsAsync(id, 1)` yalnız `seq > 1`. `EventHub`: 3 olay yazılmış işe `afterSeq: 1` ile abone ol, sonra 2 olay yayınla → sırayla seq 2,3,4,5, yineleme yok; yeniden oynatma sırasında yayınlanan olay kaybolmaz.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. `EventHub.SubscribeAsync` önce canlı kanala abone olur, sonra depodan okur, canlıdan gelenlerde `seq <= sonGönderilen` olanı atar.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): sqlite job store and event hub`, rapor, push.

### Task 5: Koşucu ve iş işçisi

**Files:**
- Create: `Application/IAgentRunner.cs`, `Application/JobWorker.cs` (`BackgroundService`), `Application/JobQueue.cs`, `Application/BridgeOptions.cs`, `Infrastructure/ClaudeCliRunner.cs`
- Test: `tests/.../Application/JobWorkerTests.cs`, `tests/.../Support/FakeAgentRunner.cs`

**Interfaces:**
- Consumes: `IJobStore`, `EventHub`, `StreamJsonParser`, `IClock`.
- Produces:

```csharp
public sealed record AgentRunSpec(string WorkingDirectory, string Prompt,
    IReadOnlyList<string> AllowedTools, string SystemPromptFile, TimeSpan Timeout);

public interface IAgentRunner   // dönüş: çıkış kodu; süre dolarsa TimeoutException
{
    Task<int> RunAsync(AgentRunSpec spec, Func<string, Task> onStdoutLine, CancellationToken ct);
    string LastStderr { get; }
}

public sealed class JobQueue { public void Enqueue(Guid id); public bool TryCancel(Guid id); }
```

İşçinin bir iş için akışı:
1. `TryMove(Queued→Running)`; `null` ise atla.
2. Çalışma klasörü `ProjectsRoot/<projectId>` yoksa oluştur. Sistem istemi dosyası: `degismez-kurallar.md` + boş satır + `arastirmaci.md` → `%TEMP%\founder-os-bridge\<jobId>-system.md`.
3. Koşucuyu çalıştır; her satırı ayrıştır, her `ParsedLine` için `AppendEventAsync` + `Publish`. İlk `SessionId` işe yazılır.
4. Bitiş: `IsFinal` ve hatasız ve çıkış kodu 0 → `FullResult`'u `<çalışma klasörü>\cikti\arastirma-<jobId>.md` dosyasına yaz, `TryMove(Running→WaitingGate)` olay `Gate`, ajan `kopru`, metin `kapsam`. Aksi hâlde `Running→Failed`: sonuç satırı yoksa "Koşu sonuç vermeden bitti (çıkış kodu N).", `IsError` ise "Ajan hata bildirdi: <ileti>", süre dolduysa "Koşu 30 dakikayı aştı ve durduruldu."; ardından varsa stderr'in ilk 500 karakteri.
5. İptal: süreç ağacı öldürülür, `Running→Cancelled`.
6. Açılışta: `Running` işler → `Failed`, "Köprü yeniden başladı, koşu yarıda kaldı."; `Queued` işler oluşturulma sırasıyla kuyruğa.

`ClaudeCliRunner`: Global Constraints'teki komut; Görev 1'in README'sindeki başlatma biçimi (`.cmd` ise ona göre); `Process.Kill(entireProcessTree: true)`; ortamdan iki `ANTHROPIC_*` değişkeni çıkarılır; stdout ve stdin UTF-8.

- [ ] **Step 1: Başarısız testler** (`FakeAgentRunner` verilen satırları oynatır, çıkış kodu ve gecikme ayarlanabilir): `basit.jsonl` ile iş `WaitingGate` olur, `Result` dolu, çıktı dosyası var ve içeriği `Result` ile aynı, son olay `Gate`/`kapsam`; çıkış kodu 1 ve sonuç satırı yok → `Failed`, hata metni "Koşu sonuç vermeden bitti (çıkış kodu 1)." ile başlar, kapı olayı yok; `is_error: true` sonuç → `Failed`; `TimeoutException` → `Failed`, zaman aşımı metni; iki iş sıraya girince ikincisi birincisi bitmeden `Running` olmaz; koşu sırasında `TryCancel` → `Cancelled`; açılış kurtarma (bir `Running`, bir `Queued` kayıtla başla) → ilki `Failed` ve metni tam olarak yukarıdaki cümle, ikincisi çalışır; Türkçe girdi koşucuya `Prompt` olarak bozulmadan ulaşır; koşucuya giden `AllowedTools` tam olarak `Read,Glob,Grep,WebSearch,WebFetch`.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil. Ek olarak elle: `ClaudeCliRunner` ile Görev 1 Step 2 istemini bir konsol testinden çalıştır, çıkış kodu 0 ve akış canlı; sonucu rapora yaz (bu adım `dotnet test` içinde koşmaz).
- [ ] **Step 5:** Commit `feat(bridge): claude runner and single-slot job worker`, rapor, push.

### Task 6: API, SSE ve belirteç

**Files:**
- Create: `Api/JobEndpoints.cs`, `Api/BearerTokenMiddleware.cs`, `Api/Contracts.cs`
- Modify: `Program.cs` (DI, ayar doğrulama, Kestrel adresleri)
- Test: `tests/.../Api/JobEndpointsTests.cs` (`WebApplicationFactory`, `FakeAgentRunner`)

**Interfaces (Produces, K3'ün tüketeceği sözleşme):**

| Uç | Gövde / yanıt |
|---|---|
| `GET /api/health` | belirteçsiz; `200 {"status":"ok"}` |
| `POST /api/jobs` | `{"projectId":"not-defteri","stage":"research","input":"…"}` → `201` + iş; hatalar `400 {"error":"…"}` |
| `GET /api/jobs?projectId=` | iş listesi, yeni → eski |
| `GET /api/jobs/{id}` | iş (`result`, `error`, `decisionNote` dahil); yoksa `404` |
| `GET /api/jobs/{id}/events` | `text/event-stream`; kayıt biçimi `id: <seq>` / `event: <type küçük harf>` / `data: {"jobId","seq","ts","agent","type","text"}`; `Last-Event-ID` desteklenir; 15 saniyede bir `: ping` |
| `POST /api/jobs/{id}/decision` | `{"approve":true,"note":"…"}` → `200` + iş (`Approved`/`Rejected`); iş `WaitingGate` değilse `409 {"error":"Bu iş karar beklemiyor."}`; ret için `note` zorunlu (`400 "Ret gerekçesi boş olamaz."`) |
| `POST /api/jobs/{id}/cancel` | `Queued`/`Running` → `Cancelled`; değilse `409` |

JSON alan adları camelCase; `status` değerleri camelCase metin (`queued`, `running`, `waitingGate`, `approved`, `rejected`, `failed`, `cancelled`), `stage` ve olay `type` değerleri küçük harf (`research`; `status`, `message`, `tool`, `gate`, `result`, `error`). Belirteç: `Authorization: Bearer <Bridge__Token>`, sabit zamanlı karşılaştırma; yoksa ya da yanlışsa `401`, gövde yok. `Bridge__Token` 32 karakterden kısa ya da `Bridge__ProjectsRoot` boşsa servis açılmaz ve nedenini Türkçe yazar. Doğrulama iletileri: "Proje kimliği geçersiz.", "Fikir metni boş olamaz.", "Fikir metni en çok 8000 karakter olabilir.", "Bilinmeyen aşama.".

- [ ] **Step 1: Başarısız testler:** belirteçsiz `POST /api/jobs` → 401; `/api/health` belirteçsiz 200; dört doğrulama iletisi; geçerli iş → 201, ardından akışta `gate` olayı görülene dek oku, `GET` durumu `waitingGate`; onay → `approved`, ikinci karar → 409 ve `decisionNote` değişmedi; notsuz ret → 400; `Last-Event-ID: 2` ile bağlan → ilk kayıt `id: 3`, yineleme yok; var olmayan iş → 404; `running` işe karar → 409; ayarsız açılış istisna atar.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): job api, sse stream and bearer token`, rapor, push.

### Task 7: Gerçek koşu ve kabul

**Files:**
- Create: `bridge/README.md` (kurulum, ortam değişkenleri, `curl` örnekleri, Tailscale adımı)

- [ ] **Step 1:** `Bridge__Token` için 48 karakterlik rastgele değer üret ve kullanıcı ortam değişkeni olarak ayarla (`setx`); değeri rapora ya da repoya yazma. `Bridge__ProjectsRoot` = `C:\FounderOS\projeler`.
- [ ] **Step 2:** Servisi başlat. `curl` ile `projectId: "deneme"`, girdi: "Serbest çalışanlar için fatura ve tahsilat takibi yapan mobil uygulama" işini gönder; akışı `curl -N` ile izle. Beklenen: `status` → birkaç `tool` ve `message` → `gate`; `C:\FounderOS\projeler\deneme\cikti\arastirma-<id>.md` oluşur, altı başlığı taşır, Türkçe karakterler doğru.
- [ ] **Step 3:** Akış sürerken bağlantıyı kes, `Last-Event-ID` ile yeniden bağlan; eksik ve yinelenen olay olmadığını doğrula.
- [ ] **Step 4:** Kararı gönder (`approve: true`), durumun `approved` olduğunu gör. İkinci bir iş başlat, koşarken servisi kapat ve aç; işin `failed` ve iletinin "Köprü yeniden başladı, koşu yarıda kaldı." olduğunu gör.
- [ ] **Step 5:** Rapora yaz: koşu süresi, olay sayısı, araştırma dosyasının ilk 20 satırı, karşılaşılan sorunlar, abonelik kullanımına dair gözlem. `bridge/README.md`'yi yaz.
- [ ] **Step 6:** Commit `docs(bridge): readme and first real run`, raporu "bitti — İlyas'ın kabulünü bekliyor" yap, push.

**İlyas'tan beklenen (rapora yaz):** bilgisayara ve telefona Tailscale kurup aynı hesaba girmek; bilgisayarın Tailscale adresini `Bridge__Urls`'e eklemek (`http://127.0.0.1:5080;http://<tailscale-ip>:5080`); telefon tarayıcısından `http://<tailscale-ip>:5080/api/health` adresinin `ok` döndüğünü görmek.
