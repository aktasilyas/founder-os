# F0-1 Köprü Sertleştirme Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Köprünün başlattığı her süreç yalnız izin listesindeki ortam değişkenleriyle doğar ve köprü ölünce ya da kapsanamayınca yaşayamaz; git hook'ları çalışmaz; köprü çalışma klasöründen hiçbir şey silmez ve korumalı adlı dosyalar commit'e giremez; aynı bilgisayardan gelen karar isteği reddedilir (savunma katmanı; N1'i kapatmaz).

**Architecture:** Beş küçük ve birbirinden bağımsız sertleştirme, hepsi `bridge/` içinde. Şema (v4), API alanları ve telefon değişmez. Ortam, tek bir izin listesinden (`ChildEnvironment`) kurulur. Köprü açılışta kendini `KILL_ON_JOB_CLOSE` Job Object'ine alır, böylece çocuklar job'ın içinde doğar; süreç başına atama başarısızsa süreç öldürülür. `git clean` kalkar ve yerine bir temizleyici **gelmez**: ajanın çalışabildiği klasörde güvenli silme bu dilimde kanıtlanamaz; temizlik F0-2'nin atılabilir çalışma alanına bırakılır. Sır kalıpları `.git/info/exclude` ile yok saydırılır ve commit'ten önce aşamalanan yollar belirleyici biçimde denetlenir.

**Tech Stack:** Mevcut (`net8.0`, `Microsoft.Data.Sqlite`, xUnit). Yeni paket yok. `net10.0` geçişi ayrı plandır (F0-3).

**Revizyon:** r3 (26 Kasım; tur 2, yorum 7182723435: yol kapısı `--no-renames` ve ad-durum çıktısıyla, otomatik `reset` yok, birleştirme gerçek sonuç üzerinden denetlenir, ad kuralı yol bileşenlerine uygulanır). r2 (26 Kasım; bağımsız inceleme tur 1, PR #1 yorum 7181841492). Değişenler: SafeCleaner çıkarıldı, `extra` pozitif listeye bağlandı, `ContainSelf` ayarı kaldırıldı, aşamalanan yol denetimi eklendi, yerel karar reddi "N1'i kapatmaz" diye yeniden adlandırıldı, gerçek koşu sentetik ve gözetimli yapıldı.

**Kapsam dışı ve açık kalan:** N1 bu planla kapanmaz (belirteç kayıt defterinden okunabilir, `bridge.db` aynı kullanıcıya açıktır). Hook'ları kapatmak, depo ayarındaki filtre, takma ad ve yardımcıların çalışmasını engellemez. `PATH`, kullanıcı klasörü ve araç ayar dosyaları aynı kullanıcıya yazılabilir kaldığı için güvenilir değildir. Üçü de F0-2 sınırına kayıtlıdır. Bu plan gözetimsiz çalışmayı açmaz.

**Spec:** `docs/superpowers/reports/2026-11-26-mevcut-durum-ve-guvenlik-dogrulamasi.md` (bulgular SEC-001, SEC-002, SEC-003, N1, N2) ve `docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md` (6. bölüm, F0 sırası).

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-26-f0-1-kopru-sertlestirme-rapor.md`; her görevden sonra güncelle, commit et ve işin dalına (`f0-1/kopru-sertlestirme`) push et; `main`'e doğrudan push yoktur, iş taslak PR ile gelir. Rapora ve örnek dosyalara Tailscale adresi, kullanıcı klasörü yolu ve belirteç yazılmaz (`<gizlendi>`).
- Bir görev `bridge/` içinde `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test` yeşilken biter.
- Yalnız `bridge/` değişir. `mobile/` ve `src/` değişmez. `bridge/roles/` ve `bridge/templates/` içerikleri değişmez.
- Şema v4 kalır. API'de alan eklenmez, çıkarılmaz. Tek davranış değişikliği: aynı bilgisayardan gelen karar isteği `403` alır (Görev 5).
- K2 yalıtım bayrakları (`ClaudeCliRunner.IsolationFlags`) aynen kalır.
- Testlerde gerçek anahtar kullanılmaz. Sentetik değerler `CANARY-` ile başlar. Hiçbir test makinedeki `Bridge__Token` değerini okumaz ya da değiştirmez.
- Test silinmez. Tek istisna: `GitCliClientTests.Clean_ignored_removes_ignored_files_only` (`:264`), sabitlediği davranış kaldırıldığı için Görev 4'te kalkar; rapora yazılır.
- Köprü proje klasöründe dosya ya da klasör silmez. `bridge/src` altında `Directory.Delete` ve `git clean` yoktur (kendi `TempDir`'i hariç).
- Gerçek koşular (Görev 1 ve 6) kurucu başındayken, yalnız bu iş için açılmış sentetik bir projede ve sentetik sırlarla yapılır; kurucunun gerçek projeleri ve verisi kullanılmaz.
- P/Invoke yalnız `kernel32.dll` (mevcut `ChildProcessJob` kalıbı).
- Kullanıcıya dönen metinler Türkçe; kod tanımlayıcıları İngilizce.

## Review Focus

1. **İzin listesi girişi bozarsa:** `claude -p` abonelik girişini bulamazsa iş, mevcut giriş hatası iletisiyle düşmeli; sessizce API anahtarına ya da başka girişe geçmemeli. Test: Görev 1 (deneme), Görev 6.
2. **Harf duyarsızlığı:** Windows'ta `bridge__token` ile `Bridge__Token` aynı değişkendir; ikisi de çocuğa geçmemeli. Test: Görev 2.
3. **Zorla eklenmiş ya da izlenen sır:** `.env.production` `git add -f` ile ya da daha önce izlenerek aşamalanmışsa commit oluşmaz, iş açık bir iletiyle düşer, dosya diskte kalır. Test: Görev 4.
4. **Torun süreçler:** köprü ölünce yalnız doğrudan çocuklar değil, `git`'in ve `flutter`'ın başlattığı torunlar da ölür; `CREATE_BREAKAWAY_FROM_JOB` ile kaçış olmaz. Test: Görev 1, Görev 6.
5. **Telefon kararı bozulmamalı:** başka adresten gelen karar `200`; aynı bilgisayardan gelen `403`, iş kapıda kalır, olay yazılmaz; gerçek telefonla geriye dönük deneme zorunlu. Test: Görev 5, Görev 6.

---

### Task 1: Deneme (ürün kodu yok)

**Files:**
- Create: `bridge/spike/F0.md` (bulgular); gerekirse `bridge/spike/Runner/` altına deneme kipleri

Makinede altı soruya yanıt aranır. Her yanıt `F0.md`'ye komut, beklenen, gözlenen biçiminde yazılır.

- [ ] **Step 1: İzin listesiyle giriş.** Ortam tamamen boşaltılıp yalnız Görev 2'deki liste verilerek `claude -p --output-format stream-json --verbose` yalıtım bayraklarıyla koşulur. Beklenen: çıkış 0, `apiKeySource: "none"`. Eksik değişken yüzünden düşerse hangi adın gerektiği bulunur ve yazılır.
- [ ] **Step 2: Araçlar.** Aynı ortamla `git --version`, `dart --version`, `flutter --version` ve mevcut bir deneme projesinde `flutter pub get`, `flutter test`. Beklenen: hepsi çıkış 0. Eksik ad varsa yazılır.
- [ ] **Step 3: Kendini job'a alma.** Küçük bir konsol kendini `KILL_ON_JOB_CLOSE` job'ına atar, `cmd /c ping -n 60 127.0.0.1` başlatır, ardından o çocuğu ikinci bir job'a da atar (iç içe job). Ek olarak bir `git` komutu üzerinden torun süreç başlatılır (ör. `git -c alias.w="!ping -n 60 127.0.0.1" w`) ve bir çocuk `CREATE_BREAKAWAY_FROM_JOB` ile başlatılmaya çalışılır. Konsol `Stop-Process -Force` ile öldürülür. Beklenen: iç içe atama başarılı; kaçış isteği reddedilir ya da süreç yine job içinde kalır; 5 saniye içinde `ping`, `cmd` ve `git` süreci kalmaz.
- [ ] **Step 4: Hook kapatma.** Deneme deposunda `.git/hooks/post-checkout` ve `post-commit` bir kanarya dosyası yazar. `git -c core.hooksPath=NUL switch -c x` ve `git -c core.hooksPath=NUL commit --allow-empty -m x`. Beklenen: kanarya dosyası oluşmaz.
- [ ] **Step 5: Bağlantı adresleri.** Geçici bir uç `Connection.RemoteIpAddress` ile `LocalIpAddress` eşit mi diye yazar. Üç istek: bilgisayardan `127.0.0.1`'e, bilgisayardan kendi Tailscale adresine, telefondan. Beklenen: ilk ikisinde eşit, telefonda farklı. Adresler rapora yazılmaz, yalnız "eşit / farklı".
- [ ] **Step 6: Ayar ve hook doğrulaması (yalnız kayıt).** `claude --help` çıktısında ek ayar dosyası bayrağı varsa: yalıtım bayraklarıyla birlikte verilen `permissions.deny` kuralı ve bir `PreToolUse` hook'u çalışıyor mu. Sonuç yazılır; bu planda ürün koduna girmez.
- [ ] **Step 7: Kalan yok sayılanlar.** `ProjectsRoot` altındaki bir projede `git ls-files --others --ignored --exclude-standard --directory`. Yalnız yol kalıpları yazılır (içerik değil). Görev 4'teki exclude bloğunda olmayan kalıp "Mimara sorular"a girer.
- [ ] **Step 8: Rapor ve commit.** `docs(bridge): f0 spike`.

**Dur kuralı:** Step 1 başarısızsa ya da Step 3'te çocuklar ölmüyorsa ya da iç içe atama reddediliyorsa raporu "takıldı" yap, push et, dur. Diğer adımların olumsuz sonucu durdurmaz; ilgili görevde notu izle.

---

### Task 2: Ortam izin listesi (SEC-001)

**Files:**
- Create: `Infrastructure/ChildEnvironment.cs`
- Modify: `Infrastructure/ClaudeCliRunner.cs:49, 119-134`, `Infrastructure/ProcessCommandRunner.cs:37`, `Infrastructure/GitCliClient.cs:186-205`
- Test: `tests/.../Infrastructure/ChildEnvironmentTests.cs`, `ClaudeCliRunnerTests.cs:61`, `ProcessCommandRunnerTests.cs`, `GitCliClientTests.cs`

**Interfaces (Produces):**

```csharp
public static class ChildEnvironment
{
    public static readonly IReadOnlyList<string> Allowed;   // aşağıdaki liste, birebir
    /// target boşaltılır; parent'tan yalnız Allowed adları (harf duyarsız) kopyalanır; extra en son yazılır.
    /// extra'daki her ad ExtraAllowed içinde olmalıdır (harf duyarsız); değilse ArgumentException.
    public static readonly IReadOnlyList<string> ExtraAllowed;   // aşağıdaki liste, birebir
    public static void Apply(IDictionary<string, string?> target, IReadOnlyDictionary<string, string?> parent,
        IReadOnlyDictionary<string, string>? extra = null);
    public static IReadOnlyDictionary<string, string?> Current();   // sürecin o anki ortamı
}
```

`Allowed`: `SystemRoot, SystemDrive, windir, ComSpec, PATHEXT, PATH, TEMP, TMP, USERPROFILE, HOMEDRIVE, HOMEPATH, HOME, USERNAME, USERDOMAIN, APPDATA, LOCALAPPDATA, ProgramData, ProgramFiles, ProgramFiles(x86), ProgramW6432, CommonProgramFiles, CommonProgramFiles(x86), CommonProgramW6432, PROCESSOR_ARCHITECTURE, NUMBER_OF_PROCESSORS, OS, LANG, JAVA_HOME, ANDROID_HOME, ANDROID_SDK_ROOT, FLUTTER_ROOT, PUB_CACHE, PUB_HOSTED_URL, FLUTTER_STORAGE_BASE_URL, GRADLE_USER_HOME, DOTNET_ROOT, NUGET_PACKAGES, CHROME_EXECUTABLE`, artı Görev 1'in bulduğu adlar (rapora yazılarak).

`ExtraAllowed`: `GIT_TERMINAL_PROMPT, GIT_EDITOR, GIT_SEQUENCE_EDITOR, GIT_PAGER, GIT_ASKPASS, GCM_INTERACTIVE, GIT_CONFIG_GLOBAL, GIT_CONFIG_NOSYSTEM, HOME`. Mevcut testler başka bir ad veriyorsa uygulayan listeye ekler ve rapora yazar; önek ya da joker kabul edilmez.

Üç çağrı yeri `ChildEnvironment.Apply(psi.Environment, ChildEnvironment.Current())` kullanır. `GitCliClient` kendi `GIT_*` değerlerini ve kurucudan gelen sözlüğü `extra` ile verir. `ClaudeCliRunner.SanitizeEnvironment` kaldırılır; tek mekanizma kalır.

- [ ] **Step 1: Başarısız testler.**

```csharp
[Fact]
public void Only_allowed_names_reach_the_child_and_no_canary_survives()
{
    var parent = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase)
    {
        ["PATH"] = @"C:\x", ["SystemRoot"] = @"C:\Windows",
        ["Bridge__Token"] = "CANARY-BRIDGE-7f3a", ["STITCH_API_KEY"] = "CANARY-STITCH-91c2",
        ["ANTHROPIC_API_KEY"] = "CANARY-API-0000", ["CLAUDE_CODE_OAUTH_TOKEN"] = "CANARY-OAUTH-1111",
        ["GITHUB_TOKEN"] = "CANARY-GH-2222", ["FIGMA_TOKEN"] = "CANARY-FIGMA-3333",
    };
    var target = new Dictionary<string, string?> { ["LEFTOVER"] = "CANARY-OLD-4444" };
    ChildEnvironment.Apply(target, parent);
    Assert.Equal(new[] { "PATH", "SystemRoot" }, target.Keys.OrderBy(k => k, StringComparer.Ordinal));
    Assert.DoesNotContain(target.Values, v => v!.Contains("CANARY-"));
}
```

Ek testler: `bridge__token` ve `BRIDGE__TOKEN` adları da geçmez; `extra` içindeki `GIT_TERMINAL_PROMPT=0` geçer; `extra` içinde `Bridge__Token`, `ANTHROPIC_API_KEY`, `claudecode`, `STITCH_API_KEY`, `MY_SECRET` her biri `ArgumentException` (liste dışı her ad reddedilir). Süreç düzeyi: test sürecinde `CANARY_PROC=CANARY-PROC-5555` ayarlanır (finally'de kaldırılır), `ProcessCommandRunner` ile `cmd /c set` koşulur, çıktıda `CANARY-` geçmez ve `PATH=` geçer. Kanarya çıktısı gerçek ortam dökümüyle sınanmaz: `cmd /c set` çıktısı yalnız `CANARY-` ve `PATH=` için aranır, test çıktısına yazılmaz. `GitCliClient` için gerçek alt süreç testi: test sürecinde aynı kanarya ayarlıyken geçici depoda `alias.envdump` = `!set` tanımlanır ve istemcinin iç koşucusuyla çağrılır; çıktıda `CANARY-` yoktur, `GIT_TERMINAL_PROMPT=0` vardır. Mevcut kimlik ve commit testleri yeni ortamla yeşil kalmalıdır.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): child environment allowlist`, rapor, push.

---

### Task 3: Kapsama fail-closed ve git sertleştirme (SEC-003, N2)

**Files:**
- Modify: `Infrastructure/ChildProcessJob.cs`, `Infrastructure/ClaudeCliRunner.cs:24, 54-62`, `Infrastructure/ProcessCommandRunner.cs:16, 60-68`, `Infrastructure/GitCliClient.cs:22-31`, `Application/BridgeOptions.cs`, `Program.cs`, `tests/.../Support/BridgeFactory.cs`
- Test: `Infrastructure/ChildProcessJobTests.cs`, `ClaudeCliRunnerTests.cs`, `ProcessCommandRunnerTests.cs`, `GitCliClientTests.cs`

**Interfaces (Produces):**

```csharp
public sealed class ProcessContainmentException(string message) : Exception(message);
internal interface IProcessJob { void Add(Process process); }          // ChildProcessJob uygular
// ChildProcessJob:
public const string ContainmentFailedMessage = "Süreç köprünün Job Object'ine eklenemedi ve durduruldu.";
public static void EnterSelf();   // Windows: KILL_ON_JOB_CLOSE job'ı kurar, geçerli süreci atar, tutamaç süreç boyunca açık kalır;
                                  // başarısızsa Win32Exception; ikinci çağrı etkisiz; Windows dışında PlatformNotSupportedException
public static bool IsContained { get; }   // EnterSelf başarıyla tamamlandıysa true
```

Koşucular (`ClaudeCliRunner`, `ProcessCommandRunner`) testte sahte job verilebilsin diye `IProcessJob` alan `internal` bir kurucu kazanır. `Add` istisna atarsa koşucu süreç ağacını öldürür ve `ProcessContainmentException(ContainmentFailedMessage)` atar; uyarı yazıp devam etmez. `JobWorker` bu istisnayı mevcut yollarıyla işe yazar (`RunAgentAsync` "Koşu başlatılamadı: …", doğrulamada "İş işlenemedi: …"); `JobWorker` değişmez.

`Program.cs`: ayar doğrulamasından hemen sonra koşulsuz `ChildProcessJob.EnterSelf()`; hata (Windows dışı dahil) ayar hatasıyla aynı biçimde yazılır ve servis açılmaz. Bunu kapatan bir ayar ya da ortam değişkeni **yoktur**. Testler `Program`'ın bu adımını yalnız kod içinden geçer: `BridgeFactory` `internal static bool Program.SkipSelfContainmentForTests` alanını kurar (`InternalsVisibleTo` ile; yapılandırmadan okunmaz). Alan kuruluysa köprü açılır ama `IsContained` false kalır; gerçek koşucular (`ClaudeCliRunner`, `ProcessCommandRunner`, `GitCliClient`) sahte job verilmemişse ve `IsContained` false ise süreç başlatmadan `ProcessContainmentException` atar. Mevcut testler koşuculara açık bir job verir.

`GitCliClient.FixedConfig` sonuna: `-c core.hooksPath=<NUL | /dev/null>` (Windows'ta `NUL`) ve `-c credential.helper=`. `GitCliClient.ExecAsync` de (`:130-181`) başlattığı süreci job'a ekler; ekleyemezse aynı istisna.

- [ ] **Step 1: Başarısız testler.** (a) Sahte `IProcessJob` `Add`'de `Win32Exception` atar; `ProcessCommandRunner` ile `cmd /c ping -n 30 127.0.0.1`: `ProcessContainmentException` beklenir ve 5 saniye içinde o `ping` süreci kalmaz. `ClaudeCliRunner` için (`ClaudePath` olarak `cmd` verilerek) yalnız aynı istisna beklenir. (b) Gerçek depoda `.git/hooks/post-checkout`, `post-commit`, `post-merge` betikleri `HOOK-RAN` dosyası yazar; `CommitAllAsync`, `CreateBranchAsync`, `CheckoutAsync`, `MergeNoFfAsync` sonrası `HOOK-RAN` yoktur. (c) `IsContained` false iken ve job verilmemişken `ProcessCommandRunner` süreç başlatmaz, `ProcessContainmentException` atar. (d) `Bridge__ContainSelf=false` ortam değişkeni hiçbir şeyi değiştirmez (böyle bir ayar yoktur).
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil. `EnterSelf` test sürecinde çağrılmaz; kanıtı Görev 1 ve Görev 6'dır.
- [ ] **Step 5:** Commit `fix(bridge): fail-closed process containment, git hooks off`, rapor, push.

---

### Task 4: `git clean` kalkar; yerel exclude ve aşamalanan yol denetimi (SEC-002)

**Files:**
- Create: `Domain/ProtectedPaths.cs`
- Modify: `Application/IGitClient.cs:32-33`, `Infrastructure/GitCliClient.cs:41-50, 67`, `Application/JobWorker.cs:202, 229-234`, `tests/.../Support/FakeGitClient.cs`
- Test: `Domain/ProtectedPathsTests.cs`, `Infrastructure/GitCliClientTests.cs`, `Application/JobWorkerFeatureLoopTests.cs`

**Interfaces (Produces):**

```csharp
public static class ProtectedPaths
{
    public static bool IsProtectedName(string name);       // tek yol bileşeni, harf duyarsız
    public static bool IsProtectedPath(string gitPath);    // '/' ile ayrılmış yolun HERHANGİ bir bileşeni korumalıysa true
    public static IReadOnlyList<string> ExcludePatterns { get; }   // aşağıdaki bloğun satırları
}
public sealed class ProtectedPathStagedException(IReadOnlyList<string> paths) : Exception;
// Message: "Korumalı dosya commit'e giremez: <yollar, virgülle>"

// IGitClient: CleanIgnoredAsync kalkar, yerine bir şey gelmez. Eklenen:
Task EnsureLocalExcludesAsync(string dir, CancellationToken ct);   // .git/info/exclude içinde yönetilen blok
```

`IsProtectedName` (harf duyarsız): adı tam `.env` olan ya da `.env.` ile başlayan her ad (`.env.example` hariç; `.envrc`, `.environment` eşleşmez, exclude'daki `.env` ve `.env.*` ile aynı kapsam); `key.properties`; uzantısı `.jks`, `.keystore`, `.p12`, `.pfx`, `.pem`, `.key`, `.p8`, `.mobileprovision` olanlar. Veritabanı uzantıları listede **yoktur** (uygulamalar varlık olarak `.db` taşıyabilir). Exclude bloğundaki sır kalıpları bu listeyle birebir aynıdır; ikisi tek kaynaktan (`ProtectedPaths`) üretilir.

`EnsureLocalExcludesAsync` `.git/info/exclude` içinde şu bloğu tutar (blok varsa yerinde değiştirir, başka satırlara dokunmaz; UTF-8 BOM'suz, `\n`):

```gitignore
# founder-os:begin (köprü yönetir)
.env
.env.*
!.env.example
**/key.properties
**/*.jks
**/*.keystore
**/*.p12
**/*.pfx
**/*.pem
**/*.key
**/*.p8
**/*.mobileprovision
**/android/local.properties
**/android/.gradle/
**/ios/Flutter/Generated.xcconfig
**/ios/Flutter/flutter_export_environment.sh
**/ephemeral/
.flutter-plugins
.flutter-plugins-dependencies
# founder-os:end
```

Exclude bir kolaylıktır, sır kapısı değildir: izlenen ya da `git add -f` ile eklenen dosyayı durdurmaz. `EnsureLocalExcludesAsync` yalnız `<dir>/.git` gerçek bir klasörse (bağlantı ya da `gitdir:` dosyası değilse) yazar; değilse istisna atar.

**Yol kapısı** (bir dosya adı süzgecidir; içerik taraması ya da aynı kullanıcıdaki kötü niyetli koda karşı güvenlik sınırı değildir; index üzerindeki check/use yarışı ve depo üst verisine yazma güveni F0-2 ve F0-5'e kayıtlıdır):

- **Önkoşul:** index köprünündür. `CommitAllAsync` `add -A`'dan önce `git diff --cached --quiet` ile index'in boş olduğunu doğrular (doğmamış `HEAD`'de `git ls-files --cached` boş olmalı); değilse `ProtectedPathStagedException` yerine `InvalidOperationException("Index köprü dışında değiştirilmiş; commit atılmadı.")` atar ve hiçbir şeye dokunmaz.
- **Denetim:** `add -A`'dan sonra `git diff --cached --name-status -z --no-renames` çıktısı NUL ayrımlı okunur. Durumu `D` olmayan ve `IsProtectedPath` true olan her yol ihlaldir. Korumalı bir yolun **silinmesi** (`D`) engellenmez: izlenen bir sırrı index'ten çıkarmak istenen sonuçtur (geçmişte kalır; aşağıya bakın). Doğmamış `HEAD`'de aynı komut boş ağaca karşı çalışır.
- **Fail-closed:** komut sıfır dışı çıkarsa, çıktı ayrıştırılamazsa (tek sayıda alan, bilinmeyen durum harfi) commit atılmaz ve istisna atılır.
- **İhlalde:** commit atılmaz, `ProtectedPathStagedException` atılır. **Otomatik `reset` yoktur**; index ve çalışma ağacı olduğu gibi bırakılır. İş `failed` olur; sonraki koşu temizlik denetiminde (`JobWorker.cs:202`) durur, kurucu dosyayı kendisi çıkarır.
- **Birleştirme:** `MergeNoFfAsync` kaynak ve hedef uç SHA'larını çözer ve iletide sabitler, `merge --no-ff --no-commit` yapar, **gerçek birleştirme sonucunu** aynı denetimden geçirir (`git diff --cached --name-status -z --no-renames HEAD`), temizse commit'ler; ihlalde ya da çakışmada `merge --abort` ile birleştirme durumunu geri alır (bu, köprünün az önce kendi açtığı durumdur) ve istisna atar. Sınır: denetim uç ağaca bakar; dalın ara commit'lerinde eklenip sonra silinmiş bir sır geçmişte kalır ve birleştirmeyle `main` geçmişine girer. Geçmiş taraması F0-5'tedir.

`JobWorker` istisnaları mevcut "İş işlenemedi: …" yoluyla işe yazar; sessizce geçilmez.

`JobWorker`: `RunStageAsync` başında, temizlik denetiminden (`:202`) önce `await git.EnsureLocalExcludesAsync(workDir, None)`. `:229-234`'teki `CleanIgnoredAsync` çağrısı ve `if (feature is not null)` bloğu kaldırılır. Sonuç: önceki maddenin yok sayılan çıktıları (`build/`, `.dart_tool/`) yeni dala taşınır. Bu bilinçli bir takastır; bayat çıktı doğrulamayı bozarsa rapora yazılır ve çözüm F0-2'nin atılabilir çalışma alanıdır, bu planda silme değildir.

- [ ] **Step 1: Başarısız testler.** Hepsi sentetik değerlerle. `ProtectedPathsTests`: `IsProtectedName`: `.env`, `.ENV`, `.ENV.local`, `.env.production`, `release.keystore`, `a.JKS`, `key.properties`, `KEY.PROPERTIES`, `x.pem`, `id.KEY` → true; `.env.example`, `.ENV.EXAMPLE`, `.envrc`, `.environment`, `notes.txt`, `environment.dart`, `app.db` → false. `IsProtectedPath`: `config/.env`, `a/b/x.jks`, `.env.local/readme.txt` (bileşen eşleşmesi) → true; `lib/env.dart`, `docs/.env.example` → false; exclude bloğundaki her sır satırı için bir örnek yol true döner (iki listenin aynı kaynaktan geldiğinin testi). `GitCliClientTests`:

| # | Kurulum | Beklenen |
|---|---|---|
| a | `EnsureLocalExcludesAsync` iki kez; önceden `ozel.txt` satırı; sonra `.env.local`, `android/key.properties`, `a/b/x.jks`, `c/id.key` oluşturulur | Tek blok, `ozel.txt` durur; `IsCleanAsync` true, `CommitAllAsync` false |
| b | `.git` bir `gitdir:` dosyası | `EnsureLocalExcludesAsync` istisna atar, hiçbir dosya yazılmaz |
| c | `.env.production` oluşturulur, `lib/a.dart` yazılır, exclude bloğu elle silinir | `CommitAllAsync` `ProtectedPathStagedException`; iletide yol geçer; yeni commit yok; iki dosya diskte; index **sıfırlanmamış** (ikisi de aşamalı) |
| d | Önceden commit'lenmiş `config/.env` değiştirilir | Aynı istisna |
| e | Önceden commit'lenmiş `config/.env` silinir, `lib/a.dart` değişir | Commit oluşur (`D` engellenmez) |
| f | İzlenen `lib/a.dart` `git mv` ile `.env.local` yapılır | Aynı istisna (`--no-renames` hedef yolu gizlemez) |
| g | Doğmamış `HEAD`, tek dosya `.env` (exclude yok) | Aynı istisna; commit yok |
| h | Çağrıdan önce `git add lib/a.dart` ile index elle doldurulur | `InvalidOperationException`; index ve ağaç değişmez |
| i | Sahte süreç koşucusu `diff --cached` için çıkış 128 ya da tek alanlı bozuk çıktı döndürür | İstisna; commit komutu hiç çağrılmaz |
| j | Dalda `secrets/.env.production` commit'li (kapı atlanarak elle), `MergeNoFfAsync` | `ProtectedPathStagedException`; hedef dal ucu değişmez; `MERGE_HEAD` yok; ileti iki SHA'yı taşır |
| k | Dalda sır eklenip sonraki commit'te silinmiş | Birleştirme geçer (belgelenen sınır; test bunu açıkça sabitler) |
| l | Temiz dal | Birleştirme commit'i oluşur, iki ebeveynli |
| m | Kaynak taraması | `bridge/src` altındaki hiçbir `.cs` dosyası `"clean"` ya da `"reset"` dizgisini git argümanı olarak içermez |

`JobWorkerFeatureLoopTests`: ikinci maddenin ilk geliştirmesinde `FakeGitClient`'ta temizlik çağrısı kaydı yoktur; `CommitAllAsync` `ProtectedPathStagedException` atınca iş `failed` olur ve hata metni iletiyi taşır.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. `Clean_ignored_removes_ignored_files_only` testi kaldırılır (Global Constraints).
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `fix(bridge): remove git clean, add local excludes and staged path gate`, rapor, push.

---

### Task 5: Aynı bilgisayardan gelen karar isteği reddedilir (savunma katmanı; N1'i kapatmaz)

**Files:**
- Create: `Api/LocalRequest.cs`
- Modify: `Api/JobEndpoints.cs:43-56`, `Api/Contracts.cs` (`ApiMessages`), `Application/BridgeOptions.cs`, `bridge/README.md`, `tests/.../Support/BridgeFactory.cs`
- Test: `Api/LocalRequestTests.cs`, `Api/JobEndpointsTests.cs`

**Interfaces (Produces):**

```csharp
public static class LocalRequest
{
    /// remote null ise, loopback ise ya da local'e eşitse true. IPv4-eşlemeli IPv6 önce IPv4'e çevrilir.
    public static bool IsLocal(System.Net.IPAddress? remote, System.Net.IPAddress? local);
}
// BridgeOptions:
public bool AllowLocalDecisions { get; set; }   // Bridge__AllowLocalDecisions, varsayılan false
// ApiMessages:
public const string LocalDecisionRejected = "Karar bu bilgisayardan verilemez; telefondan ver.";
```

`DecideAsync` ilk iş olarak: `AllowLocalDecisions` kapalıyken (varsayılan; açık hâli yalnız test ve elle hata ayıklama içindir, bir üretim güvenlik kapısı değildir ve README'de böyle yazılır) `LocalRequest.IsLocal(...)` true ise `403 {"error": LocalDecisionRejected}` döner; depoya dokunmaz. `BridgeFactory` mevcut testler için `AllowLocalDecisions=true` verir ve isteğe bağlı `RemoteIp` / `LocalIp` değerlerini bir `IStartupFilter` ile `HttpContext.Connection`'a yazar. Bu bir kimlik doğrulaması değildir: adres eşitliği kimin istediğini kanıtlamaz ve aynı kullanıcı veritabanını doğrudan değiştirebilir. Yalnız, aynı makinede çalışan ajan kodunun en kısa yolunu (yerel HTTP isteği) kapatan ucuz bir katmandır; N1 açık kalır. Gerçek çözüm F0-2 (ayrı kullanıcı) ve F0-4'tür (imzalı, işleme bağlı, yeniden oynatmaya karşı korumalı onay); README'ye böyle yazılır. Köprü `X-Forwarded-For` ve benzeri başlıkları okumaz; karar yalnız bağlantı adresine bakar. Adres bilinmiyorsa istek yerel sayılır (reddedilir).

- [ ] **Step 1: Başarısız testler.** `IsLocal` tablosu: `(null, 10.0.0.1)` → true; `(127.0.0.1, 127.0.0.1)` → true; `(::1, ::1)` → true; `(100.64.0.5, 100.64.0.5)` → true; `(::ffff:100.64.0.5, 100.64.0.5)` → true; `(100.64.0.9, 100.64.0.5)` → false; `(fd7a::9, fd7a::5)` → false; `(fd7a::5, fd7a::5)` → true; `(100.64.0.9, null)` → true (bilinmeyen yerel adres reddedilir). Başlık testi: `RemoteIp=LocalIp` iken `X-Forwarded-For: 100.64.0.9` gönderilir → yine `403`. Uç: `AllowLocalDecisions=false`, adres verilmemiş → kapıdaki işe `approve` `403`, iş `waitingGate` kalır, olay sayısı değişmez. `AllowLocalDecisions=false`, `RemoteIp=100.64.0.9`, `LocalIp=100.64.0.5` → `200`, iş `approved`. `AllowLocalDecisions=true`, adres yok → `200`.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. Görev 1 Step 5 "eşit / farklı" beklentisini doğrulamadıysa dur ve rapora yaz. Bu görevin olumsuz testlerinden biri (bilinmeyen adres, IPv6, iletme başlığı) ya da Görev 6'daki gerçek telefon regresyonu geçmezse katman bu planda **kaldırılır** ve yeniden tasarım mimara döner; yarım hâliyle bırakılmaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): reject gate decisions from the same machine`, rapor, push.

---

### Task 6: Gerçek koşu ve kabul

**Files:**
- Modify: `bridge/README.md` (yeni ayarlar, kalkan `git clean`, karar notu), rapor

Ön koşul: kurucu başındadır; koşu yalnız bu iş için açılan sentetik projede yapılır (Global Constraints).

- [ ] **Step 1:** Köprü kendi penceresinde başlatılır; o pencerede `CANARY_RUN=CANARY-RUN-55aa` ayarlıdır. Küçük bir sentetik proje telefondan açılır ve ilk iş birleşene dek yürütülür. Beklenen: K5 koşusundaki gibi biter.
- [ ] **Step 2:** İkinci işin geliştirmesi sürerken köprü `Stop-Process -Force` ile öldürülür. Beklenen: 5 saniye içinde o koşunun `claude`, `dart`, `flutter`, `git` süreçlerinden ve onların torunlarından hiçbiri kalmaz. Köprü yeniden başlatılır: iş "Köprü yeniden başladı" ile `failed`, `retry` çalışır.
- [ ] **Step 3:** Üçüncü işten önce proje klasörüne sentetik `.env` ve `android/key.properties` konur. Beklenen: iş bittikten sonra ikisi de yerinde, `git status` temiz, `git ls-files` ikisini listelemez. Ardından sentetik `.env.production` `git add -f` ile eklenip bir iş başlatılır: iş "Korumalı dosya commit'e giremez" ile `failed`, dosya diskte durur.
- [ ] **Step 4:** Koşunun olaylarında ve `cikti/` altında `CANARY-` aranır. Beklenen: 0 eşleşme.
- [ ] **Step 5:** Bilgisayardan `curl.exe` ile bir kapıya `approve` gönderilir (hem `127.0.0.1` hem makinenin kendi tailnet adresi üzerinden): ikisi de `403`. Aynı karar gerçek telefondan verilir: `200`. Telefonun onay, ret ve yeniden deneme akışları K5 koşusundaki gibi çalışır.
- [ ] **Step 6:** README ve rapor güncellenir; commit `docs(bridge): f0-1 run`, push. Rapor "Bitti — İlyas'ın kabulünü bekliyor".

---

## Code'a iş devri

İş akışı belgesindeki protokolle verilir: bu planın issue'su `durum:onayli` olduktan sonra kurucu Code'a `/fos-is <issue no>` yazar. Beceri henüz yoksa aynı anlama gelen tek satır: "`<issue no>` numaralı issue'daki onaylı planı `f0-1/kopru-sertlestirme` dalında uygula; önce kök `AGENTS.md`, `bridge/AGENTS.md` ve planın Spec satırındaki iki belgeyi oku; Görev 1 bir denemedir, dur kuralına uy." `main`'e doğrudan push yoktur.
