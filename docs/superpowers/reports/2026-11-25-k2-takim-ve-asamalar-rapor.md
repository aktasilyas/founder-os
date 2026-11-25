# K2 takım ve aşamalar — rapor

Plan: `docs/superpowers/plans/2026-11-25-k2-takim-ve-asamalar.md`

## Durum

**Sürüyor — Görev 1–3 bitti.**

## Kaldığı yer

- Görev 1 (koşu yalıtımı, süreç bağlama, geliştirici izinleri). Commit `9402135` `feat(bridge): isolate runs and bind child processes to the bridge`.
- Görev 2 (aşamalar, proje kaydı ve şema v2). Commit'ler: `d30bcc9` `feat(bridge): stages, projects and schema v2 migration`; `672079b` `test(bridge): add v1 database fixture` (ilk commit'te `bridge/.gitignore`'daki `*.db` kuralı test verisini dışarıda bırakmıştı; `!tests/FounderOs.Bridge.Tests/Fixtures/*.db` istisnası eklendi); rapor `3ff3d0d`.
- Son biten: Görev 3 (git istemcisi ve proje iskeleti). Commit `feat(bridge): git client and project scaffolder` (kod, testler ve bu rapor güncellemesi tek commit'te; hash'i `git log --grep "git client and project scaffolder"` verir).
- Sıradaki: Görev 4 (aşama işçisi ve zincir).
- Yarım kalan: yok.

## Görev 3 sonuçları

- `Application/IGitClient.cs`: `GitException` ve plandaki sekiz yöntemli `IGitClient` (imzalar plandaki gibi).
- `Infrastructure/GitCliClient.cs`: `git`'i `ProcessStartInfo` + `ArgumentList` ile kabuksuz çalıştırır; stdout/stderr UTF-8 (BOM'suz), stdin hemen kapanır. Her çağrıda sabit `-c` ayarları: `core.quotepath=false`, `core.autocrlf=false`, `core.safecrlf=false`, `core.pager=`, `commit.gpgsign=false`, `i18n.commitEncoding=utf-8`, `i18n.logOutputEncoding=utf-8`. Ortam: üst süreçten gelen bütün `GIT_*` değişkenleri çıkarılır (bir hook içinden çağrılsa `GIT_DIR` sızmasın), `GIT_TERMINAL_PROMPT=0`, `GIT_EDITOR=true`, `GIT_SEQUENCE_EDITOR=true`, `GIT_PAGER=`, `GIT_ASKPASS=`, `GCM_INTERACTIVE=never`. Commit ve merge `-m` ile, merge ayrıca `--no-edit`; ikisi de `--no-verify` (proje deposundaki hook'lar çalışmaz). Sıfırdan farklı çıkışta `GitException` (stderr'in ilk 500 karakteri; stderr boşsa komut adı ve çıkış kodu). Klasör yoksa ya da `git` başlatılamazsa da `GitException`. İptalde süreç ağacı öldürülür.
  - `InitAsync`: klasörü açar, `git init -q -b main`.
  - `CommitAllAsync`: `add -A`, ardından `status --porcelain --untracked-files=no` boşsa `false`; değilse `commit -q --no-verify -m`. Boş depoda (henüz commit yok) da çalışır.
  - `CreateBranchAsync`: `switch -q -c <ad> main` (hangi daldan çağrılırsa çağrılsın `main`'den açar). `CheckoutAsync`: `switch -q <ad>`.
  - `DiffAsync`: `diff --no-color --no-ext-diff <base>...<head> --` (üç nokta: dalın ortak atadan beri getirdiği fark).
  - `MergeNoFfAsync`: `merge -q --no-ff --no-edit --no-verify -m <ileti> <dal>`; başarısızsa ve `MERGE_HEAD` varsa `merge --abort` yapılır, sonra hata atılır (çakışmada ağaç temiz, geçerli dalda kalır).
  - `CurrentBranchAsync`: `branch --show-current`. `IsCleanAsync`: `status --porcelain --untracked-files=all` boşsa `true` (yok sayılan dosyalar sayılmaz).
  - Dal/ref adı boşsa ya da `-` ile başlıyorsa `GitException` (seçenek enjeksiyonu: `--orphan`, `--output=x` gibi).
  - **Commit kimliği:** her commit/merge öncesi aynı klasörde `git config --get user.name` ve `user.email` (çıkış kodu 1 hata sayılmaz). İkisi de doluysa makinenin kimliği; biri eksikse `-c user.name=Founder OS -c user.email=kopru@founder-os.local`. Bu makinede `user.name=aktasilyas` tanımlı; proje commit'leri bu kimlikle atılır.
  - Uzak depo eklenmez, `push`/`fetch` yöntemi yok.
- `Application/ProjectScaffolder.cs` (`ProjectScaffolder(BridgeOptions, IGitClient)`): şablonu özyinelemeli kopyalar (`.gitignore` ve `cikti/.gitkeep` dahil). NUL baytı olmayan ve geçerli UTF-8 olan her dosya metin sayılır: `{{PROJE_ADI}}` ve `{{FIKIR}}` tek geçişte (regex) doldurulur — ad ya da fikir içindeki `{{…}}` ikinci kez açılmaz —, satır sonları LF'ye çevrilir, UTF-8 BOM'suz yazılır. Diğer dosyalar bayt bayt kopyalanır. Sonra `InitAsync` + `CommitAllAsync("chore: project skeleton")`.
  - Klasör var ve doluysa `InvalidOperationException("Proje klasörü zaten var.")`, klasöre dokunulmaz. **Var ve boşsa kullanılır.** Yoksa üst klasörleriyle açılır. Klasörü bu çağrı açtıysa ve kurulum (kopya, init, commit) hata verirse klasör silinir; önceden var olan boş klasör silinmez.
- `BridgeOptions.TemplatesDir`: varsayılan `DefaultTemplatesDir()`, `RolesDir` gibi `AppContext.BaseDirectory`'den yukarı doğru `templates/proje/AGENTS.md` taşıyan ilk klasör. `Validate()` artık beş rol dosyasını (`RoleFiles`: `degismez-kurallar.md`, `arastirmaci.md`, `sef.md`, `gelistirici.md`, `inceleyici.md`) tek tek denetler — "Rol dosyası bulunamadı (<klasör>): <eksikler>" — ve şablonu ("Proje şablonu bulunamadı: <klasör>", ölçüt `AGENTS.md`'nin varlığı).
- `Program.cs`: `IGitClient` → `GitCliClient`, `ProjectScaffolder` singleton olarak kaydedildi (Görev 4 kullanacak; henüz kimse çağırmıyor).
- Testler: **283 yeşil** (257 → 283). Yeni: `Infrastructure/GitCliClientTests` (12, gerçek `git`), `Application/ProjectScaffolderTests` (6), `Application/BridgeOptionsTests` (8). Destek: `Support/TempDir` (`%TEMP%\founder-os-bridge-tests\<önek>-<guid>`, silmeden önce salt-okunur öznitelikleri temizler), `Support/GitRaw` (doğrulama için istemciden bağımsız `git`). Test projesi `bridge/templates/proje/**` dosyalarını çıktıya `templates/proje/` olarak bağlar (`.gitignore` ve `cikti/.gitkeep` dahil kopyalandığı doğrulandı); `BridgeFactory` `Bridge:TemplatesDir`'i buraya ayarlar. Kimlik testleri `GitCliClient`'ın ortam sözlüğüyle `GIT_CONFIG_GLOBAL` (boş/kişili geçici dosya) ve `GIT_CONFIG_NOSYSTEM=1` verir; makinenin genel ayarına dokunulmaz.
- Kırmızı aşaması derleme hatasıyla görüldü (`GitCliClient`, `ProjectScaffolder` yok); uygulama sonrası ilk koşuda hepsi yeşil.

## Görev 3 — plandan sapmalar

- **`core.autocrlf=false` her çağrıda:** bu makinede genel `core.autocrlf=true`. Plan bir şey demiyordu. Seçim: depoya dosya diskte nasılsa öyle girer; `IsCleanAsync` ve fark makinenin ayarından bağımsız ve öngörülebilir, "LF will be replaced by CRLF" uyarıları stderr'e düşmez. Bedeli: ajan bir dosyayı CRLF yazarsa depoda CRLF kalır (Flutter araçları LF yazar). Test: `Line_endings_are_stored_as_written_and_tree_stays_clean`.
- **İskelet LF'ye çevrilir:** bu repo `autocrlf=true` ile açıldığı için `bridge/templates/proje/` dosyaları diskte CRLF olabilir; iskelet makineden bağımsız olsun diye metin dosyaları LF yazılır.
- `GitCliClient` kurucusu isteğe bağlı bir ortam sözlüğü alır (yalnız testlerin kimlik senaryosu için; DI'da boş).
- `--no-verify`, `commit.gpgsign=false`, `GIT_*` temizliği, ref adı denetimi ve çakışmada `merge --abort` plan dışı sertleştirmelerdir.
- `Validate()` iletisi "Rol dosyaları bulunamadı: <klasör>" → "Rol dosyası bulunamadı (<klasör>): <eksikler>" oldu (eski iletiye bağlı test yoktu).

Sözleşmesi değişen K1/K2 testleri: yok (yalnız `Support/BridgeFactory` `Bridge:TemplatesDir` ayarı ve test csproj'una şablon bağlantısı eklendi; `JobWorkerTests` seçenekleri varsayılan `TemplatesDir`'i kullanıyor, değişmedi).

## Görev 2 sonuçları

- `Domain`: `Stage` 5 değer (`research`, `scope`, `develop`, `review`, `merge`), `JobStatus.Done`; `Running→Done` eklendi (64 çiftte 8 izinli). `Pipeline.Next`, `Project`, `ProjectPhase`/`ProjectPhases.Of`, `StageProfile`/`StageProfiles.Of` (Global Constraints tablosu hücre hücre). `BridgeEvent.GlobalId` (= `events.rowid`); `AppendEventAsync`, `TryMoveAsync` ve okumalar döndürüyor.
- `IJobStore`: `GetProjectAsync`, `ListProjectsAsync` (yeni → eski), `CreateProjectAsync` (proje + ilk `research` işi + "Sıraya alındı" tek transaction'da; kimlik varsa `null`), `CreateNextAsync` (denetim yazma transaction'ı içinde, `BEGIN IMMEDIATE`; 8 paralel çağrıda tek iş), `ReadProjectEventsAsync`.
- Şema v2 (`Infrastructure/Schema.sql`, boş veritabanı doğrudan v2): `projects(id, name, idea, created_at)`, `jobs.project_id REFERENCES projects(id)`, yeni CHECK'ler. Sürüm `PRAGMA user_version`. `Infrastructure/Migrations.cs`: `user_version = 0` ve `jobs` tablosu varsa v1 sayılır; `foreign_keys` kapalıyken tek transaction'da `projects` açılır (her farklı `project_id` için ad = kimlik, fikir ve zaman = ilk işin), `jobs` yeni tabloya `rowid`'siyle kopyalanır, eskisi silinir, yenisi adlandırılır, indeksler yeniden kurulur; `foreign_key_check` boş değilse geri alınır. v2'de hiçbir şey yazılmaz; daha yeni sürüm (`>2`) `InvalidOperationException` ile reddedilir. `events` ve tetikleyicilerine dokunulmaz.
- **Test verisi `Fixtures/bridge-v1.db`:** `git show 9402135:bridge/src/FounderOs.Bridge/Infrastructure/Schema.sql` (K1 şeması) ve `tests/FounderOs.Bridge.Tests/Fixtures/bridge-v1-data.sql` ile Android SDK'daki `sqlite3` 3.44.4 üzerinden üretildi: `sqlite3 bridge-v1.db ".read v1.sql" ".read bridge-v1-data.sql"`. İçerik: proje `eski-fikir`, iki `research` işi (`approved` notlu, `failed` "Köprü yeniden başladı…"), 8 olay, Türkçe karakterli metinler; WAL kipinde (K1 gibi). `bridge/.gitattributes`'a `binary` satırı eklendi; test çıktısına kopyalanır, testler geçici dosyaya kopyalayıp açar.
- Testler: **257 yeşil** (128 → 257; artışın çoğu teori satırı: `PipelineTests` 40, `ProjectPhasesTests` 40+6, `JobTransitionsTests` 64). Yeni: `PipelineTests`, `ProjectPhasesTests`, `StageProfilesTests`, `MigrationTests` (8), `SqliteJobStoreTests`'e 11 test.
- Kullanıcının gerçek veritabanına (`%LOCALAPPDATA%\FounderOS\bridge.db`, v1) dokunulmadı; köprü bir sonraki açılışta onu v2'ye geçirecek.

## Görev 2 — plandan sapmalar

- `StageProfile` plandaki altı alana ek olarak `AllowedTools` ve `DisallowedTools` taşıyor (sona eklendi; plandaki konum sırası korunuyor). Neden: Görev 1'de bulunan geliştirici izin kuralları (`Bash(flutter *)`, `Bash(dart *)`; ret `Bash(flutter pub publish *)`, `Bash(dart pub publish *)`) aşama profilinden gelsin. Diğer aşamalarda `AllowedTools = Tools`, `DisallowedTools` boş. `merge`: ajan `kopru`, rol/çıktı/kapı `null`, araç listeleri boş, süre 30 dk.
- `jobs.project_id` artık `projects(id)`'ye yabancı anahtar (plan açıkça istemiyordu; geçişteki proje satırları bunu karşılıyor ve `foreign_key_check` ile doğrulanıyor).
- K1 yolu `POST /api/jobs` (Görev 5'te kalkacak) için karar: `CreateAsync` proje kaydı yoksa geçişteki kuralla açar (ad = kimlik, fikir = girdi), varsa dokunmaz. Ayrıca bu uç yalnız `research` aşamasını kabul eder; `scope` vb. "Bilinmeyen aşama." ile `400` (yeni aşamalar işçide henüz araştırma gibi koşardı).
- `Schema.sql`'deki `PRAGMA journal_mode = WAL` koda alındı (transaction içinde değiştirilemiyor); `IF NOT EXISTS`'ler kalktı (sürüm denetimi yerini aldı). v2 `jobs` tanımı `Schema.sql` ve `Migrations.cs`'de iki kez yazılı; aynı biçimde oldukları test ediliyor (`Fresh_database_is_created_at_v2_with_the_same_shape_as_a_migrated_one`).
- `CreateNextAsync` saat geri gitse bile yeni işin `created_at` değerini projenin son işinden küçük yazmaz (son iş sırası bozulmasın diye).
- `JobWorker` değişmedi (K1 davranışı: `research` → `WaitingGate`); Görev 4'e bırakıldı.

Sözleşmesi değişen K1 testleri: `JobTransitionsTests` (49 → 64 çift, `Running→Done` izinli), `JobEndpointsTests.Invalid_requests_are_400_with_turkish_message` (`scope` satırı eklendi), `Support/TempDb` (`CopyFixture`, `OpenRaw`), `Support/SlowReadStore` (yeni üyeler).

## Görev 1 sonuçları

Ayrıntı ve tablolar: `bridge/spike/K2.md`. Örnekler: `bridge/spike/samples/yalitim.jsonl`, `gelistirici.jsonl`, `disari-yazma.jsonl`.

- **Sabit komut eki (A24):** `--safe-mode --restricted --setting-sources "" --strict-mcp-config --disable-slash-commands`. `init` satırında hook yok, MCP 0, yalnız 4 yerleşik eklenti, skill ve komut 0; `apiKeySource: "none"`, abonelik girişi çalışıyor.
- **`Agent`/`ToolSearch` (A25):** `--tools "Read,Glob,Grep,WebSearch,WebFetch"` ile ikisi de `init.tools`'ta yok, çağrılmadı; araştırma yine sonuç verdi (2 `WebFetch`, ~16 sn).
- **Geliştirici izinleri:** araç adı `Bash`. Kurallar: `--tools "Read,Glob,Grep,Edit,Write,Bash"`, `--allowedTools "Read,Glob,Grep,Edit,Write,Bash(flutter *),Bash(dart *)"`, `--disallowedTools "Bash(flutter pub publish *),Bash(dart pub publish *)"`. Gerçek koşu Flutter projesini kurdu, test yazdı, `flutter analyze` ve `flutter test` yeşil. `publish` (argümansız da), `git add/commit/checkout/remote`, `mkdir`, `rm`, `npm`, `curl`, `powershell`, `..\` yönlendirmesi reddedildi.
- **Klasör dışına yazma (Review Focus 1):** seçilen bayraklarla `Write`/`Edit` "is outside" hatasıyla, Bash yönlendirmesi izin reddiyle durdu; `..\disari.txt` ve `C:\Windows\Temp\disari.txt` oluşmadı. **Durdurma kuralı tetiklenmedi.**
- **Köprü ölünce çocuk süreç (A23, Review Focus 2), Step 7:** köprü `bin\Debug\net8.0\FounderOs.Bridge.exe` olarak başlatıldı (`Bridge__Token` ve `Bridge__ProjectsRoot` kullanıcı ortam değişkenlerinden), `projectId: "k2-surec-deneme"` işi gönderildi, `claude.exe` çocuğu görüldü (komut satırında yeni bayraklar vardı), iş `running` iken `Stop-Process -Force` ile köprü öldürüldü: **çocuk `claude.exe` 148 ms içinde yok oldu**, torun süreç kalmadı. Köprü yeniden başlatılınca iş "Köprü yeniden başladı, koşu yarıda kaldı." ile `failed` oldu. Ardından ikinci bir iş ("İki cümleyle Ankara'yı anlat.") yeni komut satırıyla uçtan uca koştu ve `waitingGate` ile bitti (boş `--setting-sources ""` argümanı .NET'ten doğru geçiyor). Köprü durduruldu; açık köprü ya da `claude` süreci bırakılmadı.
- Testler: 128 yeşil (125 + 3 yeni).

## Plandan sapmalar

- **Yalıtım bayrak kümesi plandakinden geniş:** plandaki `--safe-mode --strict-mcp-config` yerine `--safe-mode --restricted --setting-sources "" --strict-mcp-config --disable-slash-commands`. Neden: (1) `--safe-mode` tek başına 20 skill ve 56 komutu bırakıyor, eklenti listesi `init`'te görünüyor; (2) `--restricted` olmadan geliştirici `Write` aracıyla `..\disari.txt` ve `C:\Windows\Temp\disari.txt` dosyalarını **yazabildi** (karşılaştırma denemesi; iki dosya hemen silindi). `--restricted` `claude --help`'te bulunan, planda adı geçmeyen bir bayrak; plan "Görev 1 makinede doğrular, seçilen bayrak kümesi sabit komut eki olur" dediği için eklendi. (3) `--setting-sources ""` kullanıcının `~/.claude/settings.json` izinlerinin ve proje klasörüne yazılabilecek `.claude/settings.json` dosyasının koşuya girmesini engelliyor.
- Step 4 rol dosyasıyla koşulduğunda geliştirici araç çağırmadan reddetti; teknik ölçüm için aynı bayraklarla nötr bir sistem istemiyle yeniden koşuldu (K1'deki `hata.jsonl` gibi). `disari-yazma.jsonl` nötr koşudur.
- Step 3'teki gerçek geliştirici koşusu `git` ya da başka komut denemedi; ret davranışı aynı bayrak ve kurallarla iki ayrı izin denemesiyle ölçüldü (sonuçlar `K2.md` tablosunda; örnek dosyası olarak kaydedilmedi).
- `yalitim.jsonl` plandaki bayraklarla değil seçilen bayrak kümesiyle alındı; plandaki kümenin `init` karşılaştırması `K2.md` tablosunda.
- Step 7'de köprü `dotnet run` yerine derlenmiş `FounderOs.Bridge.exe` ile başlatıldı (öldürülen süreç doğrudan köprü olsun diye). İş, kullanıcının gerçek veritabanına ve `ProjectsRoot` altına `k2-surec-deneme` projesi olarak yazıldı (K1 Görev 7'deki gibi); iki iş: biri `failed` (kurtarma), biri `waitingGate`.
- Sözleşmesi değişen test: `ClaudeCliRunnerTests.Arguments_are_the_fixed_command` (yeni bayraklar, `--tools`, `--disallowedTools` yokluğu). `JobWorkerTests.Runner_receives_turkish_prompt_tools_and_system_prompt`'a `Tools` ve boş `DisallowedTools` denetimi eklendi. Yeni: `Tools_and_allowed_rules_come_from_separate_lists_and_disallowed_is_written_when_present`, `ChildProcessJobTests` (2 test).
- `ClaudeCliRunner` artık `IDisposable` (Job Object tutamacını DI kapanışta kapatır). `ChildProcessJob.Add` bitmiş süreçte bir şey yapmaz; canlı süreç eklenemezse `Win32Exception` atar, koşucu bunu uyarı olarak günlüğe yazar ve koşuyu sürdürür.

## Sorunlar

Çözülen:
- A23: köprü sert ölünce çocuk `claude` yaşıyordu → Job Object (`JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`) ile 148 ms'de ölüyor.
- A24: kullanıcı eklenti/hook/MCP sızması → yalıtım bayrakları.
- A25: `Agent`/`ToolSearch` → `--tools` ile koşuda yoklar.

Açık: yok.

Görev 2: sorun çıkmadı (testler ilk uygulamada yeşil; kırmızı aşaması derleme hatasıyla görüldü).

## Ertelenen bulgular

- **(Görev 3) `CheckoutAsync` kirli ağaçta:** `git switch` çakışmayan yerel değişiklikleri yeni dala taşır, çakışanda hata verir. Görev 4 `develop` hata/iptal yolunda önce `CommitAllAsync("wip: …")` yaptığı için `main`'e sızma beklenmez; yine de işçi aşama başında `IsCleanAsync` denetlemeli (plan `research`/`scope` için bunu istiyor).
- **(Görev 3) Uzun yollar:** Flutter projelerinde Windows'un 260 karakter sınırına takılan dosya olursa `git add` hata verebilir; `core.longpaths=true` eklenmedi. `ProjectsRoot` kısa (`C:\FounderOS\projeler`) olduğu için şimdilik sorun beklenmez.
- **(Görev 3) Git yokluğu açılışta denetlenmiyor:** `git` kurulu değilse ilk proje oluşturmada "git başlatılamadı" `GitException`'ı çıkar; `Validate()` `git`'i aramıyor.

- **(Görev 2) `GlobalId` = `events.rowid`:** SQLite, açık `INTEGER PRIMARY KEY`'i olmayan tablolarda `VACUUM` sırasında rowid'leri yeniden numaralayabilir. Olaylar silinmediği ve köprü `VACUUM` çalıştırmadığı için şimdilik sorun değil; ileride `events`'e açık bir `id INTEGER PRIMARY KEY` eklenirse bu güvenceye bağlanır (tablo yeniden kurulup tetikleyiciler yeniden yazılmalı).
- **(Görev 2) Geçişte ad = kimlik:** v1'den gelen projelerin adı kimlikleri (`k2-surec-deneme` gibi); arayüzde okunaklı ad gerekirse elle düzeltme ya da ad değiştirme ucu gerekir.
- **(Görev 2) Geçişte yedek yok:** v1→v2 tek transaction'da; başarısız olursa geri alınır, ama dosya yedeği alınmıyor. Gerçek veritabanı küçük olduğu için açılışta `bridge.db.v1.bak` kopyası alınması istenirse kolay eklenir.

- **Salt-okunur komutlar kuralsız izinli:** `git status`, `git log` benzeri, `ls`, `cat`, `echo`, `which`, `head`/`tail` geliştiricide `--allowedTools`'ta olmadan çalışıyor (Claude Code bunları güvenli sayıyor). Klasör dışını okuma (`cat ../x`) ve yazma reddedildi. Plan "`git` reddedilir" diyor; yazan `git` komutları reddediliyor, okuyanlar değil. Görev 4'te ajanın `git status` görmesi sorun mu, mimar karar versin.
- `flutter *` kuralı her `flutter` alt komutunu açıyor (`flutter pub add`, `flutter pub get` ağa çıkar, `flutter create` vb.). Plan bunu istiyor; paket ekleme yasağı yalnız rol dosyasında.
- Hiçbir yalıtım kipinde çalışma klasöründeki `AGENTS.md` sistem istemine kendiliğinden girmiyor; rollerin onu `Read` ile okuması gerekiyor (geliştirici koşusu ilk komutta okudu).
- `Bash` aracı Git Bash'e dayanıyor. Git Bash olmayan bir makinede araç adı farklı olabilir (`PowerShell`); şimdilik yalnız bu makine.
- Süreç başlatıldıktan sonra Job Object'e ekleniyor; arada çok kısa bir an var (çocuğun o an torun başlatması pratikte beklenmez). Askıda başlatma (`CREATE_SUSPENDED`) .NET `Process` ile mümkün değil.

## İlyas'tan beklenen

- Görev 3: yok.
- Görev 2: yok. Bilgin olsun: köprü bir sonraki açılışta `%LOCALAPPDATA%\FounderOS\bridge.db` dosyasını v2'ye geçirecek (eski işler ve olaylar korunur; geri dönüş için önceden elle kopya almak istersen köprüyü başlatmadan önce al).
- Görev 1: yok. İstersen `C:\FounderOS\projeler\k2-surec-deneme` deneme klasörünü ve veritabanındaki iki deneme işini silebilirsin; zararsızlar.

## Mimara sorular

1. Salt-okunur `git` komutları (`git status`, `git log`, `git diff`) geliştiricide izinli kalabilir mi, yoksa `--disallowedTools`'a `Bash(git *)` eklensin mi? (Eklenirse `flutter --version && git status` gibi bileşik komutların da reddedilmesi beklenir; bu denenmedi.)
2. `--restricted` sabit komuta eklendi (klasör dışına yazmayı yalnız o durduruyor). `bridge/AGENTS.md` kural 10 ve plan Global Constraints'teki bayrak listesi buna göre güncellensin mi?
3. (Görev 2) `POST /api/jobs` Görev 5'e dek yalnız `research` kabul ediyor ve eksik proje kaydını kendisi açıyor. Uygun mu, yoksa Görev 5'ten önce de kapatılsın mı?
4. (Görev 2) `jobs.project_id → projects(id)` yabancı anahtarı eklendi. Plan bunu açıkça istemiyordu; kalsın mı?
5. (Görev 3) Proje depolarında `core.autocrlf=false` (dosya diskte nasılsa depoda öyle) seçildi. Proje deposuna bir `.gitattributes` (`* text=auto eol=lf`) koymak istenirse bu şablonun (`bridge/templates/proje/`) işi; eklensin mi?
6. (Görev 3) Commit kimliği makinede tanımlıysa makinenin kimliği (`aktasilyas`) kullanılıyor; köprünün attığı commit'lerin her zaman "Founder OS" kimliğiyle ayırt edilmesi istenir mi?
