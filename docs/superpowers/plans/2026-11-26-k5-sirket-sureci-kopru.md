# K5 Şirket Süreci (Köprü) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Köprü tek özellikte durmaz: kapsam onayından sonra mimar ajan mimariyi ve yol haritasını yazar, İlyas planı onaylar, sonra yol haritasındaki her iş sırayla görev tanımı → geliştirme → doğrulama → inceleme → birleştirme döngüsünden geçer. Kalite eşiğini geçen iş kendiliğinden birleşir; geçemeyen sınırlı sayıda düzeltme turundan sonra İlyas'a gelir. Her kapıda "düzelt" seçeneği, rol başına model ve iş başına token ölçümü vardır.

**Architecture:** Aşama sırası yine köprüde kodlanmış saf bir kuraldır, ama artık yalnız son işe değil projenin iş geçmişine ve yol haritasına bakar (`Pipeline.Next(jobs, features)`). Yol haritası veritabanında durur (`features`); bir işin durumu saklanmaz, işlerinden türetilir. Ajanlar dosya yazmaz: mimarın son iletisini köprü böler, ayrıştırır ve kaydeder. Kalite eşiği saf bir fonksiyondur (`QualityGate`) ve girdisini köprünün kendi ölçtükleri (fark, `pubspec.yaml`, doğrulama) ile inceleme belgesinden alır.

**Tech Stack:** K4 ile aynı (`net8.0`, `Microsoft.Data.Sqlite`, xUnit). Yeni paket yok.

**Spec:** `docs/superpowers/specs/2026-11-25-sirket-sureci-design.md` (dilim tablosunda K5; telefon tarafı ayrı plan, K5b). Mimarın yazdığı dosyalar (içerikleri değiştirilmez): `bridge/roles/mimar-plan.md`, `bridge/roles/mimar-gorev.md`, `bridge/sonraki/` (yeni `sef.md`, `gelistirici.md`, `inceleyici.md`, şablon `AGENTS.md`). Açık konular: A40-A43.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-26-k5-sirket-sureci-kopru-rapor.md`; her görevden sonra güncelle, commit et, push et. Rapora ve örnek dosyalara Tailscale adresi, kullanıcı klasörü yolu ve belirteç yazılmaz (`<gizlendi>`).
- Bir görev `bridge/` içinde `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test` yeşilken biter. Sözleşmesi değişen mevcut testler güncellenir ve rapora yazılır; test silinmez.
- `mobile/` ve `src/` değiştirilmez. `bridge/roles/`, `bridge/templates/` ve `bridge/sonraki/` dosyalarının içeriği değiştirilmez; yalnız Görev 5 `bridge/sonraki/` altındakileri yerlerine taşır.
- Aşamalar (`<klasör>` = `cikti/ozellikler/<iki haneli no>-<slug>`, ör. `cikti/ozellikler/03-not-silme`):

| Aşama | Ajan | Rol dosyası | `--tools` | Çıktı | Kapı | Süre | Model |
|---|---|---|---|---|---|---|---|
| `research` | `arastirmaci` | `arastirmaci.md` | `Read,Glob,Grep,WebSearch,WebFetch` | `cikti/arastirma.md` | yok | 30 dk | `sonnet` |
| `scope` | `sef` | `sef.md` | aynı | `cikti/kapsam.md` | `kapsam` | 30 dk | `sonnet` |
| `plan` (yeni) | `mimar` | `mimar-plan.md` | `Read,Glob,Grep` | `cikti/mimari.md` + `cikti/yol-haritasi.md` | `plan` | 30 dk | `opus` |
| `spec` (yeni) | `mimar` | `mimar-gorev.md` | `Read,Glob,Grep` | `<klasör>/gorev.md` | yok | 30 dk | `opus` |
| `develop` | `gelistirici` | `gelistirici.md` | K4 ile aynı | `<klasör>/gelistirme.md`, `<klasör>/degisiklik.patch` | yok | 45 dk | `sonnet`; ikinci inceleme düzeltmesinde `opus` |
| `verify` | `kopru` | — | — | `<klasör>/dogrulama.md` | yok | 30 dk | — |
| `review` | `inceleyici` | `inceleyici.md` | `Read,Glob,Grep` | `<klasör>/inceleme.md` | `birlestirme`, yalnız eşik geçilemeyince | 30 dk | `opus` |
| `merge` | `kopru` | — | — | — | yok | — | — |

- Model takma adı koşuya `--model <ad>` ile verilir (belgeden doğrulandı: `sonnet`, `opus`, `haiku`, `fable` ya da tam model adı; abonelikte varsayılan Opus). Varsayılanlar yukarıdaki tablo; `Bridge__Models__<ajan>` ve `Bridge__EscalationModel` ile değişir. `--bare`, `bypassPermissions`, `--dangerously-skip-permissions` yasak; K2 yalıtım bayrakları aynen kalır.
- Düzeltme turları: doğrulama kırmızıysa geliştirici art arda en çok 1 kez daha çalışır; inceleme eşiği geçemezse en çok 2 düzeltme turu yapılır (ikincisi `EscalationModel` ile). Sonrası İlyas'a gelir. Elle `retry` bu sayaçları sıfırlamaz; İlyas'ın "düzelt" kararı sıfırlar.
- Kendiliğinden birleştirme yalnız `QualityGate` geçince ve yalnız proje deposunun `main` dalına yapılır. Uzak depo yok, hiçbir şey gönderilmez. Karar kapıları (`kapsam`, `plan`, `birlestirme`) yalnız `POST /api/jobs/{id}/decision` ile geçilir.
- Ajan dosya yazmaz (geliştirici hariç), commit atmaz, dal değiştirmez. Aynı anda 1 koşu.
- API geriye uyumludur: mevcut alanların adı ve anlamı değişmez, yenileri eklenir (telefondaki K4 uygulaması çökmeden çalışmayı sürdürmeli). Enum metinleri camelCase: `plan`, `spec`, `revised`, `verifyFix`, `reviewFix`, `userFix`, `revise`, `feature`, `fix`, `request`.
- Eski işler (`featureSeq`'siz `develop`, `verify`, `review`, `merge`; K4'ten kalan projeler): K4 kurallarıyla koşar (çıktı `cikti/` köküne, inceleme her zaman kapıya, kendiliğinden düzeltme yok).
- Kullanıcıya dönen metinler Türkçe; kod tanımlayıcıları İngilizce.

## Review Focus

1. **Sonsuz düzeltme:** bir işte inceleme düzeltmesi 2'yi, art arda doğrulama düzeltmesi 1'i aşmaz; başarısız bir düzeltme işini `retry` etmek yeni tur hakkı vermez. Test: Görev 4 (`FixBudget` tablosu), Görev 6.
2. **Fark kendini içermesin:** ikinci turda `degisiklik.patch` önceki yamayı ve `cikti/` belgelerini içermez; dosya alanı denetimi `cikti/` yollarını saymaz. Test: Görev 6 (gerçek git).
3. **Bozuk mimar çıktısı:** `# Yol haritası` satırı yoksa, numaralı satır yoksa ya da 12'den çok madde varsa plan işi anlaşılır bir Türkçe hatayla `failed` olur, yol haritası yazılmaz, `retry` yeniden koşar. Test: Görev 4, 5.
4. **Eşik gevşek okunmasın:** hüküm satırı yoksa, etiket `[KRİTİK]` ya da `[Önemli]` yazıldıysa, alan dışı tek dosya değiştiyse, onaysız tek paket eklendiyse iş kendiliğinden birleşmez. Test: Görev 4 (`QualityGate` tablosu).
5. **Çift ilerleme:** karar isteği ile işçi aynı anda zinciri ilerletirse tek iş oluşur; aynı kapıya ikinci karar `409`. Test: Görev 5.
6. **Süren eski proje:** v3 veritabanı v4'e geçer; K4'te birleştirme kapısında bekleyen proje onaylanınca birleşir ve `merged` olur. Test: Görev 2, 6.
7. **Yarıda kalan düzeltme:** düzeltme koşusu düşerse ya da köprü ölürse yarım iş dalda saklanır; `retry` aynı dalda sürer, yeni dal açmaz. Test: Görev 6.
8. **Başlamış işi çıkarma:** işi oluşmuş ya da birleşmiş madde yol haritasından çıkarılamaz; istek eklerken zincir boştaysa bir kez başlar. Test: Görev 7.

---

### Task 1: Deneme (ürün kodu yok)

**Files:**
- Create: `bridge/spike/K5.md`, `bridge/spike/samples/model-sonnet.jsonl`, `model-opus.jsonl`, `mimar-plan-ornek.md`, `mimar-gorev-ornek.md`

Bütün koşular K2'deki gibi: ortamdan `ANTHROPIC_*` ve `CLAUDE*` çıkarılmış, geçici klasörde, köprünün sabit komutuyla (`bridge/spike/K2.md`).

- [ ] **Step 1:** Sabit komuta `--model sonnet --tools "Read" --allowedTools "Read"` ekleyip "İki cümleyle Ankara'yı anlat." çalıştır → `model-sonnet.jsonl`; aynısını `--model opus` ile → `model-opus.jsonl`. `K5.md`'ye yaz: çıkış kodu, `init.model`, `apiKeySource`, sonuç satırındaki `usage` alanları, `total_cost_usd`, `duration_ms`, `num_turns`, `modelUsage` anahtarları. Beklenen: ikisi de çıkış 0, `apiKeySource: "none"`, `init.model` sırasıyla bir Sonnet ve bir Opus modeli. **`--model sonnet` abonelikle çalışmıyorsa dur:** raporu "takıldı" yap, push et.
- [ ] **Step 2:** Geçici klasörde `git init`; `ProjectsRoot` altındaki bitmiş bir deneme projesinden `cikti/arastirma.md` ve `cikti/kapsam.md` dosyalarını kopyala. `mimar-plan.md` rolüyle (`degismez-kurallar.md` + rol), `--model opus --tools "Read,Glob,Grep"`, istem: `<o projenin fikri>` + boş satır + `Kuruluş: mimariyi ve yol haritasını yaz.` Son iletiyi `mimar-plan-ornek.md` olarak kaydet. `K5.md`'ye evet/hayır yaz: ilk satır `# Mimari` mi; tam olarak `# Yol haritası` satırı var mı; `## Özellikler` altındaki satırlar `1. Ad: cümle` biçiminde mi, kaç tane; `## Bağımlılıklar` satırları ``- `paket`: neden`` biçiminde mi; token ve süre.
- [ ] **Step 3:** Aynı klasörde örnek çıktıyı `cikti/mimari.md` ve `cikti/yol-haritasi.md` olarak böl ve yaz. `mimar-gorev.md` rolüyle, istem (Görev 5'teki tablo): `Sıradaki iş 1 (özellik): <ilk özelliğin adı>. Özet: <cümlesi>` + `İşin klasörü: cikti/ozellikler/01-<slug>` + `Son inceleme: yok`. Son iletiyi `mimar-gorev-ornek.md` olarak kaydet. `K5.md`'ye: ilk satır `# Görev: ` ile mi başlıyor; `## Dokunulacak yerler` satırları ters tırnaklı mı, ilk özellikte tek satır `*` mı; `## Yeni bağımlılık` "Yok" mu; token ve süre.
- [ ] **Step 4:** Geçici bir Flutter projesinde bir testi `skip: true` ile kapat, `flutter test` çalıştır. `K5.md`'ye çıkış kodunu ve çıktının son satırını aynen yaz (beklenen: çıkış 0 ve `+N ~1: All tests passed!` benzeri, `~` sayısı kapatılan test). Görev 6 bu satırı ayrıştırır; biçim farklıysa gördüğünü yaz.
- [ ] **Step 5:** Biçim tutmayan her nokta için raporun "Mimara sorular" bölümüne örnek satırla yaz; rol dosyalarını değiştirme. Commit `docs(bridge): k5 spike findings`, rapor, push. Step 2 ya da 3'te biçim tutmadıysa Görev 2-4 ile devam et, **Görev 5'e mimarın yanıtı gelmeden başlama.**

### Task 2: Şema v4 ve alan modeli

**Files:**
- Create: `Domain/Feature.cs`, `Domain/Slug.cs`, `Domain/RunUsage.cs`, `Domain/QualityVerdict.cs`
- Modify: `Domain/Job.cs`, `Domain/JobTransitions.cs`, `Application/IJobStore.cs`, `Infrastructure/SqliteJobStore.cs`, `Infrastructure/Migrations.cs`, `Infrastructure/Schema.sql`
- Test: `tests/.../Domain/FeatureTests.cs`, `Domain/SlugTests.cs`, `Domain/JobTransitionsTests.cs`, `Infrastructure/MigrationTests.cs`, `Infrastructure/SqliteJobStoreTests.cs`, `Fixtures/bridge-v3.db` + `bridge-v3-data.sql` (K4 şemasıyla: 1'i `review`/`waitingGate` olan 2 proje, işleri ve olaylarıyla)

**Interfaces (Produces):**

```csharp
public enum JobStatus { Queued, Running, WaitingGate, Approved, Rejected, Revised, Failed, Cancelled, Done }
public enum Stage { Research, Scope, Plan, Spec, Develop, Verify, Review, Merge }
public enum JobReason { Initial, VerifyFix, ReviewFix, UserFix, Revise }

public sealed record RunUsage(string? Model, long InputTokens, long OutputTokens, long CacheReadTokens,
    long CacheWriteTokens, decimal CostUsd, long DurationMs, int Turns);
public sealed record QualityVerdict(bool Passed, IReadOnlyList<string> Issues, bool Fixable);

// Job'a eklenenler (hepsi isteğe bağlı, sonda):
int? FeatureSeq = null, JobReason Reason = JobReason.Initial, string? Note = null, string? Branch = null,
string? Model = null /* yalnız varsayılandan sapınca */, RunUsage? Usage = null, QualityVerdict? Quality = null

public enum FeatureKind { Feature, Fix, Request }
public enum FeatureState { Pending, Active, Merged, Dropped }
public sealed record Feature(string ProjectId, int Seq, FeatureKind Kind, string Title, string Summary,
    int? RefSeq, DateTimeOffset CreatedAt, DateTimeOffset? DroppedAt);

public static class Features
{
    // Dropped: DroppedAt dolu. Merged: FeatureSeq == Seq olan Merge+Done iş var. Active: FeatureSeq == Seq olan iş var. Yoksa Pending.
    public static FeatureState StateOf(Feature f, IReadOnlyList<Job> jobs);
    // İlk Pending madde: önce Fix'ler (Seq artan), sonra diğerleri (Seq artan).
    public static Feature? NextPending(IReadOnlyList<Feature> features, IReadOnlyList<Job> jobs);
    public static string Folder(Feature f);   // "cikti/ozellikler/03-not-silme"
}
// Küçük harf; ç→c ğ→g ı→i İ→i ö→o ş→s ü→u; harf ve rakam dışındaki her dizi tek '-'; baştaki ve sondaki '-' atılır; en çok 30 karakter; boşsa "is".
public static class Slug { public static string Of(string title); }

// IJobStore: CreateNextAsync(Guid after, Stage stage, string input, ct) yerine
public sealed record NextJob(Stage Stage, string Input, int? FeatureSeq = null, JobReason Reason = JobReason.Initial,
    string? Note = null, string? Branch = null, string? Model = null);
Task<Job?> CreateNextAsync(Guid after, NextJob next, CancellationToken ct);
// JobPatch'e eklenenler: RunUsage? Usage = null, QualityVerdict? Quality = null
Task<IReadOnlyList<Feature>> ListFeaturesAsync(string projectId, CancellationToken ct);   // Seq artan, çıkarılanlar dahil
// Projenin bütün maddelerini siler ve verilenleri Seq 1..n, Kind Feature olarak yazar. FeatureSeq'li işi olan projede InvalidOperationException.
Task ReplaceRoadmapAsync(string projectId, IReadOnlyList<(string Title, string Summary)> items, CancellationToken ct);
Task<Feature> AddFeatureAsync(string projectId, FeatureKind kind, string title, string summary, int? refSeq, CancellationToken ct); // Seq = en büyük + 1
// Yalnız işi olmayan ve çıkarılmamış maddeyi çıkarır (denetim ve yazma tek ifadede); aksi hâlde false.
Task<bool> DropFeatureAsync(string projectId, int seq, CancellationToken ct);
```

Şema v4 (tek transaction, `jobs` yeniden kurulur): `stage` CHECK'ine `plan`, `spec`; `status` CHECK'ine `revised`; yeni sütunlar `feature_seq INTEGER`, `reason TEXT NOT NULL DEFAULT 'initial'` (CHECK beş değer), `note TEXT`, `branch TEXT`, `model TEXT`, `usage TEXT` (JSON), `quality TEXT` (JSON). Mevcut `develop` işlerinde `branch = 'ozellik/' || substr(id, 1, 8)` doldurulur. Yeni tablo `features (project_id REFERENCES projects, seq INTEGER, kind CHECK ('feature','fix','request'), title, summary, ref_seq INTEGER, created_at INTEGER, dropped_at INTEGER, PRIMARY KEY (project_id, seq))`. `JobTransitions`: `WaitingGate → Revised` eklenir (81 çiftten 9'u izinli). `ProjectPhases.Of(Job)`: `Revised` → `Working` (imzası Görev 5'te değişir).

- [ ] **Step 1: Başarısız testler.** `Slug.Of`: "Not silme" → `not-silme`; "İlk Ekran: Şık!" → `ilk-ekran-sik`; 60 karakterlik ad → 30 karakter, sonu `-` değil; "!!!" → `is`. `Features`: dört durumun her biri; `NextPending` sırası (Seq 2 Feature bekliyor, Seq 5 Fix bekliyor → 5); çıkarılan ve birleşen atlanır. `JobTransitions` 81 çift. Geçiş: `bridge-v3.db` → `user_version == 4`; işler ve olaylar aynen; eski `develop` işinin `Branch`'i `ozellik/<ilk 8 hane>`; `reason == initial`; `stage = 'plan'`, `status = 'revised'` yazılabilir; `features` boş; `events` tetikleyicileri duruyor; ikinci açılış hiçbir şey değiştirmez. Depo: `CreateNextAsync` yeni alanları yazar ve okur; `Usage` ve `Quality` JSON gidiş-dönüş (Türkçe karakterli `Issues`); `ReplaceRoadmapAsync` iki kez → yalnız ikinci liste; FeatureSeq'li iş varken → istisna, liste değişmez; `AddFeatureAsync` Seq sıradaki; `DropFeatureAsync` bekleyende true, işi olanda false, ikinci kez false.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. `CreateNextAsync`'in mevcut çağıranları `new NextJob(stage, input)` ile derlenir; davranış bu görevde değişmez.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): schema v4 with roadmap, revise status and job metadata`, rapor, push.

### Task 3: Rol başına model ve kullanım ölçümü

**Files:**
- Create: `Application/ModelPolicy.cs`
- Modify: `Application/IAgentRunner.cs`, `Infrastructure/ClaudeCliRunner.cs`, `Application/StreamJsonParser.cs`, `Application/BridgeOptions.cs`, `Application/JobWorker.cs`, `Program.cs`
- Test: `tests/.../Application/ModelPolicyTests.cs`, `Infrastructure/ClaudeCliRunnerTests.cs`, `Application/StreamJsonParserTests.cs`, `Application/BridgeOptionsTests.cs`, `Application/JobWorkerTests.cs`

**Interfaces (Produces):**

```csharp
// AgentRunSpec'e sonda: string? Model = null   → doluysa BuildArguments "--model", <değer> ekler
// ParsedLine'a sonda:   RunUsage? Usage = null → yalnız `result` satırında dolu
// BridgeOptions:
public Dictionary<string, string> Models { get; set; }   // varsayılan: arastirmaci=sonnet, sef=sonnet, mimar=opus, gelistirici=sonnet, inceleyici=opus
public string EscalationModel { get; set; } = "opus";
public sealed class ModelPolicy(BridgeOptions options)
{
    public string? For(string agent);   // sözlükte yoksa null (bayrak yazılmaz)
}
```

`RunUsage` sonuç satırından: `usage.input_tokens`, `usage.output_tokens`, `usage.cache_read_input_tokens`, `usage.cache_creation_input_tokens`, `total_cost_usd`, `duration_ms`, `num_turns`; `Model` = `modelUsage` içinde `costUSD` değeri en büyük anahtar. Eksik alan 0, `modelUsage` yoksa `Model` null; hiçbir girdi istisna fırlatmaz. `Validate`: her model değeri `^[A-Za-z0-9.\-\[\]]{1,60}$` kalıbına uymalı, değilse "Bridge__Models__<ajan> geçersiz." İşçi koşuya `job.Model ?? ModelPolicy.For(profile.Agent)` verir ve sonuç satırı geldiyse `Usage`'ı işe yazar (başarılı, hatalı ve iptal edilen koşuda da).

- [ ] **Step 1: Başarısız testler.** `BuildArguments`: `Model` null → `--model` yok; `"sonnet"` → `--model sonnet` yalıtım bayraklarından sonra. Ayrıştırıcı: `basit.jsonl` sonuç satırı → `InputTokens 2`, `OutputTokens 410`, `CacheReadTokens 17425`, `CacheWriteTokens 20627`, `CostUsd 0.176709`, `DurationMs 5036`, `Turns 1`, `Model "claude-opus-5-5"`; `usage` alanı olmayan sonuç satırı → sıfırlar, istisna yok. `ModelPolicy`: beş varsayılan; `Bridge__Models__gelistirici=haiku` → `haiku`; `kopru` → null. `Validate`: `"sonnet; rm"` → hata. İşçi: araştırma koşusuna giden `Model == "sonnet"`; `job.Model = "opus"` olan geliştirme işinde `"opus"`; biten işte `Usage` dolu; hata bildiren koşuda da dolu.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): per-role model and run usage`, rapor, push.

### Task 4: Belge ayrıştırıcıları, kalite eşiği, tur sınırı, kararlar günlüğü (hepsi saf)

**Files:**
- Create: `Domain/Docs/Markdown.cs`, `Domain/Docs/PlanDocument.cs`, `Domain/Docs/ReviewDocument.cs`, `Domain/Docs/Pubspec.cs`, `Domain/QualityGate.cs`, `Domain/FixBudget.cs`, `Domain/DecisionLog.cs`
- Test: `tests/.../Domain/Docs/*Tests.cs`, `Domain/QualityGateTests.cs`, `Domain/FixBudgetTests.cs`, `Domain/DecisionLogTests.cs`, `Fixtures/plan-ornek.md`, `Fixtures/gorev-ornek.md`, `Fixtures/inceleme-ornek.md` (rol dosyalarındaki iskeletlere göre elle yazılır)

**Interfaces (Produces):**

```csharp
public static class Markdown
{
    // `## <heading>` altındaki dolu satırlar; aynı ya da üst düzeyli sonraki başlıkta biter. Başlık eşleşmesi büyük-küçük harf ve
    // Türkçe I/İ/ı duyarsız, sondaki ':' yok sayılır. Çitli kod bloğundaki '#' başlık sayılmaz. Bulunamazsa boş liste.
    public static IReadOnlyList<string> Section(string text, string heading);
    public static IReadOnlyList<string> Backticked(IReadOnlyList<string> lines);   // her satırdaki ilk `…` içeriği, kırpılmış; olmayan satır atlanır
}
public sealed record PlanDocument(string Architecture, string Roadmap, IReadOnlyList<(string Title, string Summary)> Items);
public static class PlanDocuments
{
    public const int MaxItems = 12;
    // Metin tam `# Yol haritası` satırından bölünür. Maddeler `## Özellikler` altındaki `^\s*\d+[.)]\s+(.+?):\s+(.+)$` satırlarıdır
    // (ad en çok 60 karaktere kırpılır). Başarısızsa Error dolu: "Mimar çıktısında `# Yol haritası` başlığı yok." /
    // "Yol haritasında özellik bulunamadı." / "Yol haritasında en çok 12 özellik olabilir."
    public static (PlanDocument? Document, string? Error) Parse(string text);
}
public static class ReviewDocuments
{
    public static bool? Mergeable(string review);      // "Hüküm: birleştirilebilir" → true; "Hüküm: düzeltme gerekli" → false; yoksa null
    public static int BlockingFindings(string review); // `## Bulgular` altında `- [kritik]` ya da `- [önemli]` ile başlayan satırlar (harf duyarsız, I/İ/ı dahil)
}
public static class Pubspec
{
    // Üst düzey `dependencies:` ve `dev_dependencies:` altındaki tam iki boşluk girintili anahtarlar. Yorum ve boş satır atlanır.
    public static IReadOnlySet<string> Packages(string yaml);
}

public sealed record QualityInput(bool VerifyRan, string Review, string Task, string Architecture,
    IReadOnlyList<string> ChangedFiles, string? Pubspec);
public static class QualityGate { public static QualityVerdict Evaluate(QualityInput input); }

public enum ReviewOutcome { AutoMerge, Fix, Gate }
public static class FixBudget
{
    public const int MaxReviewFixRounds = 2;
    // İşin (aynı FeatureSeq) işleri, yeni → eski. Pencere: Reason'ı Initial ya da UserFix olan son Develop işinden bugüne.
    public static int FailedReviews(IReadOnlyList<Job> featureJobs);   // penceredeki Review işleri: Status Done ve Quality.Passed == false
    public static ReviewOutcome Decide(QualityVerdict verdict, int failedReviewsBefore);
    public static bool Escalate(int failedReviewsBefore);              // failedReviewsBefore >= 1
    public static bool CanVerifyFix(IReadOnlyList<Job> featureJobs);   // işin son Develop işinin Reason'ı VerifyFix değilse true
}
public static class DecisionLog { public static string Render(IReadOnlyList<Job> oldestFirst, IReadOnlyList<Feature> features); }
```

`QualityGate` nedenleri (bu sırayla, tam metin; `Fixable` = "düzeltme gerekli" hükmü ya da 3-5'ten en az biri var):

| # | Koşul | Metin |
|---|---|---|
| 1 | `VerifyRan` false | `Doğrulama koşulmadı.` |
| 2 | `Mergeable == false` / `null` | `İnceleyicinin hükmü: düzeltme gerekli.` / `İnceleyicinin hükmü okunamadı.` |
| 3 | `BlockingFindings > 0` | `Kritik ya da önemli bulgu var: <n>.` |
| 4 | Alan dışı dosya | `Görev tanımı dışında değişen dosya: <ilk 3, virgülle>` + 3'ten çoksa ` (+<k> dosya)` |
| 5 | Onaysız paket | `Onaylı olmayan paket: <adlar, virgülle>.` |
| 6 | Görev tanımında bildirilmiş yeni paket | `Yeni paket İlyas'ın onayını bekliyor: <adlar>.` |

Dosya alanı: izinliler = görev tanımının `## Dokunulacak yerler` bölümündeki ters tırnaklı değerler (`*` → her yer; `/` ile biten → önek; diğeri → tam yol) + `pubspec.lock`. Bölüm boşsa her dosya alan dışıdır. Yollar `/` ile, harf duyarlı karşılaştırılır. Paketler: `Pubspec.Packages(pubspec)` eksi {`flutter`, `flutter_test`, `flutter_localizations`, `flutter_lints`} eksi mimarinin `## Bağımlılıklar` ters tırnaklıları = fazlalar; fazlalardan görev tanımının `## Yeni bağımlılık` ters tırnaklılarında olanlar neden 6, kalanı neden 5. `Pubspec` null ise paket denetimi atlanır.

`FixBudget.Decide`: `Passed` → `AutoMerge`; `Fixable && failedReviewsBefore < MaxReviewFixRounds` → `Fix`; aksi hâlde `Gate`.

`DecisionLog.Render` çıktısı: `# Kararlar`; `## İlyas'ın notları` altında `DecisionNote`'u dolu her iş için `- <yyyy-MM-dd> · <kapı adı> · <onay|düzelt|ret>: <not>`; `## İstekler` altında `Kind`'ı `Fix` ya da `Request` olan her madde için `- <no> (<düzeltme|istek>): <özet>`; `## Mimarın kararları` altında sonucu olan her `Plan`/`Spec` işinin `## Kararlar` bölümü (`Yok` satırı atlanır), başında `### Kuruluş` ya da `### Görev <no>: <ad>`. Boş bölümde tek satır `Yok`.

- [ ] **Step 1: Başarısız testler.** `PlanDocuments.Parse`: `Fixtures/plan-ornek.md` (rol dosyasındaki iskelete göre elle yazılmış, 4 madde) → hata yok, 4 madde, ilk ad ve cümle doğru; Görev 1'in `mimar-plan-ornek.md` örneği biçime uyduysa aynı testten o da geçer; `1) Ad: cümle` kabul; ad içinde `:` olan satırda ad ilk `:`'e kadar; üç hata metni; 13 madde → hata. `Markdown.Section`: `##Öneri`, `## Öneri:`, `## ÖNERİ` eşleşir; alt başlık bölümün içinde; kod bloğundaki `## X` bölümü bitirmez. `ReviewDocuments`: iki hüküm, hüküm yok → null; `- [KRİTİK]`, `- [Önemli]`, `- [küçük]` karışık → 2; "Bulgu yok" → 0. `Pubspec.Packages`: gerçek bir `flutter create` `pubspec.yaml`'ı → `flutter`, `cupertino_icons`, `flutter_test`, `flutter_lints`; iç içe `sdk: flutter` satırı paket sayılmaz. `QualityGate`: temiz girdi → `Passed`; altı nedenin her biri tek başına (tam metinle, `Fixable` değeriyle); `Dokunulacak yerler` `*` → alan nedeni yok; `lib/a/` izinliyken `lib/ab.dart` alan dışı; 5 alan dışı dosya → `(+2 dosya)`; yalnız neden 6 → `Fixable == false`. `FixBudget`: 0, 1, 2 başarısız incelemede `Decide` → `Fix`, `Fix`, `Gate`; `Escalate` → false, true; `UserFix` işinden sonra sayaç 0; `Failed` durumundaki inceleme sayılmaz; `CanVerifyFix`: son geliştirme `Initial` → true, `VerifyFix` → false, `retry` ile açılmış ikinci `VerifyFix` → false. `DecisionLog`: üç bölüm, tarih biçimi, not içindeki satır sonu tek satıra iner.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. `Domain/` saf kalır.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): document parsers, quality gate and fix budget`, rapor, push.

### Task 5: Kuruluş aşaması, görev tanımı, "düzelt" kararı

**Files:**
- Move (içerik değişmez): `bridge/sonraki/roles/*.md` → `bridge/roles/`, `bridge/sonraki/templates/proje/AGENTS.md` → `bridge/templates/proje/AGENTS.md`; `bridge/sonraki/` silinir
- Create: `Application/PromptBuilder.cs`
- Modify: `Domain/Pipeline.cs`, `Domain/StageProfile.cs`, `Domain/Project.cs`, `Application/PipelineService.cs`, `Application/JobWorker.cs`, `Application/BridgeOptions.cs` (`RoleFiles` += `mimar-plan.md`, `mimar-gorev.md`), `Api/JobEndpoints.cs`, `Api/Contracts.cs`
- Test: `tests/.../Domain/PipelineTests.cs`, `Domain/ProjectPhasesTests.cs`, `Domain/StageProfilesTests.cs`, `Application/PromptBuilderTests.cs`, `Application/PipelineServiceTests.cs`, `Application/JobWorkerTests.cs`, `Api/JobEndpointsTests.cs`, `Api/ProjectEndpointsTests.cs`, `Support/FakeAgentRunner.cs`

**Interfaces:**
- Consumes: Görev 2 (`NextJob`, `Features`, depo), Görev 3 (`ModelPolicy`), Görev 4 (`PlanDocuments`, `FixBudget`, `DecisionLog`).
- Produces:

```csharp
public sealed record NextStep(Stage Stage, int? FeatureSeq, JobReason Reason, string? Note, bool Escalate);
public static class Pipeline
{
    // jobs: projenin işleri, yeni → eski. Sıradaki adım; yoksa null.
    public static NextStep? Next(IReadOnlyList<Job> jobs, IReadOnlyList<Feature> features);
}
public static class ProjectPhases
{
    // Pipeline.Next bir adım veriyorsa Working; vermiyorsa son işe göre K4'teki tablo (Revised da Working).
    public static ProjectPhase Of(IReadOnlyList<Job> jobs, IReadOnlyList<Feature> features);
}
// RefFeature: madde bir düzeltmeyse düzelttiği madde. LastReviewPath: son birleşen işin inceleme.md yolu.
// QualityIssues: maddenin son inceleme işinin Quality.Issues'u. HasEarlierReview: maddede daha önce bitmiş inceleme var mı.
public sealed record PromptContext(Project Project, Job Job, Feature? Feature, Feature? RefFeature, string? LastReviewPath,
    IReadOnlyList<string> QualityIssues, bool HasEarlierReview);
public static class PromptBuilder { public static string Build(PromptContext context); }
// DecisionRequest'e sonda: string? Action = null   ("approve" | "revise" | "reject")
```

`Pipeline.Next` (son iş `L`; `F` = `L.FeatureSeq`'in maddesi; eski proje kuralı Global Constraints'te):

| `L.Stage` | `L.Status` | Sıradaki |
|---|---|---|
| `Research` | `Done` | `Scope` |
| `Scope` | `Approved` | `Plan` |
| `Scope` / `Plan` | `Revised` | aynı aşama, `Reason = Revise`, `Note = L.DecisionNote` |
| `Plan` | `Approved` | `Spec`, `FeatureSeq = NextPending` (yoksa null) |
| `Spec` | `Done` | `Develop`, aynı madde |
| `Develop` | `Done` | `Verify` |
| `Verify` | `Done` | `Review` |
| `Verify` | `Failed` | `L.Quality?.Fixable == true` (kırmızı doğrulama; Görev 6 yazar) ve `FixBudget.CanVerifyFix` ise `Develop`, `Reason = VerifyFix`; değilse null (köprü yeniden başladı, iptal, git hatası, eski iş) |
| `Review` | `Done` | `L.Quality` yoksa null; `Passed` ise `Merge`; değilse `Develop`, `Reason = ReviewFix`, `Escalate = FixBudget.Escalate(FailedReviews - 1)` (`L` de sayıldığı için eksi bir) |
| `Review` | `Approved` | `Merge` |
| `Review` | `Revised` | `Develop`, `Reason = UserFix`, `Note = L.DecisionNote` |
| `Merge` | `Done` | `Spec`, `FeatureSeq = NextPending` (yoksa null) |
| diğer her şey | | null |

`PipelineService.AdvanceAsync` adımı `NextJob`'a çevirir: `Branch` = `Develop`+`Initial` için `ozellik/<no iki hane>-<yeni işin ilk 8 hanesi>`, diğer `develop`/`verify`/`review`/`merge` işleri için maddenin (madde yoksa projenin) son `Develop` işinin dalı; `Model` = `Escalate` ise `EscalationModel`, değilse null; `Input` = proje fikri.

`PromptBuilder` (stdin metni; `{…}` yer tutucu, `tür` = `özellik` / `düzeltme` / `istek`):

| İş | Metin |
|---|---|
| `research`; `scope` ilk; `featureSeq`'siz eski işler | `{fikir}` + boş satır + mevcut `StageDirective` |
| `scope`, `Revise` | üstteki + boş satır + `İlyas kapsam için düzeltme istedi: {not}` |
| `plan` ilk | `{fikir}` + boş satır + `Kuruluş: mimariyi ve yol haritasını yaz.` |
| `plan`, `Revise` | üstteki + boş satır + `İlyas plan için düzeltme istedi: {not}` |
| `spec` | `Sıradaki iş {no} ({tür}): {ad}. Özet: {özet}` / `İşin klasörü: {klasör}` / `Son inceleme: {yol ya da "yok"}`; düzeltmede ek satır `Düzeltilen iş: {refNo} ({refAd}), klasörü: {refKlasör}` |
| `develop`, `Initial` | `İş {no}: {ad}` / `Görev tanımı: {klasör}/gorev.md` / `Koşu türü: ilk yazım` |
| `develop`, `VerifyFix` | ilk iki satır + `Koşu türü: doğrulama düzeltmesi` / `Rapor: {klasör}/dogrulama.md` |
| `develop`, `ReviewFix` | ilk iki satır + `Koşu türü: inceleme düzeltmesi` / `Rapor: {klasör}/inceleme.md` / `Köprünün denetiminde kalanlar:` + her neden için `- {neden}` (`QualityIssues`) |
| `develop`, `UserFix` | ilk iki satır + `Koşu türü: İlyas'ın düzeltme notu` / `Not: {not}` / `Önceki inceleme: {klasör}/inceleme.md` |
| `review` | `İş {no}: {ad}` / `Görev tanımı: {klasör}/gorev.md` / `Beyan: {klasör}/gelistirme.md` / `Fark: {klasör}/degisiklik.patch`; `HasEarlierReview` ise ek satır `Bu bir düzeltme turu. Önceki rapor: {klasör}/inceleme.md` |

İşçi, bu görevde yalnız `plan` ve `spec` (ikisi de `main` dalında, temiz ağaçta):
- `plan` başarılı: `PlanDocuments.Parse`; hata varsa iş o metinle `failed`. Yoksa `cikti/mimari.md`, `cikti/yol-haritasi.md` ve `cikti/kararlar.md` (`DecisionLog.Render`; o an biten işin sonucu da girdiye katılır) yazılır, `ReplaceRoadmapAsync`, commit `docs: plan`, `WaitingGate` (`plan`).
- `spec` başarılı: sonuç `# Görev` ile başlamıyorsa `failed` ("Görev tanımı beklenen biçimde değil."). Yoksa `{klasör}/gorev.md` ve `cikti/kararlar.md` yazılır, commit `docs: gorev {no iki hane}`, `Done`, zincir ilerler.
- Karar: `action` varsa o geçerli, yoksa `approve` bool'u (eski istemci). `revise`: not boşsa `400 "Düzeltme notu boş olamaz."`; iş `WaitingGate → Revised`, olay `kullanici`/`status` `Düzeltme istendi: {not}`; ardından `AdvanceAsync`. Bilinmeyen `action` → `400 "Karar geçersiz."`.

- [ ] **Step 1:** Makinede çalışan köprü sürecini durdur (eski kod yeni rol dosyalarıyla koşmasın; Görev 8'de yeni kodla başlar) ve bunu raporun "İlyas'tan beklenen" bölümüne yaz. `git mv` ile dört dosyayı taşı, `bridge/sonraki/` klasörünü sil, `FakeAgentRunner.Roles`'a iki mimar dosyasını ekle. Üç komut yeşil (eski zincir testleri hâlâ geçer; rol içeriğine bakan test varsa yeni metne güncellenir).
- [ ] **Step 2: Başarısız testler.** `Pipeline`: yukarıdaki tablonun her satırı ve 8 aşama × 9 durumdan kalan her çift için null; `Plan`+`Approved` yol haritası boşken null; `Verify`+`Failed` `Quality`'siz (yeniden başlama) → null; eski iş (`featureSeq`'siz): `Develop`+`Done` → `Verify`, `Verify`+`Failed` → null, `Review`+`Approved` → `Merge`, `Merge`+`Done` → null. `StageProfiles`: Global Constraints tablosundaki `plan` ve `spec` satırları. `ProjectPhases`: `Verify`+`Failed` düzeltme hakkı varken `Working`, yokken `Failed`; `Merge`+`Done` bekleyen madde varken `Working`, yokken `Merged`; `Revised` → `Working`. `PromptBuilder`: tablodaki her satır tam metinle. İşçi (sahte koşucu): kapsam onayı → `plan` işi `mimar` ajanıyla, `Read,Glob,Grep`, model `opus`; `Fixtures/plan-ornek.md` (Görev 4) → iki belge ve `kararlar.md` commit'li, `features` 4 satır, kapı `plan`; `# Yol haritası` olmayan çıktı → `failed`, `features` boş, `retry` yeni `plan` işi; plan onayı → `spec` işi `FeatureSeq == 1`, `01-<slug>/gorev.md` commit'li, ardından `develop` işi oluşur (koşması Görev 6). API: `action: "revise"` notsuz → 400; notlu → iş `revised`, akışta `Düzeltme istendi:`, aynı aşamada `Reason == revise` ve `Note` dolu yeni iş, istemde not var; ikinci `revise` → 409; `{"approve": true}` (eski gövde) hâlâ çalışır; eşzamanlı karar + `AdvanceAsync` → tek iş.
- [ ] **Step 3:** Kırmızı.
- [ ] **Step 4:** Yaz. `ProjectPhases.Of(Job)` çağıranları yeni imzaya geçer (aktif proje sayımı dahil).
- [ ] **Step 5:** Yeşil.
- [ ] **Step 6:** Commit `feat(bridge): plan and spec stages, revise decision`, rapor, push.

### Task 6: Özellik döngüsü, düzeltme turları, kendiliğinden birleştirme

**Ek (mimar, 26 Kasım 01:20): Görev 4 raporundaki soruların yanıtları. Bu görevin ilk adımı olarak, kendi kırmızı-yeşil turuyla uygulanır.**

1. **Onaylı paket tanımı genişler.** `QualityInput`'a sona `string? BasePubspec = null` eklenir (işin dalının ayrıldığı `main` commit'indeki `pubspec.yaml`; dosya yoksa null). Fazlalar = `Pubspec.Packages(pubspec)` eksi istisnalar eksi mimarinin `## Bağımlılıklar` listesi eksi `Pubspec.Packages(BasePubspec)`. Neden: `main`'e giren her paket ya eşiği geçerek ya da İlyas'ın birleştirme kararıyla girdi; sonraki işte yeniden sorulmaz ve geliştirici onaylı paketi kaldırmaya itilmez. İşçi `BasePubspec`'i gerçek değerle doldurur. Testler: `BasePubspec`'te olan paket neden 5 ve 6 üretmez; `BasePubspec` null iken bugünkü davranış aynen; ilk işte (`main`'de `pubspec.yaml` yok) bugünkü davranış aynen.
2. **`cupertino_icons` istisna listesine girer** (`flutter create` her projeye ekliyor). İstisnalar: `flutter`, `flutter_test`, `flutter_localizations`, `flutter_lints`, `cupertino_icons`. Test: yalnız `cupertino_icons` fazlası olan girdi geçer.
3. **`pubspec.lock` her zaman izinlidir**, `## Dokunulacak yerler` boşken de; "bölüm boşsa her dosya alan dışıdır" cümlesi `pubspec.lock` dışındaki dosyalar içindir. Bugünkü kod doğru; değişiklik yok.
4. **`DecisionLog` tarihi yerel saatle yazılır:** tarih, `UpdatedAt` köprünün çalıştığı makinenin yerel saatine çevrildikten sonra alınır (UTC kayıtta 21:00'den sonraki karar önceki güne düşmesin). Saat dilimi parametre olarak verilir; domain saati kendisi okumaz. Test: `2026-11-26T22:30:00Z` kaydı +03:00 ile 27 Kasım gününe yazılır (biçim bugünkü gibi).

Ertelenen diğer bulgular (kalın yazılmış `**Hüküm:**`, boşluksuz başlık, iki boşluk girinti) olduğu gibi kalır; hepsi güvenli yöne düşüyor.

**Files:**
- Modify: `Application/JobWorker.cs`, `Application/Verifier.cs`, `Application/IGitClient.cs`, `Infrastructure/GitCliClient.cs`, `Api/JobEndpoints.cs` (`retry`)
- Test: `tests/.../Application/JobWorkerTests.cs`, `Application/VerifierTests.cs`, `Infrastructure/GitCliClientTests.cs`, `Api/ProjectEndpointsTests.cs`, `Support/FakeGitClient.cs`

**Interfaces (Produces):**

```csharp
// IGitClient:
Task<string> DiffAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct);       // `-- . ":(exclude)<yol>"`
Task<IReadOnlyList<string>> ChangedFilesAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct); // --name-only
Task CleanIgnoredAsync(string dir, CancellationToken ct);   // git clean -fdX
// VerifyReport'a: int SkippedTests. Verifier.RunAsync'e: Func<VerifyStep, Task>? onStep (her adım bitince çağrılır).
```

İşçi akışı (maddesi olan işler; her işin dalı `job.Branch`):

| Aşama | Koşudan önce | Başarılıysa |
|---|---|---|
| `develop`, `Initial` | `CleanIgnoredAsync`, sonra `main`'den `job.Branch` açılır | commit `feat: {ad}` (değişiklik yoksa `failed`, `NoChanges`); `gelistirme.md` ve `DiffAsync(main, dal, "cikti")` → `degisiklik.patch` klasöre, commit `docs: degisiklik`; `Done` |
| `develop`, düzeltme | `job.Branch`'e geçilir (yeni dal açılmaz) | aynı, commit `fix: {ad}` |
| `verify` | `job.Branch` | adım olayları `onStep` ile bittikçe yayınlanır; rapor `{klasör}/dogrulama.md`. `flutter test` çıkış 0 ama `SkippedTests > 0` ise adım başarısız sayılır ve hata `Doğrulama başarısız: kapatılmış test var (<n>)`. Kırmızıda iş `failed` olur, `Quality = (Passed: false, Issues: [hatanın ilk satırı], Fixable: true)` yazılır **ve zincir ilerletilir** (`Pipeline` düzeltme işini açar ya da açmaz) |
| `review` | `job.Branch` | `ReviewDocuments.Mergeable` null ise iş `failed` ("İnceleme beklenen biçimde değil: hüküm satırı yok."). Yoksa `inceleme.md` klasöre, commit `docs: inceleme`; `QualityGate.Evaluate` (girdi: maddenin son `verify` işinin sonucu `Verifier.NotDefinedMessage` içermiyorsa `VerifyRan`; `gorev.md`; `cikti/mimari.md`; `ChangedFilesAsync(main, dal, "cikti")`; daldaki `pubspec.yaml`); `FixBudget.Decide(verdict, FailedReviews)` (o an koşan inceleme henüz sayılmaz) → `Gate` ise `WaitingGate` (`birlestirme`), değilse `Done`; ikisinde de `Quality` işe yazılır |
| `merge` | `main` | `MergeNoFfAsync(job.Branch, "merge: {ad}")`; olay `{ad} ana dala birleştirildi.`; `Done`, zincir ilerler |

`SkippedTests`: `flutter test` çıktısının son dolu satırındaki `~<n>` (Görev 1 Step 4'te görülen biçim; farklıysa o biçim). `retry`: yeni iş başarısız işin `FeatureSeq`, `Reason`, `Note`, `Model` alanlarını taşır; `Develop`+`Initial` için yeni dal adı, diğerlerinde aynı `Branch`. Yarıda kalan düzeltme koşusu K4'teki gibi dalda `wip` commit'iyle saklanır.

- [ ] **Step 1: Başarısız testler.** Git (gerçek): dalda `cikti/x.md` ve `lib/a.dart` commit'li → `DiffAsync(…, "cikti")` yalnız `lib/a.dart`'ı içerir, `ChangedFilesAsync` `["lib/a.dart"]`; ikinci commit'ten sonra fark önceki `degisiklik.patch`'i içermez; `CleanIgnoredAsync` yok sayılan dosyayı siler, izlenmeyen ama yok sayılmayan dosyaya dokunmaz. `Verifier`: `onStep` üç kez, sırayla; son satırı `00:02 +5 ~1: All tests passed!` olan çıktı → `SkippedTests 1`. İşçi (sahte koşucu ve komut koşucu, bir senaryo gerçek git ile): (a) iki maddelik yol haritası temiz geçer → kapı yok, iki `merge` işi, olaylarda iki `… ana dala birleştirildi.`, proje `merged`, `main`'de iki maddenin klasörü; (b) doğrulama bir kez kırmızı → `develop` `verifyFix` işi aynı dalda, istemde `dogrulama.md`, sonra yeşil → devam; iki kez kırmızı → proje `failed`, yeni iş yok; (c) inceleme "düzeltme gerekli" → `reviewFix` (model varsayılan), yine → `reviewFix` (`Model == "opus"`), yine → kapı `birlestirme`, `Quality.Issues` dolu; toplam inceleme 3; (d) kapatılmış test → `verify` `failed`, hata metni tam, ardından `verifyFix` işi; köprü yeniden başlarken yarıda kalan `verify` → `failed`, `Quality` yok, düzeltme işi açılmaz; hüküm satırı olmayan inceleme → `failed`, `retry` yeni inceleme; (e) alan dışı dosya → `Quality.Issues` neden 4'ü içerir, kendiliğinden birleşmez; (f) yalnız bildirilmiş yeni paket → düzeltme turu olmadan doğrudan kapı; (g) birleştirme kapısında `revise` → `userFix` işi, istemde not, sonraki incelemede sayaç sıfırdan; (h) birleştirme kapısında onay → birleşir, sıradaki maddenin `spec` işi açılır; (i) `reviewFix` koşusu çıkış 1 → `failed`, yarım iş dalda, `retry` aynı dalda ve `Reason == reviewFix`, sonraki inceleme ikinci turu sayar; (j) `bridge-v3` verisindeki eski proje: onay → birleşir, `merged`.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. `featureSeq`'siz işlerin K4 yolu korunur.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): feature loop with fix rounds and automatic merge`, rapor, push.

### Task 7: API: yol haritası, istekler, kullanım

**Files:**
- Modify: `Api/Contracts.cs`, `Api/ProjectEndpoints.cs`, `bridge/README.md`
- Test: `tests/.../Api/ProjectEndpointsTests.cs`

| Uç | Sözleşme |
|---|---|
| `GET /api/projects`, `GET /api/projects/{id}` | Özet ve ayrıntıya `roadmap: {"total", "merged", "current": {"seq","title","kind"} \| null}` (çıkarılanlar `total`'a girmez; `current` = `Active` madde). Ayrıntıya `features: [{"seq","kind","title","summary","refSeq","state"}]` (Seq artan) ve `usage: {"total": {…}, "byAgent": {"mimar": {…}, …}}` (`RunUsage` alanlarının toplamı; `model` yok; ajan = işin aşamasının ajanı). Her işe `featureSeq`, `reason`, `note`, `branch`, `model`, `usage`, `quality`. `gate` üç değerden biri: `kapsam`, `plan`, `birlestirme`. K4 alanlarının hepsi aynı adla durur |
| `POST /api/projects/{id}/requests` | `{"text":"…","refSeq":2,"overrideReason":"…"}` → `201` madde. `text` kırpılmış 1-500 karakter (`400 "İstek metni boş olamaz."`, `"İstek metni en çok 500 karakter olabilir."`). `refSeq` varsa birleşmiş bir maddeyi göstermeli (`400 "Düzeltme yalnız birleşmiş bir iş için istenebilir."`), tür `fix`; yoksa `request`. Ad = metnin ilk 40 karakteri (kelime ortasında kesilmez, kesildiyse sonuna `…`), özet = metin. Onaylanmış `plan` işi yoksa `409 "Yol haritası henüz onaylanmadı."`; proje `stopped` ya da arşivliyse `409 "Bu proje durduruldu."`. Proje `merged` ise zincir yeniden başlar (`AdvanceAsync`); o anda aktif proje sınırı doluysa K3'teki `409 activeProjects` yanıtı, `overrideReason` ile aşılır |
| `DELETE /api/projects/{id}/features/{seq}` | bekleyen maddeyi çıkarır → `204`; onaylanmış `plan` işi yoksa `409 "Yol haritası henüz onaylanmadı."`; işi olan ya da birleşmiş → `409 "Başlamış iş yol haritasından çıkarılamaz."`; yok → `404 "Yol haritasında böyle bir iş yok."` |
| `GET /api/projects/{id}/events` | `data`'ya `featureSeq` (yoksa `null`) |

- [ ] **Step 1: Başarısız testler:** tablonun her satırı ve her hata metni; K4 sözleşme testi (yeni köprünün `GET /api/projects` ve `/{id}` yanıtında K4'teki her alan aynı adla ve türle var); `usage.byAgent` iki ajanlı projede doğru toplanır, kullanımı olmayan iş toplamı bozmaz; birleşmiş projeye istek → `spec` işi açılır ve `phase: working`; iki eşzamanlı istek → iki madde, tek `spec` işi; çıkarılan madde `features`'ta `state: dropped`, `roadmap.total`'da yok.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. README: yeni aşamalar ve kapılar, "düzelt", istek ve çıkarma uçları, `Bridge__Models__*` ve `Bridge__EscalationModel`, kendiliğinden birleştirmenin koşulları, v4 geçişi.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): roadmap, requests and usage in the api`, rapor, push.

### Task 8: Gerçek uçtan uca koşu

- [ ] **Step 1:** Köprüyü yeni kodla başlat (veritabanı v4'e geçer; günlükte hata yok; `GET /api/projects` eski projeleri gösterir).
- [ ] **Step 2:** `POST /api/projects`: `id: "harcama-defteri"`, `name: "Harcama Defteri"`, fikir "Harcama defteri: harcama ekle (tutar, kategori, tarih), listele, sil; aylık toplamı göster; veriler cihazda kalsın." Aktif proje sınırı doluysa `overrideReason: "K5 kabul denemesi"`. Proje akışını `curl -N` ile izle.
- [ ] **Step 3:** `kapsam` kapısı: `action: "approve"`, not "K5 kabul denemesi". `plan` kapısı: önce `action: "revise"`, not "Yol haritasını en çok 4 işe indir; ilk iş yalnız iskelet ve boş liste ekranı olsun." Planın yeniden yazıldığını, `features`'ın yenilendiğini ve `cikti/kararlar.md` içinde notun durduğunu gör; sonra `action: "approve"`, not "K5 kabul denemesi".
- [ ] **Step 4:** İlk iş birleşince `POST /api/projects/harcama-defteri/requests`: `{"text":"Ana ekranın başlığı 'Harcamalarım' olsun.","refSeq":1}`. Düzeltmenin sıradaki iş olarak (kalan özelliklerden önce) döngüye girdiğini ve birleştiğini gör.
- [ ] **Step 5:** Döngüyü sonuna kadar izle; karar verme. `birlestirme` kapısı gelirse **onaylama**: `quality.issues`'u rapora yaz, "İlyas'tan beklenen"e ekle ve koşuyu orada bırak. Abonelik sınırı ya da giriş hatası gelirse hata metnini aynen yaz ve dur.
- [ ] **Step 6:** Bittiyse: proje klasöründe `git log --oneline --graph` (her iş için bir birleştirme commit'i), `main`'de `flutter analyze` ve `flutter test` yeşil, `GET /api/projects/harcama-defteri` → `phase: merged`, `roadmap.merged == roadmap.total`.
- [ ] **Step 7:** Rapora yaz: iş başına satır (aşama, madde, neden, `usage.model`, girdi/çıktı/önbellek token, `costUsd`, süre); ajan başına toplam; toplam süre; kaç doğrulama ve inceleme düzeltme turu oldu, hangi nedenlerle; İlyas'a gelen kapı sayısı (beklenen 2: kapsam, plan); mimarın yol haritası ve bir görev tanımı (tam metin); reddedilen araç çağrıları; rol dosyalarında düzeltilmesini önerdiğin yerler (dosyaları değiştirme).
- [ ] **Step 8:** Raporu "bitti — İlyas'ın kabulünü bekliyor" yap, commit `docs(bridge): K5 run`, push.

**Bu görevdeki onaylar yalnız deneme projesi içindir** ve nota "K5 kabul denemesi" yazılır. İlyas'ın gerçek projelerinde karar yalnız İlyas'ındır.
