# F0-1 Köprü Sertleştirme Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Köprünün başlattığı her süreç yalnız izin listesindeki ortam değişkenleriyle doğar ve köprü ölünce ya da kapsanamayınca yaşayamaz; git hook'ları çalışmaz; yok sayılan dosyalar toptan silinmez ve sır dosyaları commit'lenmez; aynı bilgisayardan gelen karar isteği reddedilir.

**Architecture:** Beş küçük ve birbirinden bağımsız sertleştirme, hepsi `bridge/` içinde. Şema (v4), API alanları ve telefon değişmez. Ortam, tek bir izin listesinden (`ChildEnvironment`) kurulur. Köprü açılışta kendini `KILL_ON_JOB_CLOSE` Job Object'ine alır, böylece çocuklar job'ın içinde doğar; süreç başına atama başarısızsa süreç öldürülür. `git clean` kalkar; yerine yalnız `build` ve `.dart_tool` klasörlerini önce tarayıp sonra silen `SafeCleaner` ve sır kalıplarını her dalda yok saydıran `.git/info/exclude` bloğu gelir.

**Tech Stack:** Mevcut (`net8.0`, `Microsoft.Data.Sqlite`, xUnit). Yeni paket yok. `net10.0` geçişi ayrı plandır (F0-3).

**Spec:** `docs/superpowers/reports/2026-11-26-mevcut-durum-ve-guvenlik-dogrulamasi.md` (bulgular SEC-001, SEC-002, SEC-003, N1, N2) ve `docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md` (6. bölüm, F0 sırası).

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-26-f0-1-kopru-sertlestirme-rapor.md`; her görevden sonra güncelle, commit et, push et. Rapora ve örnek dosyalara Tailscale adresi, kullanıcı klasörü yolu ve belirteç yazılmaz (`<gizlendi>`).
- Bir görev `bridge/` içinde `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test` yeşilken biter.
- Yalnız `bridge/` değişir. `mobile/` ve `src/` değişmez. `bridge/roles/` ve `bridge/templates/` içerikleri değişmez.
- Şema v4 kalır. API'de alan eklenmez, çıkarılmaz. Tek davranış değişikliği: aynı bilgisayardan gelen karar isteği `403` alır (Görev 5).
- K2 yalıtım bayrakları (`ClaudeCliRunner.IsolationFlags`) aynen kalır.
- Testlerde gerçek anahtar kullanılmaz. Sentetik değerler `CANARY-` ile başlar. Hiçbir test makinedeki `Bridge__Token` değerini okumaz ya da değiştirmez.
- Test silinmez. Tek istisna: `GitCliClientTests.Clean_ignored_removes_ignored_files_only` (`:264`), sabitlediği davranış kaldırıldığı için Görev 4'te kalkar; rapora yazılır.
- P/Invoke yalnız `kernel32.dll` (mevcut `ChildProcessJob` kalıbı).
- Kullanıcıya dönen metinler Türkçe; kod tanımlayıcıları İngilizce.

## Review Focus

1. **İzin listesi girişi bozarsa:** `claude -p` abonelik girişini bulamazsa iş, mevcut giriş hatası iletisiyle düşmeli; sessizce API anahtarına ya da başka girişe geçmemeli. Test: Görev 1 (deneme), Görev 6.
2. **Harf duyarsızlığı:** Windows'ta `bridge__token` ile `Bridge__Token` aynı değişkendir; ikisi de çocuğa geçmemeli. Test: Görev 2.
3. **Bağlantı içeren `build/`:** junction ya da symlink varsa hedefteki tek dosya silinmez, bağlantı da hedefi de yerinde kalır. Test: Görev 4.
4. **Hedefin içindeki sır:** `.env` ile başlayan her ad (`.env.local`, `.env.production`) ve imza dosyaları `build/` içinde olsa bile o hedeften hiçbir şey silinmez. Test: Görev 4.
5. **Telefon kararı bozulmamalı:** başka adresten gelen karar `200`; aynı bilgisayardan gelen `403`, iş kapıda kalır, olay yazılmaz. Test: Görev 5, Görev 6.

---

### Task 1: Deneme (ürün kodu yok)

**Files:**
- Create: `bridge/spike/F0.md` (bulgular); gerekirse `bridge/spike/Runner/` altına deneme kipleri

Makinede altı soruya yanıt aranır. Her yanıt `F0.md`'ye komut, beklenen, gözlenen biçiminde yazılır.

- [ ] **Step 1: İzin listesiyle giriş.** Ortam tamamen boşaltılıp yalnız Görev 2'deki liste verilerek `claude -p --output-format stream-json --verbose` yalıtım bayraklarıyla koşulur. Beklenen: çıkış 0, `apiKeySource: "none"`. Eksik değişken yüzünden düşerse hangi adın gerektiği bulunur ve yazılır.
- [ ] **Step 2: Araçlar.** Aynı ortamla `git --version`, `dart --version`, `flutter --version` ve mevcut bir deneme projesinde `flutter pub get`, `flutter test`. Beklenen: hepsi çıkış 0. Eksik ad varsa yazılır.
- [ ] **Step 3: Kendini job'a alma.** Küçük bir konsol kendini `KILL_ON_JOB_CLOSE` job'ına atar, `cmd /c ping -n 60 127.0.0.1` başlatır, ardından o çocuğu ikinci bir job'a da atar (iç içe job). Konsol `Stop-Process -Force` ile öldürülür. Beklenen: iç içe atama başarılı; 5 saniye içinde `ping` ve `cmd` süreci kalmaz.
- [ ] **Step 4: Hook kapatma.** Deneme deposunda `.git/hooks/post-checkout` ve `post-commit` bir kanarya dosyası yazar. `git -c core.hooksPath=NUL switch -c x` ve `git -c core.hooksPath=NUL commit --allow-empty -m x`. Beklenen: kanarya dosyası oluşmaz.
- [ ] **Step 5: Bağlantı adresleri.** Geçici bir uç `Connection.RemoteIpAddress` ile `LocalIpAddress` eşit mi diye yazar. Üç istek: bilgisayardan `127.0.0.1`'e, bilgisayardan kendi Tailscale adresine, telefondan. Beklenen: ilk ikisinde eşit, telefonda farklı. Adresler rapora yazılmaz, yalnız "eşit / farklı".
- [ ] **Step 6: Ayar ve hook doğrulaması (yalnız kayıt).** `claude --help` çıktısında ek ayar dosyası bayrağı varsa: yalıtım bayraklarıyla birlikte verilen `permissions.deny` kuralı ve bir `PreToolUse` hook'u çalışıyor mu. Sonuç yazılır; bu planda ürün koduna girmez.
- [ ] **Step 7: Kalan yok sayılanlar.** `ProjectsRoot` altındaki bir projede `git ls-files --others --ignored --exclude-standard --directory`. Yalnız yol kalıpları yazılır (içerik değil). Görev 4'teki listede olmayan kalıp "Mimara sorular"a girer.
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
    /// extra içinde ANTHROPIC_*, CLAUDE_CODE_*, CLAUDECODE ya da Bridge__* varsa ArgumentException.
    public static void Apply(IDictionary<string, string?> target, IReadOnlyDictionary<string, string?> parent,
        IReadOnlyDictionary<string, string>? extra = null);
    public static IReadOnlyDictionary<string, string?> Current();   // sürecin o anki ortamı
}
```

`Allowed`: `SystemRoot, SystemDrive, windir, ComSpec, PATHEXT, PATH, TEMP, TMP, USERPROFILE, HOMEDRIVE, HOMEPATH, HOME, USERNAME, USERDOMAIN, APPDATA, LOCALAPPDATA, ProgramData, ProgramFiles, ProgramFiles(x86), ProgramW6432, CommonProgramFiles, CommonProgramFiles(x86), CommonProgramW6432, PROCESSOR_ARCHITECTURE, NUMBER_OF_PROCESSORS, OS, LANG, JAVA_HOME, ANDROID_HOME, ANDROID_SDK_ROOT, FLUTTER_ROOT, PUB_CACHE, PUB_HOSTED_URL, FLUTTER_STORAGE_BASE_URL, GRADLE_USER_HOME, DOTNET_ROOT, NUGET_PACKAGES, CHROME_EXECUTABLE`, artı Görev 1'in bulduğu adlar (rapora yazılarak).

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

Ek testler: `bridge__token` ve `BRIDGE__TOKEN` adları da geçmez; `extra` içindeki `GIT_TERMINAL_PROMPT=0` geçer; `extra` içinde `Bridge__Token`, `ANTHROPIC_API_KEY`, `claudecode` her biri `ArgumentException`. Süreç düzeyi: test sürecinde `CANARY_PROC=CANARY-PROC-5555` ayarlanır (finally'de kaldırılır), `ProcessCommandRunner` ile `cmd /c set` koşulur, çıktıda `CANARY-` geçmez ve `PATH=` geçer. `GitCliClient` için ayrı kanarya testi yazılmaz; mevcut kimlik ve commit testleri yeni ortamla yeşil kalmalıdır.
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
                                  // başarısızsa Win32Exception; ikinci çağrı ve Windows dışı etkisiz
// BridgeOptions:
public bool ContainSelf { get; set; } = true;   // Bridge__ContainSelf
```

Koşucular (`ClaudeCliRunner`, `ProcessCommandRunner`) testte sahte job verilebilsin diye `IProcessJob` alan `internal` bir kurucu kazanır. `Add` istisna atarsa koşucu süreç ağacını öldürür ve `ProcessContainmentException(ContainmentFailedMessage)` atar; uyarı yazıp devam etmez. `JobWorker` bu istisnayı mevcut yollarıyla işe yazar (`RunAgentAsync` "Koşu başlatılamadı: …", doğrulamada "İş işlenemedi: …"); `JobWorker` değişmez.

`Program.cs`: ayar doğrulamasından hemen sonra `ContainSelf` açıksa `ChildProcessJob.EnterSelf()`; hata ayar hatasıyla aynı biçimde yazılır ve servis açılmaz. `BridgeFactory` `ContainSelf=false` verir (test sürecini job'a almamak için).

`GitCliClient.FixedConfig` sonuna: `-c core.hooksPath=<NUL | /dev/null>` (Windows'ta `NUL`) ve `-c credential.helper=`.

- [ ] **Step 1: Başarısız testler.** (a) Sahte `IProcessJob` `Add`'de `Win32Exception` atar; `ProcessCommandRunner` ile `cmd /c ping -n 30 127.0.0.1`: `ProcessContainmentException` beklenir ve 5 saniye içinde o `ping` süreci kalmaz. `ClaudeCliRunner` için (`ClaudePath` olarak `cmd` verilerek) yalnız aynı istisna beklenir. (b) Gerçek depoda `.git/hooks/post-checkout`, `post-commit`, `post-merge` betikleri `HOOK-RAN` dosyası yazar; `CommitAllAsync`, `CreateBranchAsync`, `CheckoutAsync`, `MergeNoFfAsync` sonrası `HOOK-RAN` yoktur. (c) `BridgeOptions.ContainSelf` varsayılanı `true`, `Bridge__ContainSelf=false` ile `false`.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil. `EnterSelf` test sürecinde çağrılmaz; kanıtı Görev 1 ve Görev 6'dır.
- [ ] **Step 5:** Commit `fix(bridge): fail-closed process containment, git hooks off`, rapor, push.

---

### Task 4: `git clean` yerine SafeCleaner ve yerel exclude (SEC-002)

**Files:**
- Create: `Application/IWorkspaceCleaner.cs`, `Infrastructure/SafeCleaner.cs`, `tests/.../Support/FakeWorkspaceCleaner.cs`
- Modify: `Application/IGitClient.cs:32-33`, `Infrastructure/GitCliClient.cs:67`, `Application/JobWorker.cs:13-23, 202, 229-234`, `Program.cs`, `tests/.../Support/FakeGitClient.cs`
- Test: `Infrastructure/SafeCleanerTests.cs`, `GitCliClientTests.cs`, `Application/JobWorkerFeatureLoopTests.cs`

**Interfaces (Produces):**

```csharp
public sealed record CleanSkip(string Target, string Reason);
public sealed record CleanReport(IReadOnlyList<string> Deleted, IReadOnlyList<CleanSkip> Skipped);
public interface IWorkspaceCleaner { CleanReport CleanBuildArtifacts(string projectDir); }

public sealed class SafeCleaner : IWorkspaceCleaner
{
    public static readonly IReadOnlyList<(string Target, string Marker)> Targets =
        [("build", "pubspec.yaml"), (".dart_tool", "pubspec.yaml")];
    public static bool IsProtectedName(string fileName);
}

// IGitClient: CleanIgnoredAsync kalkar. Yerine:
Task EnsureLocalExcludesAsync(string dir, CancellationToken ct);   // .git/info/exclude içinde yönetilen blok
```

`SafeCleaner` iki aşamalıdır; imza ve testler algoritmayı belirlemediği için sırası burada sabittir:

1. `projectDir` tam yola çevrilir; kendisi bağlantıysa (reparse point) hiçbir şey yapılmaz. Hedef yalnız işaret dosyası (`Marker`) proje kökünde varsa ele alınır; hedef yoksa sessizce geçilir; hedef bağlantıysa atlanır.
2. **Ön tarama:** hedefin içi, bağlantılara girmeden, klasör klasör dolaşılır ve silinecekler listelenir. İçeride herhangi bir bağlantı ya da `IsProtectedName` olan bir ad varsa hedef atlanır ve **hedeften hiçbir şey silinmez**. Neden metni göreli yolu taşır: `bağlantı: build/x` ya da `korumalı dosya: build/.env.production`.
3. **Uygulama:** yalnız listedekiler, önce dosyalar sonra klasörler (derinden yukarı), tek tek silinir. Her silmeden önce girdinin öznitelikleri yeniden okunur; bağlantıya dönüşmüşse durulur ve `değişti: <yol>` nedeniyle atlanır. Salt okunur öznitelik kaldırılır. Listede olmayan yeni bir girdi yüzünden klasör boşalmadıysa klasör bırakılır ve `değişti: yeni dosya` yazılır. Özyinelemeli silme çağrısı (`Directory.Delete(path, true)`) kullanılmaz.

`IsProtectedName` (harf duyarsız): adı `.env` ile başlayan her şey (`.env.example` hariç); `key.properties`; uzantısı `.jks`, `.keystore`, `.p12`, `.pfx`, `.pem`, `.key`, `.p8`, `.mobileprovision`, `.db`, `.sqlite`, `.sqlite3` olanlar.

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
**/*.p8
**/*.mobileprovision
**/android/local.properties
**/android/.gradle/
**/android/gradlew
**/android/gradlew.bat
**/android/gradle/wrapper/gradle-wrapper.jar
**/ios/Flutter/Generated.xcconfig
**/ios/Flutter/flutter_export_environment.sh
**/ephemeral/
.flutter-plugins
.flutter-plugins-dependencies
# founder-os:end
```

Neden: `git clean` kalkınca imza ve `.env` dosyaları yerinde kalır; `main`'den açılan yeni dalda bunlar izlenmeyen dosya olur ve `git add -A` onları commit'lerdi. Blok, bu kalıpları her dalda yok saydırır.

`JobWorker`: kurucuya `IWorkspaceCleaner cleaner` eklenir. `RunStageAsync` başında, temizlik denetiminden (`:202`) önce `await git.EnsureLocalExcludesAsync(workDir, None)`. `:229-234`'teki `CleanIgnoredAsync` çağrısı `cleaner.CleanBuildArtifacts(workDir)` olur; her `Skipped` için `PublishAsync(job.Id, EventType.Message, $"Temizlik atlandı ({skip.Target}): {skip.Reason}")`. Atlanan temizlik işi düşürmez.

- [ ] **Step 1: Başarısız testler.** `SafeCleanerTests` (geçici klasör, kökte `pubspec.yaml`):

| Kurulum | Beklenen |
|---|---|
| `build/a/b.txt`, `.dart_tool/c.bin`, `lib/m.dart`, `.env`, `android/key.properties` | `Deleted == ["build", ".dart_tool"]`; `lib/m.dart`, `.env`, `android/key.properties` yerinde |
| `pubspec.yaml` yok, `build/a.txt` var | `Deleted` boş; `build/a.txt` yerinde |
| `build/x.txt` ve `build/link` (dışarıdaki `kanarya/` klasörüne `mklink /J`) | `Skipped` tek kayıt, neden `bağlantı: build/link`; `build/x.txt`, bağlantı ve `kanarya/k.txt` yerinde |
| `build` kendisi dışarıya junction | `Skipped`; dışarıdaki dosya yerinde |
| `build/x.txt` ve sırasıyla `build/.env.production`, `build/s/app.jks`, `build/key.properties`, `build/v.db` | Her birinde `Skipped`, neden `korumalı dosya: <göreli yol>`; `build/x.txt` yerinde |
| `build/ro.txt` salt okunur | Silinir |
| `IsProtectedName` | `.env`, `.ENV.local`, `release.keystore`, `a.JKS`, `key.properties`, `x.sqlite3` → true; `.env.example`, `notes.txt`, `environment.dart` → false |

Dosya symlink'i (`File.CreateSymbolicLink`) yalnız oluşturulabildiği makinede sınanır; junction testi her makinede zorunludur. `GitCliClientTests`: `EnsureLocalExcludesAsync` iki kez çağrılınca dosyada tek blok vardır ve önceden yazılmış `ozel.txt` satırı durur; ardından `.env.local`, `android/key.properties`, `a/b/x.jks` oluşturulur: `IsCleanAsync` true, `CommitAllAsync` false. Kaynak taraması: `bridge/src` altındaki hiçbir `.cs` dosyası `"clean"` dizgisini içermez. `JobWorkerFeatureLoopTests`: işin ilk geliştirmesinde `FakeWorkspaceCleaner` bir kez çağrılır; `Skipped` dönerse `Temizlik atlandı` içeren olay yazılır ve iş sürer.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. `Clean_ignored_removes_ignored_files_only` testi kaldırılır (Global Constraints).
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `fix(bridge): replace git clean with allowlisted cleaner and local excludes`, rapor, push.

---

### Task 5: Aynı bilgisayardan gelen karar isteği reddedilir (N1, ara önlem)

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

`DecideAsync` ilk iş olarak: `AllowLocalDecisions` kapalıyken `LocalRequest.IsLocal(...)` true ise `403 {"error": LocalDecisionRejected}` döner; depoya dokunmaz. `BridgeFactory` mevcut testler için `AllowLocalDecisions=true` verir ve isteğe bağlı `RemoteIp` / `LocalIp` değerlerini bir `IStartupFilter` ile `HttpContext.Connection`'a yazar. Bu bir ara önlemdir: gerçek çözüm F0-2 (ayrı kullanıcı) ve F0-4'tür (imzalı onay); README'ye böyle yazılır.

- [ ] **Step 1: Başarısız testler.** `IsLocal` tablosu: `(null, 10.0.0.1)` → true; `(127.0.0.1, 127.0.0.1)` → true; `(::1, ::1)` → true; `(100.64.0.5, 100.64.0.5)` → true; `(::ffff:100.64.0.5, 100.64.0.5)` → true; `(100.64.0.9, 100.64.0.5)` → false. Uç: `AllowLocalDecisions=false`, adres verilmemiş → kapıdaki işe `approve` `403`, iş `waitingGate` kalır, olay sayısı değişmez. `AllowLocalDecisions=false`, `RemoteIp=100.64.0.9`, `LocalIp=100.64.0.5` → `200`, iş `approved`. `AllowLocalDecisions=true`, adres yok → `200`.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. Görev 1 Step 5 "eşit / farklı" beklentisini doğrulamadıysa dur ve rapora yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): reject gate decisions from the same machine`, rapor, push.

---

### Task 6: Gerçek koşu ve kabul

**Files:**
- Modify: `bridge/README.md` (yeni ayarlar, kalkan `git clean`, karar notu), rapor

- [ ] **Step 1:** Köprü kendi penceresinde başlatılır; o pencerede `CANARY_RUN=CANARY-RUN-55aa` ayarlıdır. Küçük bir proje telefondan açılır ve ilk iş birleşene dek yürütülür. Beklenen: K5 koşusundaki gibi biter.
- [ ] **Step 2:** İkinci işin geliştirmesi sürerken köprü `Stop-Process -Force` ile öldürülür. Beklenen: 5 saniye içinde o koşunun `claude`, `dart`, `flutter` süreçlerinden hiçbiri kalmaz. Köprü yeniden başlatılır: iş "Köprü yeniden başladı" ile `failed`, `retry` çalışır.
- [ ] **Step 3:** Üçüncü işten önce proje klasörüne sentetik `.env` ve `android/key.properties` konur. Beklenen: iş bittikten sonra ikisi de yerinde, `git status` temiz, `git ls-files` ikisini listelemez.
- [ ] **Step 4:** Koşunun olaylarında ve `cikti/` altında `CANARY-` aranır. Beklenen: 0 eşleşme.
- [ ] **Step 5:** Bilgisayardan `curl.exe` ile bir kapıya `approve` gönderilir: `403`. Aynı karar telefondan verilir: `200`.
- [ ] **Step 6:** README ve rapor güncellenir; commit `docs(bridge): f0-1 run`, push. Rapor "Bitti — İlyas'ın kabulünü bekliyor".

---

## Code'a verilecek komut

> `docs/superpowers/plans/2026-11-26-f0-1-kopru-sertlestirme.md` planını uygula. Önce kök `AGENTS.md`, `bridge/AGENTS.md` ve planın Spec satırındaki iki belgeyi oku. Görev 1 bir denemedir; dur kuralına uy ve sonucu raporda bildir.
