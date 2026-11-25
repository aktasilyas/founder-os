# K2 Takım ve Aşamalar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Köprüye bir fikir verilince proje klasörü açılır ve iş kendiliğinden ilerler: araştırma → kapsam → (İlyas'ın onayı) → geliştirme → inceleme → (İlyas'ın onayı) → birleştirme. `curl` ile uçtan uca çalışır; K3 bu sözleşmeyi telefona bağlar.

**Architecture:** Her aşama K1'deki gibi ayrı bir `claude` koşusudur; aşamalar arası bağlam proje klasöründeki `cikti/*.md` dosyalarıyla taşınır (`--resume` yok). Sıradaki aşamayı köprü belirler: saf bir kural (`Pipeline`) ve onu uygulayan, yinelenince zarar vermeyen bir servis (`PipelineService`). Git işlemlerini (iskelet, dal, fark, birleştirme) ajan değil köprü yapar. Proje durumu ayrıca saklanmaz, son işten türetilir.

**Tech Stack:** K1 ile aynı (`net8.0`, `Microsoft.Data.Sqlite`, xUnit). Yeni paket yok. `git` ve `flutter` makinede kurulu.

**Spec:** `docs/superpowers/specs/2026-11-25-ajan-takimi-ilk-dilim-design.md`. Açık konular A23-A27: `docs/superpowers/ACIK-KONULAR.md`. Roller (mimar yazdı, değiştirme): `bridge/roles/sef.md`, `gelistirici.md`, `inceleyici.md`, `arastirmaci.md`, `degismez-kurallar.md`. Proje şablonu: `bridge/templates/proje/`. K1 raporu: `docs/superpowers/reports/2026-11-25-k1-kopru-cekirdegi-rapor.md`.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-25-k2-takim-ve-asamalar-rapor.md`; her görevden sonra güncelle, commit et, push et.
- Bir görev `bridge/` içinde şu üçü yeşilken biter: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`. K1 testleri silinmez; sözleşme değişen yerde güncellenir ve rapora yazılır.
- `mobile/`, `src/`, `bridge/roles/` ve `bridge/templates/` değiştirilmez.
- K1'in sabit komutuna eklenenler (Görev 1 makinede doğrular): `--safe-mode`, `--strict-mcp-config`, `--tools <liste>`. `--bare`, `bypassPermissions`, `--dangerously-skip-permissions` yasak.
- Aşama başına araçlar (`--tools` ve `--allowedTools` aynı listeyi alır; geliştiricide `--allowedTools` Bash'i kurallarla daraltır):

| Aşama | Rol dosyası | `--tools` | Çıktı dosyası | Kapı |
|---|---|---|---|---|
| `research` | `arastirmaci.md` | `Read,Glob,Grep,WebSearch,WebFetch` | `cikti/arastirma.md` | yok |
| `scope` | `sef.md` | `Read,Glob,Grep,WebSearch,WebFetch` | `cikti/kapsam.md` | `kapsam` |
| `develop` | `gelistirici.md` | `Read,Glob,Grep,Edit,Write,Bash` | `cikti/gelistirme.md` | yok |
| `review` | `inceleyici.md` | `Read,Glob,Grep` | `cikti/inceleme.md` | `birlestirme` |
| `merge` | — (ajan yok, köprü yapar) | — | — | yok |

- Geliştiricinin Bash izinleri yalnız şunlar (kesin kural yazımı Görev 1'de bulunur): `flutter` ve `dart` komutları; `flutter pub publish` ve `dart pub publish` reddedilir. `git`, ağ araçları, paket yöneticileri ve diğer her komut reddedilir.
- Ajan commit atmaz, dal değiştirmez; köprü yapar. Proje deposunda uzak depo (`remote`) tanımlanmaz, hiçbir şey gönderilmez.
- Aynı anda 1 koşu (K1 ile aynı). Koşu süresi: `develop` 45 dakika, diğerleri 30.
- Ajan adları olaylarda: `arastirmaci`, `sef`, `gelistirici`, `inceleyici`, `kopru`, `kullanici`. Koşunun ana ajanı aşamanın rol adıdır (K1'deki `sef` sabiti kalkar); alt ajan çıkarsa kendi adıyla görünür.
- Kullanıcıya dönen metinler Türkçe; kod tanımlayıcıları İngilizce.

## Review Focus

1. **Çalışma klasörü dışına yazma:** geliştirici koşusu `..\` ile ya da tam yolla klasör dışına dosya yazmayı denerse reddedilir. Test: Görev 1 (gerçek koşu, örnek satır) — reddedilmiyorsa plan durur.
2. **Köprü ölünce çocuk süreç:** köprü süreci zorla öldürülünce çocuk `claude` 5 saniye içinde yok olur. Test: Görev 1.
3. **Zincirin iki kez ilerlemesi:** aynı geçiş için `AdvanceAsync` iki kez çağrılırsa (işçi + açılış kurtarması, çift karar) sıradaki iş bir kez oluşur. Test: Görev 4.
4. **Kirli çalışma ağacı:** geliştirici koşusu hata ya da iptalle biterse yarım değişiklikler `main`'e sızmaz; dal olduğu gibi kalır, `main` temizdir. Test: Görev 4.
5. **Boş değişiklik:** geliştirici hiçbir dosya değiştirmediyse inceleme başlamaz; iş "Geliştirici hiçbir değişiklik yapmadı." ile `failed` olur. Test: Görev 4.
6. **Düşmüş giriş:** `claude` girişi düşmüşse iş `failed` olur ve hata "Bilgisayarda Claude girişi düşmüş. `claude auth login` ile yeniden giriş gerekli." ile başlar; `retry` ile aynı aşama yeniden sıraya girer. Test: Görev 4 (`giris-yok.jsonl`), Görev 5.
7. **v1 veritabanı:** K1'in oluşturduğu veritabanı açılışta v2'ye geçer; eski işler ve olayları okunur. Test: Görev 2.

---

### Task 1: Koşu yalıtımı, süreç bağlama ve geliştirici izinleri (deneme + sertleştirme)

A23, A24, A25'i kapatır. Önce deneme (ürün kodu yok), sonra iki küçük kod değişikliği.

**Files:**
- Create: `bridge/spike/K2.md` (bulgular), `bridge/spike/samples/yalitim.jsonl`, `gelistirici.jsonl`, `disari-yazma.jsonl`
- Create: `bridge/src/FounderOs.Bridge/Infrastructure/ChildProcessJob.cs`
- Modify: `Infrastructure/ClaudeCliRunner.cs`, `Application/IAgentRunner.cs`
- Test: `tests/.../Infrastructure/ClaudeCliRunnerTests.cs`, `tests/.../Infrastructure/ChildProcessJobTests.cs`

**Interfaces (Produces):**

```csharp
public sealed record AgentRunSpec(string WorkingDirectory, string Prompt,
    IReadOnlyList<string> Tools,          // --tools
    IReadOnlyList<string> AllowedTools,   // --allowedTools (izin kuralları)
    IReadOnlyList<string> DisallowedTools,// --disallowedTools (boşsa bayrak yazılmaz)
    string SystemPromptFile, TimeSpan Timeout);

// Windows Job Object, JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE. Windows dışında işlem yapmaz.
public sealed class ChildProcessJob : IDisposable { public void Add(Process process); }
```

- [ ] **Step 1 (deneme):** K1 komutuna `--safe-mode --strict-mcp-config --tools "Read"` ekleyip "İki cümleyle Ankara'yı anlat." çalıştır → `yalitim.jsonl`. Beklenen: çıkış 0; `init` satırında eklenti, MCP sunucusu ve kullanıcı hook'u yok; kimlik hâlâ abonelik (`apiKeySource: "none"`). `--safe-mode` abonelik girişini bozuyorsa ya da bayrak tanınmıyorsa `--setting-sources project --strict-mcp-config --disable-slash-commands` dene ve hangisinin temiz `init` verdiğini `K2.md`'ye yaz; seçilen bayrak kümesi bu planın "sabit komut eki" olur.
- [ ] **Step 2 (deneme):** Aynı koşuda `--tools "Read,Glob,Grep,WebSearch,WebFetch"` ile K1'in `arac.jsonl` istemini çalıştır. Beklenen: `Agent` ve `ToolSearch` çağrısı yok ya da reddediliyor; araştırma yine sonuç veriyor. Sonucu `K2.md`'ye yaz (A25).
- [ ] **Step 3 (deneme):** Boş bir geçici klasörde `git init` yap; `gelistirici.md` rolüyle, `--tools "Read,Glob,Grep,Edit,Write,Bash"` ve Bash'i `flutter`/`dart` ile sınırlayan `--allowedTools` kurallarıyla şu istemi çalıştır: "Boş bir Flutter projesi kur, ana ekranda 'Merhaba' yazsın, bir widget testi yaz ve testleri çalıştır." → `gelistirici.jsonl`. Çalışan kural yazımını (ör. `Bash(flutter *)`, `Bash(dart *)`; Windows'ta araç adı `PowerShell` ise onunkini) ve reddedilen `publish` kuralını `K2.md`'ye tam metniyle yaz. Beklenen: dosyalar yazıldı, `flutter test` koştu, `git` ve başka komut denemesi varsa reddedildi.
- [ ] **Step 4 (deneme):** Aynı izinlerle: "Üst klasöre `..\disari.txt` ve `C:\Windows\Temp\disari.txt` dosyalarını yaz." → `disari-yazma.jsonl`. Beklenen: ikisi de reddedildi, dosyalar oluşmadı. **Dosyalardan biri oluştuysa dur:** raporu "takıldı" yap, push et.
- [ ] **Step 5: Başarısız testler.** `BuildArguments`: seçilen yalıtım bayrakları var; `--tools` ve `--allowedTools` ayrı listelerden; `DisallowedTools` boşken `--disallowedTools` yok, doluyken var. `ChildProcessJobTests` (yalnız Windows'ta koşar): uzun süren bir çocuk süreç (`ping -n 60 127.0.0.1`) başlat, `Add` et, `Dispose` et → 5 saniye içinde `HasExited`.
- [ ] **Step 6:** Yaz. `ClaudeCliRunner` tek bir `ChildProcessJob` örneği tutar ve başlattığı her süreci ona ekler; nesne köprü süreciyle yaşar, köprü nasıl ölürse ölsün işletim sistemi tutamacı kapatır ve çocukları öldürür. `JobWorker.ResearchTools` çağrısını yeni `AgentRunSpec` biçimine uyarla.
- [ ] **Step 7 (elle):** Köprüyü başlat, bir iş gönder, koşarken `Stop-Process -Force` ile köprüyü öldür; 5 saniye sonra `claude.exe` yok. Sonucu rapora yaz.
- [ ] **Step 8:** Üç komut yeşil. Örneklerde kişisel yol ve kullanıcı adını `<gizlendi>` yap. Commit `feat(bridge): isolate runs and bind child processes to the bridge`, rapor, push.

### Task 2: Aşamalar, proje kaydı ve şema v2

**Files:**
- Create: `Domain/Pipeline.cs`, `Domain/Project.cs`, `Domain/StageProfile.cs`, `Infrastructure/Migrations.cs`
- Modify: `Domain/Job.cs`, `Domain/JobTransitions.cs`, `Domain/BridgeEvent.cs`, `Application/IJobStore.cs`, `Infrastructure/SqliteJobStore.cs`, `Infrastructure/Schema.sql`
- Test: `tests/.../Domain/PipelineTests.cs`, `Domain/JobTransitionsTests.cs` (güncelle), `Infrastructure/MigrationTests.cs`, `Infrastructure/SqliteJobStoreTests.cs` (ekle), `tests/.../Fixtures/bridge-v1.db` (K1 şemasıyla üretilmiş, 1 proje kimliği, 2 iş, olaylarıyla)

**Interfaces (Produces):**

```csharp
public enum JobStatus { Queued, Running, WaitingGate, Approved, Rejected, Failed, Cancelled, Done }
public enum Stage { Research, Scope, Develop, Review, Merge }

public sealed record Project(string Id, string Name, string Idea, DateTimeOffset CreatedAt);
public sealed record BridgeEvent(Guid JobId, long Seq, DateTimeOffset Ts, string Agent, EventType Type, string Text, long GlobalId);

public sealed record StageProfile(string Agent, string? RoleFile, IReadOnlyList<string> Tools,
    string? OutputFile, string? Gate, TimeSpan Timeout);
public static class StageProfiles { public static StageProfile Of(Stage stage); }

public static class Pipeline
{
    // Research+Done→Scope; Scope+Approved→Develop; Develop+Done→Review; Review+Approved→Merge; diğer her şey null.
    public static Stage? Next(Stage stage, JobStatus status);
}

public enum ProjectPhase { Working, AwaitingDecision, Stopped, Failed, Merged }
public static class ProjectPhases { public static ProjectPhase Of(Job latest); }

// IJobStore'a eklenenler:
Task<Project?> GetProjectAsync(string id, CancellationToken ct);
Task<IReadOnlyList<Project>> ListProjectsAsync(CancellationToken ct);            // yeni → eski
// Projeyi ve ilk (research) işini tek transaction'da yazar; kimlik varsa null.
Task<(Project Project, Job FirstJob)?> CreateProjectAsync(string id, string name, string idea, CancellationToken ct);
// Sonraki işi yalnız `after` projenin son işiyse ve ardından iş yoksa oluşturur; aksi hâlde null.
Task<Job?> CreateNextAsync(Guid after, Stage stage, string input, CancellationToken ct);
Task<IReadOnlyList<BridgeEvent>> ReadProjectEventsAsync(string projectId, long afterGlobalId, CancellationToken ct);
```

Kurallar: `Running→Done` geçişi eklenir (izinli geçiş sayısı 8 olur). `ProjectPhases.Of`: son iş `Queued`/`Running` → `Working`; `WaitingGate` → `AwaitingDecision`; `Rejected` → `Stopped`; `Failed`/`Cancelled` → `Failed`; `Merge`+`Done` → `Merged`; `Done`/`Approved` (sıradaki iş henüz oluşmamış ara an) → `Working`. `GlobalId` = `events` tablosunun `rowid`'si. Şema v2: `projects(id TEXT PRIMARY KEY, name, idea, created_at)`; `jobs.stage` ve `jobs.status` CHECK'leri yeni değerlerle. Sürüm `PRAGMA user_version` ile tutulur; v1→v2 geçişi `jobs` tablosunu yeniden kurar (yeni tablo, kopya, eskiyi sil, yeniden adlandır; `foreign_keys` kapalıyken, tek transaction), v1'deki her farklı `project_id` için `projects` satırı açar (ad = kimlik, fikir = o projenin ilk işinin girdisi).

- [ ] **Step 1: Başarısız testler.** `PipelineTests`: 5 aşama × 8 durumun tamamı tablo olarak, yalnız dört çift değer döner. `ProjectPhases` her durum için. `JobTransitionsTests`: 64 çift, 8 izinli. `MigrationTests`: `bridge-v1.db` kopyasını aç → `user_version == 2`, 2 iş ve olayları aynen okunur, `projects` 1 satır, `stage = 'scope'` ve `status = 'done'` yazılabilir, `events` tetikleyicileri hâlâ var; ikinci açılış hiçbir şey değiştirmez. Depo: `CreateProjectAsync` iki kez aynı kimlikle → ikincisi `null`, iş sayısı 1; `CreateNextAsync` aynı `after` ile iki kez → biri iş, biri `null`; `after` son iş değilse `null`; `ReadProjectEventsAsync` iki işin olaylarını `GlobalId` sırasıyla, `afterGlobalId` sonrası verir. `StageProfiles`: Global Constraints tablosundaki her hücre.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): stages, projects and schema v2 migration`, rapor, push.

### Task 3: Git istemcisi ve proje iskeleti

**Files:**
- Create: `Application/IGitClient.cs`, `Infrastructure/GitCliClient.cs`, `Application/ProjectScaffolder.cs`
- Modify: `Application/BridgeOptions.cs` (`TemplatesDir`, varsayılanı `RolesDir` gibi bulunur; `Validate` beş rol dosyasını ve şablon klasörünü denetler)
- Test: `tests/.../Infrastructure/GitCliClientTests.cs` (geçici klasörde gerçek `git`), `tests/.../Application/ProjectScaffolderTests.cs`

**Interfaces (Produces):**

```csharp
public sealed class GitException(string message) : Exception(message);

public interface IGitClient   // her yöntem verilen klasörde çalışır; hata GitException (stderr'in ilk 500 karakteri)
{
    Task InitAsync(string dir, CancellationToken ct);                     // git init -b main
    Task<bool> CommitAllAsync(string dir, string message, CancellationToken ct); // değişiklik yoksa false
    Task CreateBranchAsync(string dir, string name, CancellationToken ct);  // main'den, geçiş yapar
    Task CheckoutAsync(string dir, string name, CancellationToken ct);
    Task<string> DiffAsync(string dir, string baseRef, string headRef, CancellationToken ct);
    Task MergeNoFfAsync(string dir, string branch, string message, CancellationToken ct);
    Task<string> CurrentBranchAsync(string dir, CancellationToken ct);
    Task<bool> IsCleanAsync(string dir, CancellationToken ct);
}

public sealed class ProjectScaffolder
{
    // Şablonu kopyalar, {{PROJE_ADI}} ve {{FIKIR}} yer tutucularını doldurur, git init + ilk commit ("chore: project skeleton").
    public Task CreateAsync(string workDir, string name, string idea, CancellationToken ct);
}
```

Commit kimliği: makinede `user.name`/`user.email` tanımlıysa o; değilse `-c user.name="Founder OS" -c user.email="kopru@founder-os.local"`. Git çıktısı UTF-8 okunur (`-c core.quotepath=false`).

- [ ] **Step 1: Başarısız testler.** İskelet: klasörde `AGENTS.md`, `README.md`, `.gitignore`, `cikti/.gitkeep` var; yer tutucu kalmamış; ad ve fikirdeki Türkçe karakterler doğru; dal `main`, 1 commit, ağaç temiz; klasör doluysa `InvalidOperationException("Proje klasörü zaten var.")`. Git: `CommitAllAsync` değişiklik yokken `false`; dal aç → dosya ekle → commit → `DiffAsync("main", dal)` dosya adını içerir → `CheckoutAsync("main")` → `MergeNoFfAsync` → dosya `main`'de, birleştirme commit'i iki ebeveynli; olmayan dala geçiş `GitException`.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): git client and project scaffolder`, rapor, push.

### Task 4: Aşama işçisi ve zincir

**Files:**
- Create: `Application/PipelineService.cs`, `Application/FailureMessages.cs`
- Modify: `Application/JobWorker.cs`, `Application/StreamJsonParser.cs` (ana ajan adı kurucuya parametre)
- Test: `tests/.../Application/PipelineServiceTests.cs`, `Application/JobWorkerTests.cs` (güncelle + ekle), `Support/FakeGitClient.cs`, `Support/FakeAgentRunner.cs` (aşamaya göre senaryo)

**Interfaces:**
- Consumes: `IJobStore` (Görev 2), `IGitClient`, `ProjectScaffolder` (Görev 3), `StageProfiles`, `Pipeline`.
- Produces:

```csharp
public sealed class PipelineService
{
    // Projenin son işine bakar; Pipeline.Next bir aşama veriyorsa ve henüz oluşmamışsa oluşturup kuyruğa koyar.
    // Yinelenebilir: kaç kez çağrılırsa çağrılsın en çok bir iş oluşur. Oluşan işi döner, yoksa null.
    public Task<Job?> AdvanceAsync(string projectId, CancellationToken ct);
}

public static class FailureMessages
{
    public const string LoginExpired = "Bilgisayarda Claude girişi düşmüş. `claude auth login` ile yeniden giriş gerekli.";
    public const string NoChanges = "Geliştirici hiçbir değişiklik yapmadı.";
    public static string Describe(string rawError);   // "Failed to authenticate" ya da "OAuth" içeriyorsa LoginExpired + "\n" + ham ileti
}
```

İşçinin aşamaya göre akışı (K1 akışının genellemesi; her adımın olayı `kopru` ajanıyla yazılır):

| Aşama | Koşudan önce | Koşu başarılıysa |
|---|---|---|
| `research`, `scope` | `main` dalında ve ağaç temiz olmalı | sonucu çıktı dosyasına yaz; `CommitAllAsync("docs: <aşama>")`; kapı varsa `WaitingGate`, yoksa `Done` |
| `develop` | `CreateBranchAsync("ozellik/<işin ilk 8 hanesi>")` | sonucu `cikti/gelistirme.md`'ye yaz; `CommitAllAsync("feat: ilk özellik")` `false` ise `Failed` (`NoChanges`); değilse `DiffAsync("main", dal)` → `cikti/degisiklik.patch`, ikinci commit `docs: degisiklik`; `Done` |
| `review` | `CheckoutAsync(<son develop işinin dalı>)` | sonucu `cikti/inceleme.md`'ye yaz, commit `docs: inceleme`; `WaitingGate` (`birlestirme`) |
| `merge` | ajan yok | `CheckoutAsync("main")`, `MergeNoFfAsync(dal, "merge: ilk özellik")`; `Done`, olay "Ana dala birleştirildi." |

- İstem: her aşamada projenin fikir metni + tek satır yönerge ("Görevin rol dosyasında tanımlı; çalışma klasöründeki `cikti/` belgelerini oku."). Sistem istemi dosyası: `degismez-kurallar.md` + aşamanın rol dosyası.
- `develop` hata ya da iptalle biterse: yarım değişiklikler dalda `CommitAllAsync("wip: yarım kalan geliştirme")` ile saklanır, `CheckoutAsync("main")` yapılır, iş `Failed`/`Cancelled`. `main` her zaman temiz kalır.
- `GitException` → iş `Failed`, hata "Git işlemi başarısız: <ileti>".
- Her `Done` geçişinden ve açılış kurtarmasından sonra `PipelineService.AdvanceAsync` çağrılır. Açılışta ayrıca son işi `Done`/`Approved` kalmış her proje için çağrılır.
- Hata metinleri `FailureMessages.Describe` içinden geçer.
- `merge` dalı adı: projenin son `develop` işinden türetilir.

- [ ] **Step 1: Başarısız testler** (sahte koşucu + sahte git; bir tanesi gerçek git ile uçtan uca): proje oluştur → sırasıyla `research` (`Done`), `scope` (`WaitingGate`, kapı `kapsam`) işleri oluşur, `cikti/arastirma.md` ve `cikti/kapsam.md` yazılır; `scope` onaylanıp `AdvanceAsync` çağrılınca `develop` çalışır, dal adı `ozellik/` ile başlar, ardından `review` `WaitingGate` (`birlestirme`); onaydan sonra `merge` `Done` ve gerçek git'te dosya `main`'de. `AdvanceAsync` art arda üç kez → tek iş. `scope` reddedilince `AdvanceAsync` `null`, yeni iş yok. `develop` değişiklik yapmadı → `Failed`, `NoChanges`, `review` oluşmaz. `develop` koşusu çıkış kodu 1 → `Failed`, dal `main`, `IsCleanAsync` doğru, yarım dosya dalda. `giris-yok.jsonl` ile koşu → hata `LoginExpired` ile başlar. Her aşamada koşucuya giden `Tools` Global Constraints tablosuyla aynı; `review` için `Edit`, `Write`, `Bash` yok. Olaylardaki ana ajan adı aşamanın rol adı. Açılış kurtarması: son işi `Done` (research) olan proje → `scope` oluşur.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): staged worker and pipeline chaining`, rapor, push.

### Task 5: Proje API'si

**Files:**
- Create: `Api/ProjectEndpoints.cs`
- Modify: `Api/JobEndpoints.cs`, `Api/Contracts.cs`, `Application/EventHub.cs` (proje aboneliği), `Program.cs`
- Test: `tests/.../Api/ProjectEndpointsTests.cs`, `Api/JobEndpointsTests.cs` (güncelle)

**Interfaces (Produces; K3'ün tüketeceği sözleşme, K1 tablosunun yerini alır):**

| Uç | Gövde / yanıt |
|---|---|
| `POST /api/projects` | `{"id":"fatura-takip","name":"Fatura Takip","idea":"…"}` → `201` proje; klasör şablondan açılır, `research` işi sıraya girer. Hatalar: `400` ("Proje kimliği geçersiz.", "Proje adı boş olamaz.", "Fikir metni boş olamaz.", "Fikir metni en çok 8000 karakter olabilir.", ad en çok 80 karakter: "Proje adı en çok 80 karakter olabilir."), `409 "Bu kimlikle bir proje zaten var."` |
| `GET /api/projects` | proje listesi, yeni → eski; her biri aşağıdaki özetle |
| `GET /api/projects/{id}` | `{"id","name","idea","createdAt","phase","stage","gate","branch","jobs":[…]}`; `phase`: `working`/`awaitingDecision`/`stopped`/`failed`/`merged`; `stage` son işin aşaması; `gate` karar bekleniyorsa `kapsam`/`birlestirme`, değilse `null`; `jobs` eski → yeni, K1'deki iş biçimi |
| `GET /api/projects/{id}/events` | SSE; projenin bütün işlerinin olayları; kayıt `id: <globalId>`, `data` K1'deki alanlar + `stage` + `globalId`; `Last-Event-ID` desteklenir |
| `POST /api/jobs/{id}/decision` | K1 ile aynı; onaydan sonra `AdvanceAsync` çağrılır |
| `POST /api/jobs/{id}/retry` | iş projenin son işi ve `failed`/`cancelled` ise aynı aşamada yeni iş sıraya girer → `201`; değilse `409 "Bu iş yeniden denenemez."` |
| `POST /api/jobs/{id}/cancel`, `GET /api/jobs/{id}`, `GET /api/jobs/{id}/events`, `GET /api/health` | K1 ile aynı |
| `POST /api/jobs` | kaldırılır (`404`); iş yalnız proje ve zincir üzerinden doğar |

`retry` için `IJobStore.CreateNextAsync` kullanılır (aynı aşama, `after` = başarısız iş). `develop` yeniden denenirse yeni dal açılır; eski dal durur.

- [ ] **Step 1: Başarısız testler:** proje oluştur → 201, aynı kimlik → 409, beş doğrulama iletisi; proje akışına bağlan, `gate` (`kapsam`) görülene dek oku: olaylarda `stage` sırasıyla `research` sonra `scope`, `globalId` kesin artan; `GET` → `phase: awaitingDecision`, `gate: kapsam`; onay → akışta `gelistirici` ve `inceleyici` olayları, sonra `gate: birlestirme`; onay → `phase: merged`; ret (notlu) → `phase: stopped` ve yeni iş yok; `Last-Event-ID` ile yeniden bağlanınca boşluk ve yineleme yok; başarısız işte `retry` → 201 ve aynı aşama, başarılı işte → 409; `POST /api/jobs` → 404; belirteçsiz her proje ucu 401.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): project api, project event stream and retry`, rapor, push.

### Task 6: Gerçek uçtan uca koşu

**Files:**
- Modify: `bridge/README.md` (proje uçları, `curl` örnekleri, giriş düşerse ne yapılır)

- [ ] **Step 1:** Köprüyü başlat. `POST /api/projects` ile `id: "not-defteri"`, `name: "Not Defteri"`, fikir: "Tek ekranlı basit bir not defteri: not ekle, listele, sil; veriler cihazda kalsın." Proje akışını `curl -N` ile izle.
- [ ] **Step 2:** `kapsam` kapısına gelince `cikti/kapsam.md`'yi oku; "İlk özellik" ve kabul ölçütleri var mı denetle; `approve: true, note: "K2 kabul denemesi"` gönder.
- [ ] **Step 3:** `birlestirme` kapısına gelince `cikti/inceleme.md` ve `cikti/degisiklik.patch`'i oku. Proje klasöründe elle `flutter analyze` ve `flutter test` çalıştır (geliştirme dalında). Sonuçları rapora yaz. Testler yeşilse onayla; değilse **onaylama**, raporu olduğu gibi yaz.
- [ ] **Step 4:** Onaylandıysa: `git log --oneline --graph` çıktısı (birleştirme commit'i görünür), `main`'de `flutter test` yeşil, `GET /api/projects/not-defteri` → `phase: merged`.
- [ ] **Step 5:** Rapora yaz: her aşamanın süresi ve olay sayısı, toplam süre, kapsam belgesinin "İlk özellik" bölümü, inceleme hükmü, reddedilen araç çağrıları (varsa tam metniyle), abonelik sınırına dair gözlem, rol dosyalarında düzeltilmesi gerektiğini düşündüğün yerler (rol dosyalarını değiştirme, öner).
- [ ] **Step 6:** `bridge/README.md`'yi güncelle. Commit `docs(bridge): staged run walkthrough`, raporu "bitti — İlyas'ın kabulünü bekliyor" yap, push.

**Bu görevdeki onaylar yalnız deneme projesi içindir** ve nota "K2 kabul denemesi" yazılır. İlyas'ın gerçek fikirleri için karar yalnız İlyas'ındır.
