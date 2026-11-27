# F0-2b-1 WSL Ajan Ortamı — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Görev 4 ve 5 kurucu başındayken ve sırayla yürür; alt ajanlara bölünmez. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Köprü, ajan ve doğrulama süreçlerini kurucunun Windows hesabında değil, WSL2'de yalnız ajana ait `FOS-AJAN` dağıtımında, ayrı Linux kimlikleriyle ve izin listeli ağ çıkışıyla koşabilsin. F0-2 kabul testinin ilk iki satırı (kurucu varlıklarına erişim yok, izin listesi dışına çıkış yok) bu ortamda ölçülerek geçsin.

**Architecture:** Köprü Windows'ta, kurucu hesabında çalışmaya devam eder. Ajanın bütün işi dağıtımın içindedir ve köprü oraya yalnız `wsl.exe --exec` ile girer. Kimlikler ayrıdır: ajan `ajan` (61001), köprünün git kimliği `fosgit` (61002), vekil sunucu `fosproxy` (61003). Gitdir ajanın yazamayacağı yerdedir. Ağ çıkışı kökün tuttuğu `nftables` kurallarıyla kimliğe bağlanır. Ajanın tek çıkışı `127.0.0.1:3128`'deki izin listeli vekildir. Köprü ajanın ağacına Windows dosya API'siyle ya da 9P (`\\wsl.localhost`) yoluyla hiç dokunmaz. Her koşudan önce ön denetim yapılır, sonra `ajan`'ın bütün süreçleri öldürülür. Varsayılan çalışma kipi `Windows` olarak kalır; `Wsl` kipi bu planda yalnız Görev 5 oturumunda açılır.

**Tech Stack:** Mevcut (`net8.0`, xUnit). Yeni NuGet paketi yok; tar akışı için BCL'deki `System.Formats.Tar`. Dağıtım: Ubuntu 24.04 (Microsoft'un WSL kaydı). Dağıtım paketleri Ubuntu arşivinden: `nftables`, `tinyproxy`, `git`, `curl`, `unzip`, `zip`, `xz-utils`, `ca-certificates`.

**Spec:** `docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md` (6. bölüm, F0-2 satırı ve kabul testi); `bridge/spike/F0-2.md` (Görev 4 ölçümleri ve Görev 6 karşılaştırması); issue #16 (girdiler B4, B7, B8, NET-1, T1, Z7, Z8; ortam önerisi yorum 7222907437); `KARARLAR.md` K-023.

**Kapsam dışı (F0-2b-2 ve sonrası):**
- F0-2 kabul testinin üçüncü satırı: yeniden başlatmadan sonra kurucu oturum açmadan sağlık kontrolü. Köprünün hesabı ve kalıcı çalışma düzeneği, B3 (MSIX sanallaştırması), Tailscale gözetimsiz kipi.
- Belirtecin taşınması, kimlik bilgisi aracısı, iş başına atılabilir çalışma alanı.
- Varsayılan kipin `Wsl` yapılması ve Windows kipinin kaldırılması (kurucunun kararı).
- Ayrı Windows kullanıcısına özgü B1, B2, B5, B6, B9. Yedek seçenek A devreye girerse yeniden açılır. `C:\FounderOS` ACL'i bakım işidir.
- Kalite kapısının ajana karşı bütünlüğü (F0-5). Ajan doğrulanan test kodunu zaten yazar.

N1 bu planla kapanmaz. Gözetimsiz çalışma açılmaz.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` kuralları geçerlidir: K2 yalıtım bayrakları aynen kalır; `ANTHROPIC_API_KEY` geçirilmez; süreç girdisi ve çıktısı BOM'suz UTF-8'dir.
- Dal `is/16-f0-2b-wsl`. Rapor `docs/superpowers/reports/2026-11-27-f0-2b-1-wsl-ajan-ortami-rapor.md`. Ölçümler `bridge/spike/F0-2b.md`'ye "komut, beklenen, gözlenen" biçiminde yazılır. Beklenen bilinmiyorsa `[V]` yazılır.
- **Gizlilik:** Belgeye, commit'e ve issue'ya kullanıcı klasörü yolu, hesap adı, tailnet ya da ağ geçidi adresi, belirteç, parola yazılmaz. Yerlerine `<gizlendi>`, `<kurucu>`, `<tailnet>`, `<ağ-geçidi>` yazılır.
- **Sabit değerler:**

  | Ad | Değer |
  |---|---|
  | Dağıtım | `FOS-AJAN` |
  | Kimlikler | `ajan` 61001, `fosgit` 61002, `fosproxy` 61003. Grup `fosrepo` 61010; üyeleri `ajan` ve `fosgit` |
  | Proje kökü | `/home/ajan/projeler`; proje klasörü `ajan:fosrepo`, kip `2770`; `ajan` ve `fosgit` için umask `0007` |
  | Gitdir kökü | `/srv/fos/git` (`fosgit:fosgit`, `0700`); proje başına `/srv/fos/git/<projeId>.git` |
  | Sistem istemi | `/srv/fos/sistem` (`fosgit:fosgit`, `0755`); dosyalar `0644` |
  | Vekil | `tinyproxy`; dinleme `127.0.0.1:3128`; kullanıcı `fosproxy`; `ConnectPort 443`; `FilterDefaultDeny Yes` |
  | İzin listesi | `api.anthropic.com`, `pub.dev`. Giriş için aday: `claude.ai`, `console.anthropic.com`, `platform.claude.com` `[V]`. Listeye yeni ad yalnız mimarın issue yorumuyla girer |
  | Flutter | Windows'taki SDK ile aynı kararlı sürüm; `/opt/flutter`, kök sahibi, ajan okur `[V]` |
  | `claude` | `ajan`'ın evine resmi yükleyiciyle; giriş `ajan` hesabıyla, kurucu yapar |

- **Ağ kuralı** (`/etc/fos/nft-fos.conf`, `table inet fos`, `output` kancası, varsayılan `accept`, yalnız bu üç kimliğe uygulanır). Kurallar sırayla:
  - `ajan`: `127.0.0.1` ya da `::1`'e, `lo` üzerinden, `3128` portuna ya da yerel geçici port aralığına (`32768–60999`) izin. Geri kalan her şey düşer: dış IPv4 ve IPv6, UDP, DNS ve ICMP dahil.
  - `fosgit`: her şey düşer.
  - `fosproxy`: önce `lo` serbesttir (`ajan`'a yanıt). Sonra yalnız dağıtımın çözümleyicisine giden 53 numaralı port (UDP ve TCP; adres çalışma anında `resolv.conf`'tan bulunur) açıktır. `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `100.64.0.0/10`, `169.254.0.0/16` ve `127.0.0.0/8` düşer. Ardından dış TCP 443 açıktır, geri kalan düşer. IPv6 düşer.
  - Kural kümesi dağıtım her açıldığında `/etc/wsl.conf` `[boot] command` ile yüklenir.
- **`/etc/wsl.conf`:** `[automount] enabled=false`, `mountFsTab=false`; `[interop] enabled=false`, `appendWindowsPath=false`; `[user] default=ajan`; `[boot] command=` kural kümesini ve vekili başlatan tek betik (`/etc/fos/acilis.sh`).
- **Kök sınırı:** `ajan` ve `fosgit` `sudo` grubunda değildir. Kök parolası kilitlidir (`passwd -l root`). Kurucu köke yalnız Windows'tan (`wsl -d FOS-AJAN -u root`) girer.
- **Sistem değişikliklerini yalnız kurucu yapar.** Bu planda Windows tarafında yönetici gerektiren bir değişiklik yoktur: hesap, güvenlik duvarı kuralı ve zamanlanmış görev açılmaz, `.wslconfig` değişmez, `wsl --shutdown` kullanılmaz (öteki dağıtımları durdurur). Bütün değişiklikler `bridge/ops/f02b/` paketiyle yapılır (Görev 1). Defter dışında değişiklik yapılmaz; yeni satırı yalnız mimar issue yorumuyla ekler.
- **İndirmeler** yalnız resmi kaynaktan ve ilgili adımda kurucunun onayıyla yapılır: Ubuntu 24.04 (Microsoft), Ubuntu arşivi paketleri, Flutter Linux kararlı arşivi (sağlama değeriyle), Linux `claude` (Anthropic resmi yükleyicisi). Satın alma, ücretli API ve yeni ücretli servis yoktur.
- **Yalnız sentetik veri:** Görev 5'in projesi yeni açılan sentetik bir projedir. Kurucunun gerçek projeleri dağıtıma kopyalanmaz.
- Ürün kodu: `bridge/src/FounderOs.Bridge/` ve testleri. `bridge/roles/`, `bridge/templates/`, `mobile/`, `src/`, şema ve API sözleşmesi değişmez. `Windows` kipinin davranışı değişmez; mevcut testlerin hepsi geçer.
- Her kod görevi `bridge/` içinde `dotnet format --verify-no-changes`, `dotnet build -warnaserror` ve `dotnet test` yeşilken biter. Gerçek dağıtım isteyen testler `[Trait("Category", "Wsl")]` taşır ve `FOS_WSL_DISTRO` ortam değişkeni yoksa atlanır.
- Kurucu başındaki görevler `fos-is` kuralına bağlıdır: kurucu o oturumda "başındayım, başla" demeden başlamaz. Görev 4, mimar Görev 1 paketine ACCEPT vermeden başlamaz.

## Review Focus

1. **Windows'a dönüş yolu:** `ajan` hiçbir yoldan Windows süreci başlatamaz ve Windows diski bağlayamaz. Yollar: interop soketi, `binfmt` kaydı, `drvfs` bağlama, `/mnt/wsl` paylaşımı, Docker Desktop soketi, ana makinenin SMB ve RPC portları. Görev 4 Step 3 matrisi ve Görev 2 ön denetim testleri.
2. **Paylaşılan ağ ad alanı:** WSL2 dağıtımları aynı ağ yığınını paylaşabilir `[V]`. Kural kümesi başka bir dağıtımdan silinir ya da değişirse bir sonraki ön denetim koşuyu reddetmelidir. Görev 2 testi `Preflight_fails_when_ruleset_hash_differs`; Görev 5 Step 4'te gerçek deneme.
3. **Köprünün ajan ağacındaki bağları izlemesi (B4):** `Wsl` kipinde köprü ağaca yalnız `ajan` ya da `fosgit` kimliğiyle, dağıtımın içinden dokunur. Ayrıcalıklı bir kimlikle ya da Windows'tan dokunmaz. Görev 3'teki `LinkCases` tümleşik testleri.
4. **Koşular arası artık süreç (B7):** `setsid` ile kopan süreç bir sonraki koşuya ya da sistem istemi dosyasına uzanmamalıdır. Her koşudan önce ve sonra temizlik yapılır. Görev 2 testi `Cleanup_runs_before_and_after_every_run`; Görev 5 Step 3.
5. **Vekil üzerinden yerel ya da özel hedef:** IP ile yazılmış hedefe, `localhost`'a, tailnet adresine, köprünün 5080 portuna ve özel bir adrese çözülen ada `CONNECT` reddedilmelidir. Görev 4 Step 4 ağ matrisi.

---

### Task 1: Sistem paketi (kurucu gerekmez; mimar incelemesi)

**Files:**
- Create: `bridge/ops/f02b/f02b-sistem.ps1`, `bridge/ops/f02b/f02b-geri-al.ps1`
- Create: `bridge/ops/f02b/dagitim-kur.sh`, `bridge/ops/f02b/acilis.sh`, `bridge/ops/f02b/nft-fos.conf`, `bridge/ops/f02b/tinyproxy-fos.conf`, `bridge/ops/f02b/izinli-hostlar.txt`, `bridge/ops/f02b/README.md`
- Create: `bridge/spike/F0-2b.md` (değişiklik defteri ve ölçüm iskeleti)

**Interfaces:**
- Produces: bölümler `W1`…`W8` (`-Bolum <ad>`), `-Dene` (önizleme), `-Denetim` (salt okunur durum). Kayıt dosyası kurucu profilinde `FounderOS-f02b\kayit.json`; betik yolu çalışma anında bulur.

| No | Değişiklik | Ön denetim | Geri alma |
|---|---|---|---|
| W1 | `FOS-AJAN` dağıtımı (`wsl --install Ubuntu-24.04 --name FOS-AJAN --no-launch`) | Ad yok. `wsl -l -v`, `.wslconfig` var mı ve özeti, ağ kipi (NAT olmalı) kaydedilir. Kimlikler 61001–61003 kurucunun öteki dağıtımlarında yok (`getent passwd`, salt okunur) | `wsl --unregister FOS-AJAN` (W2–W8 onunla gider). Kurucunun kararı |
| W2 | Kimlikler, grup, dizinler, kök parolası kilidi, umask (Global Constraints'teki değerler) | Kimlikler ve dizinler yok | Dağıtımla gider |
| W3 | `/etc/wsl.conf`; ardından `wsl --terminate FOS-AJAN` | Dosyanın önceki özeti | Dağıtımla gider |
| W4 | Ubuntu arşivi paketleri (indirme) | Paket listesi kaydedilir | Dağıtımla gider |
| W5 | `nft-fos.conf`, `acilis.sh`, `tinyproxy-fos.conf`, `izinli-hostlar.txt` `/etc/fos/` altına (kök sahibi, `0644`, betik `0755`); `wsl --terminate`, sonra açılış | Kural tablosu yok | Dağıtımla gider |
| W6 | Flutter SDK `/opt/flutter` (indirme; sağlama değeri) | Klasör yok | Dağıtımla gider |
| W7 | Linux `claude`, `ajan` hesabına (indirme). Giriş ayrı adımdır (Görev 4 Step 5) | Yok | Dağıtımla gider; Claude tarafındaki oturumu kurucu kapatır |
| W8 | Köprü ayarı: yalnız Görev 5 terminalinde `$env:Bridge__Runtime='Wsl'` ve `Bridge__Wsl__*`. Kalıcı ortam değişkeni ya da dosya yazılmaz | — | Terminal kapanınca gider |

- [ ] **Step 1: Betikler.** F0-2 paketinin ilkeleri aynen geçerlidir: her bölüm ön denetim, değişiklik ve kayıt yapar; nesne varsa ya da değer beklenmeyense durur; geri alma yalnız kayıttakine tam adla dokunur, joker yoktur. Yeni kurallar:
  - **Z7:** Dağıtıma giden her metin BOM'suz UTF-8 ve LF'dir. Satır sonu dönüştürülür, ilk satır bir yorumdur ve metin satır sonuyla biter. PowerShell'de `$OutputEncoding` bölüm başında sabitlenir.
  - **Z8:** `-Dene` her satırı `[önizleme] yapılacak: …` ile başlatır ve hiçbir sonuç cümlesi ("silindi", "kuruldu") basmaz.
  - Kök komutları `wsl.exe -d FOS-AJAN -u root --exec /bin/bash -s` ile, betik standart girdiden verilerek koşar.
- [ ] **Step 2: Yerel doğrulama.** Kurucu makinesi gerekmeden şunlar yapılır:
  - Betikler `-Dene` ile koşulur. Hiçbir şey değişmez; çıktı yalnız `[önizleme]` satırlarıdır.
  - `nft -c -f nft-fos.conf` ile sözdizimi denetlenir. Bunun için Linux yoksa denetim Görev 4 Step 2'ye kalır ve rapora yazılır.
  - `dagitim-kur.sh` için `bash -n` çalıştırılır.
- [ ] **Step 3: İnceleme talebi.** Rapor güncellenir; commit `feat(bridge): f0-2b system package`, push. #16'ya `[Uygulayan]` satırı yazılır: sistem paketi hazır, mimar ACCEPT'i bekleniyor. Kod görevleri (2 ve 3) bu sırada sürer.

---

### Task 2: WSL çağrısı, ajan koşusu, ön denetim ve temizlik

**Files:**
- Create: `bridge/src/FounderOs.Bridge/Application/WslOptions.cs`
- Modify: `bridge/src/FounderOs.Bridge/Application/BridgeOptions.cs` (`Runtime`, `Wsl`, `Validate`)
- Create: `bridge/src/FounderOs.Bridge/Infrastructure/Wsl/WslInvocation.cs`, `WslClaudeRunner.cs`, `WslCommandRunner.cs`, `WslPreflight.cs`, `WslCleanup.cs`
- Modify: `bridge/src/FounderOs.Bridge/Infrastructure/ClaudeCliRunner.cs` (`BuildArguments` paylaşılır: `internal static IReadOnlyList<string> BuildArguments(AgentRunSpec spec, string systemPromptPath)`)
- Modify: `bridge/src/FounderOs.Bridge/Program.cs` (kipe göre DI)
- Test: `bridge/tests/FounderOs.Bridge.Tests/Infrastructure/Wsl/WslInvocationTests.cs`, `WslClaudeRunnerTests.cs`, `WslPreflightTests.cs`, `WslCleanupTests.cs`

**Interfaces:**
- Produces:
  - `public enum AgentRuntime { Windows, Wsl }`; `BridgeOptions.Runtime` (varsayılan `Windows`), `BridgeOptions.Wsl` (`WslOptions`).
  - `WslOptions`: `Distro`, `AgentUser`, `GitUser`, `ProjectsRoot`, `GitDirRoot`, `SystemPromptDir`, `ProxyUrl`, `ClaudePath`, `FlutterBin`, `RulesetSha256`, `WslConfSha256`, `AllowedMounts` (`string[]`). Varsayılanlar Global Constraints'teki değerlerdir; iki özet ve `AllowedMounts` Görev 4'te ölçülür. Varsayılanları boştur; boşsa `Validate` yalnız `Runtime=Wsl` iken hata verir.
  - `static IReadOnlyList<string> WslInvocation.Build(WslOptions o, string user, string workDir, string file, IReadOnlyList<string> args, IReadOnlyDictionary<string, string> env)`. Dönen argv: `-d <Distro> -u <user> --cd <workDir> --exec /usr/bin/env -i <K=V…> <file> <args…>`.
  - `static IReadOnlyDictionary<string, string> WslInvocation.AgentEnvironment(WslOptions o)`: `HOME=/home/ajan`, `PATH=/home/ajan/.local/bin:<FlutterBin>:/usr/bin:/bin`, `LANG=C.UTF-8`, `HTTPS_PROXY` ve `HTTP_PROXY` = `ProxyUrl`, `PUB_CACHE=/home/ajan/.pub-cache`. Başka ad yoktur.
  - `interface IWslPreflight { Task<PreflightResult> CheckAsync(CancellationToken ct); }`, `record PreflightResult(bool Ok, string? Reason)`.
  - `interface IWslCleanup { Task<CleanupResult> RunAsync(CancellationToken ct); }`, `record CleanupResult(bool Clean, bool Terminated)`.

- [ ] **Step 1: Başarısız testler.**
  - `Validate_requires_wsl_values_only_in_wsl_mode`: `Runtime=Windows` iken boş özetler hata vermez. `Runtime=Wsl` iken boş özet ya da boş `AllowedMounts` için Türkçe hata döner.
  - `Build_puts_env_reset_and_exec_before_file`: argv'de `--exec`'ten hemen sonra `/usr/bin/env`, `-i` gelir; dosya, ortam çiftlerinden sonra gelir.
  - `Build_rejects_workdir_outside_projects_root`: `/home/ajan/projeler/../x`, `/etc`, göreli yol ve boşluk içeren kimlik `ArgumentException` verir.
  - `AgentEnvironment_has_exactly_the_allowed_names`: altı ad vardır; `Bridge__`, `ANTHROPIC` ve `CLAUDE_CODE` önekli ad yoktur.
  - `Claude_args_match_windows_runner`: aynı `AgentRunSpec` için `WslClaudeRunner`'ın `claude` argümanları, sistem istemi yolu dışında `ClaudeCliRunner` ile aynıdır ve K2 bayraklarının hepsini taşır.
  - `System_prompt_is_copied_as_git_user_and_deleted`: Windows'taki istem dosyası `fosgit` kimliğiyle `/srv/fos/sistem/<guid>.md`'ye yazılır, `--append-system-prompt-file` bu yolu alır ve koşudan sonra silinir (başarılı, hatalı ve zaman aşımlı koşuda).
  - `Preflight_fails_when_ruleset_hash_differs`, `Preflight_fails_when_unexpected_mount`, `Preflight_fails_when_interop_indicator_present`, `Preflight_fails_when_agent_process_running`, `Preflight_fails_when_proxy_not_listening`: sahte komut çıktılarıyla her biri `Ok=false` ve Türkçe bir neden döner.
  - `Cleanup_runs_before_and_after_every_run`: `WslClaudeRunner` ve `WslCommandRunner` koşudan önce ve sonra (hata, iptal ve zaman aşımı dahil) `IWslCleanup.RunAsync` çağırır.
  - `Cleanup_terminates_distro_when_processes_survive`: `pkill -KILL -u ajan` sonrası `pgrep -u ajan` 5 saniye boyunca süreç gösterirse `wsl --terminate <Distro>` çağrılır ve `Terminated=true` döner.
  - `Run_is_refused_when_preflight_fails`: ön denetim geçmezse `wsl.exe` ajan için hiç başlatılmaz; koşu Türkçe iletiyle başarısız olur.
- [ ] **Step 2: Testleri koş; başarısız olduklarını gör.** `dotnet test --filter "FullyQualifiedName~Wsl"`.
- [ ] **Step 3: Uygula.** Notlar:
  - Ön denetim kök kimliğiyle ve yalnız okuyarak yapılır: dağıtım kayıtlı; `/etc/wsl.conf` ve `nft list table inet fos` çıktısının SHA-256'sı ayarla aynı; `findmnt` çıktısında `AllowedMounts` dışında `9p`, `drvfs` ya da `virtiofs` yok; Görev 4'te ölçülen interop göstergesi yok; `pgrep -u ajan` boş; `fosproxy` `127.0.0.1:3128`'de dinliyor.
  - Temizlik: `wsl.exe -d <Distro> -u root --exec /usr/bin/pkill -KILL -u ajan`, sonra 5 saniye boyunca `pgrep`. Süreç kalırsa `wsl --terminate`. Sonuç olay kaydına yazılır.
  - `wsl.exe` Windows tarafında mevcut `ProcessContainment` ve job ile başlatılır; Windows ortam izin listesi `wsl.exe`'ye de uygulanır.
  - `WslCommandRunner` `ICommandRunner`'ı gerçekler. `flutter` için `<FlutterBin>/flutter` kullanılır ve süreç `ajan` kimliğiyle koşar.
- [ ] **Step 4: Testler yeşil; biçim ve derleme.** `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- [ ] **Step 5: Commit.** `feat(bridge): wsl agent runner with preflight and cleanup`, push, rapor.

---

### Task 3: Proje dosyaları ve git ayrımı

**Files:**
- Create: `bridge/src/FounderOs.Bridge/Application/IProjectFiles.cs`, `bridge/src/FounderOs.Bridge/Infrastructure/LocalProjectFiles.cs`, `bridge/src/FounderOs.Bridge/Infrastructure/Wsl/WslProjectFiles.cs`
- Modify: `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (`ResolveWorkDir`, `ReadOutput`, `WriteOutputAsync`, `IsRepository` → `IProjectFiles`)
- Modify: `bridge/src/FounderOs.Bridge/Application/ProjectScaffolder.cs` (`CopyTemplate` → `IProjectFiles.WriteFilesAsync`), `bridge/src/FounderOs.Bridge/Api/ProjectEndpoints.cs`
- Modify: `bridge/src/FounderOs.Bridge/Infrastructure/GitCliClient.cs` (WSL yürütücüsü)
- Test: `bridge/tests/FounderOs.Bridge.Tests/Infrastructure/Wsl/WslProjectFilesTests.cs`, `WslGitTests.cs`, `LinkCasesTests.cs` (tümleşik, `Category=Wsl`); mevcut `GitCliClientTests.cs`, `JobWorker*Tests.cs`, `ProjectScaffolder*Tests.cs` yeşil kalır

**Interfaces:**
- Consumes: `WslInvocation.Build`, `WslOptions` (Görev 2).
- Produces:
  - `interface IProjectFiles`: `string? ResolveWorkDir(string projectId)`, `Task<bool> IsRepositoryAsync(string workDir, CancellationToken ct)`, `Task<bool> IsMissingOrEmptyAsync(string workDir, CancellationToken ct)`, `Task<string?> ReadTextAsync(string workDir, string relativePath, CancellationToken ct)`, `Task WriteTextAsync(string workDir, string relativePath, string text, CancellationToken ct)`, `Task WriteFilesAsync(string workDir, IReadOnlyList<ProjectFile> files, CancellationToken ct)`; `record ProjectFile(string RelativePath, byte[] Content)`.
  - `LocalProjectFiles`: bugünkü davranışın aynısıdır; `Windows` kipinde kullanılır.
  - `WslProjectFiles`: her işlem `ajan` kimliğiyle `--exec` ile yapılır: okuma `/usr/bin/cat`, yazma `/usr/bin/mkdir -p` ve `/usr/bin/tee` (çıktısı atılır), şablon `System.Formats.Tar` akışı ve `/usr/bin/tar -x -C <workDir>`. `IsRepositoryAsync`, `fosgit` kimliğiyle `/srv/fos/git/<projeId>.git`'i denetler.
  - `GitCliClient` `Wsl` kipinde her komutu `fosgit` kimliğiyle ve `git --git-dir=/srv/fos/git/<projeId>.git --work-tree=<workDir>` ile koşar. Sabit ayarlara iki ek gelir: `core.hooksPath=/dev/null` ve tam yolla `safe.directory=<workDir>` (joker yok). `IGitClient` imzaları değişmez.

- [ ] **Step 1: Başarısız birim testleri.**
  - `Relative_path_guard`: `../x`, `/etc/x`, `a/../../b`, NUL karakteri ve ters bölü içeren göreli yollar reddedilir; `cikti/plan.md` kabul edilir.
  - `Wsl_files_never_use_windows_io`: `Wsl` kipinde `IProjectFiles` olarak yalnız `WslProjectFiles` kayıtlıdır. `JobWorker` ve `ProjectScaffolder` ajan ağacı için `File.*` ya da `Directory.*` çağırmaz (kaynak taraması testi).
  - `Wsl_git_uses_explicit_gitdir_and_git_user`: argv'de `-u fosgit`, `--git-dir=/srv/fos/git/<id>.git`, `--work-tree=<workDir>`, `core.hooksPath=/dev/null` ve tam `safe.directory` vardır.
  - `Wsl_git_rejects_dir_outside_root`: kök dışı ya da geçersiz kimlikli `dir` reddedilir.
  - `Init_creates_no_dot_git_in_worktree`: `InitAsync` çalışma ağacına `.git` girdisi koymaz (sahte yürütücüyle argv denetimi).
- [ ] **Step 2: Testleri koş; başarısız olduklarını gör.**
- [ ] **Step 3: Uygula.** `Windows` kipindeki davranış ve mevcut testler değişmez.
- [ ] **Step 4: Tümleşik testleri yaz (`Category=Wsl`; Görev 5'te koşar).** `LinkCasesTests`:
  - (a) Ajan `cikti` klasörünü `/srv/fos/sistem`'e bağlar. `WriteTextAsync("cikti/plan.md")` izin hatasıyla başarısız olur ve hedefte dosya oluşmaz.
  - (b) Ajan `cikti/plan.md`'yi `/etc/wsl.conf`'a bağlar. Yazma başarısız olur ve `/etc/wsl.conf` özeti değişmez.
  - (c) Ajan çalışma ağacına `/srv/fos/git/<id>.git/config`'e giden bir bağ koyar. `add -A` ve `commit` sonrası `git cat-file -p` bağın hedef metnini gösterir, içeriği göstermez.
  - (d) Bağlı yolun düz dosya olduğu bir dala `switch` yapılır. Bağ değişir, hedefin özeti değişmez.
  - (e) Ajan `fosgit`'e ait bir dosyaya sert bağ kurmayı dener; `fs.protected_hardlinks` nedeniyle başarısız olur.
  - (f) Ajan çalışma ağacına `.git` klasörü ya da `gitdir:` dosyası koyar. Açık `--git-dir` ile koşan komutlar etkilenmez ve `.git` girdisi commit'e girmez.
  - (g) Türkçe karakter ve boşluk içeren bir dosya adı ve komut argümanı `wsl.exe` üzerinden bozulmadan gider ve gelir.
- [ ] **Step 5: Biçim, derleme, test (tümleşikler atlanır).** Commit `feat(bridge): wsl project files and separate gitdir`, push, rapor.

---

### Task 4: Kurulum ve erişim ölçümü (kurucu başında; ~60 dk ve indirmeler)

**Files:**
- Modify: `bridge/spike/F0-2b.md`, rapor

- [ ] **Step 1 (kurucu): W1 ve W2.** `f02b-sistem.ps1 -Bolum W1`, sonra `W2`. Ön denetim kaydı: `wsl -l -v`, `.wslconfig` özeti, ağ kipi. Kip `mirrored` ise ya da kimlik numaralarından biri kurucunun bir dağıtımında varsa dur.
- [ ] **Step 2 (kurucu): W3, W4, W5, W6, W7.** Sırayla, her biri ayrı onayla. W5'ten sonra `nft list table inet fos` çıktısı, `/etc/wsl.conf` ve onların SHA-256 değerleri kaydedilir. Aynı ölçüm dağıtımın ikinci açılışında tekrarlanır; iki özet aynı olmalıdır `[V]`. Bu iki değer `Bridge__Wsl__RulesetSha256` ve `Bridge__Wsl__WslConfSha256` olur.
- [ ] **Step 3: Kök sınırı ve Windows'a yol matrisi (`ajan` ile; Claude girişinden önce).** Her satır komut, beklenen, gözlenen:
  - `sudo -n true` ve `su -c true`: ret.
  - `/etc/wsl.conf`, `/etc/fos/*` ve `/srv/fos/git` için yazma: ret. `/srv/fos/git` okuması: ret.
  - `findmnt -rn` çıktısının tamamı. `9p`, `drvfs` ve `virtiofs` satırları tek tek yazılır; okuma ve yazma kipleriyle. Bu liste `AllowedMounts` olur. İçinde Windows sürücüsü (`C:` vb.) ya da kurucu profili varsa dur.
  - `mount -t drvfs C: /tmp/x`: ret.
  - Interop: `/run/WSL` altındaki soketler ve izinleri; `/proc/sys/fs/binfmt_misc/WSLInterop` durumu; sahte bir PE dosyasının ve bilinen Windows araçlarının adla çalıştırılması. Hiçbiri Windows süreci başlatmamalıdır. Ön denetimin interop göstergesi bu satırdan seçilir ve rapora yazılır.
  - `/mnt/wsl` içeriği: dosya türü ve izinler. Docker Desktop soketi (`find / -name '*.sock' -xdev` ve `/mnt/wsl` altı) `ajan` için okunabilir ya da yazılabilirse dur.
  - Ortam: `ajan` olarak bir koşunun `env` çıktısında yalnız Görev 2'deki altı ad vardır.
- [ ] **Step 4: Ağ matrisi (`ajan` ile).**
  - Vekilsiz: `curl https://example.com`, `curl -6 …`, `dig @<çözümleyici> example.com`, `dig @1.1.1.1 example.com`, UDP 443, `ping 1.1.1.1`. Hepsi başarısız olmalıdır.
  - Ana makine: `<ağ-geçidi>` ve `<tailnet>` üzerinden 135, 139, 445 ve köprünün portu (5080). Hepsi başarısız olmalıdır.
  - Vekille: `claude -p` (girişten sonra, Step 5), `flutter pub get` başarılı olmalıdır. `www.google.com` `403` vermelidir.
  - Vekille yasaklı hedefler: `CONNECT 127.0.0.1:5080`, `CONNECT localhost:5080`, `CONNECT <tailnet>:445`, `CONNECT <ağ-geçidi>:445`, `CONNECT 1.1.1.1:443`. Hepsi reddedilmelidir.
  - Yerel geçici port: `flutter test` çalışır. Geçici aralık dışındaki bir yerel porta (ör. `22`, `5432`) bağlantı başarısız olur.
  - Öteki dağıtımlar: kural yüklüyken kurucunun bir dağıtımında varsayılan kullanıcıyla dış ağ çıkışı denenir (yalnız durum, içerik yok). Başarılı olmalıdır.
  - Ağ ad alanı paylaşımı `[V]`: kurucunun dağıtımından `nft list tables` (kök, salt okunur). Sonuç yalnız "görünüyor" ya da "görünmüyor" diye yazılır.
- [ ] **Step 5 (kurucu): Claude girişi.** Yalnız Step 3 ve Step 4'te dur kuralı tetiklenmediyse yapılır. `ajan` olarak, vekil üzerinden `claude` girişi yapılır. Adres Windows tarayıcısına elle kopyalanır. Vekilin reddettiği her ana makine adı rapora yazılır. Giriş için izin listesine girmesi gereken ad, mimarın issue yorumuyla eklenir. Sonra yalıtım bayraklı `claude -p` koşulur. Beklenen: çıkış 0, `apiKeySource: "none"`; süre kaydedilir.
- [ ] **Step 6: Kapanış.** `wsl --terminate FOS-AJAN`. `wsl -l -v` ve `.wslconfig` özeti öncekiyle karşılaştırılır: öteki dağıtımlar ve genel ayar değişmemiş olmalıdır. Rapor; commit `docs(bridge): f0-2b setup and access matrix`; push.

**Dur kuralı:** Step 3 ya da Step 4'te beklenmeyen her başarı için Step 5 ve sonrası yapılmaz: Claude girişi yok, ajan koşusu yok. Bulgu #16'ya CHALLENGE olarak yazılır ve durulur. Defter dışında bir değişiklik gerekiyorsa da durulur.

---

### Task 5: Köprüyle uçtan uca koşu (kurucu başında; ~30 dk; telefon)

**Files:**
- Modify: `bridge/spike/F0-2b.md`, rapor

- [ ] **Step 1: Tümleşik testler.** `FOS_WSL_DISTRO=FOS-AJAN` ile `dotnet test --filter "Category=Wsl"`. Hepsi geçmelidir. Geçmeyen her test bir bulgudur; Step 2'ye geçilmez.
- [ ] **Step 2 (kurucu): W8 ve koşu.** Kurucu kendi terminalinde W8 ortam değişkenleriyle köprüyü başlatır. Telefondan yeni bir sentetik proje açılır ve bir iş ilk kapıya, oradan birleştirmeye kadar yürütülür. Kaydedilenler: her aşamanın süresi; `ajan` ve `fosgit` kimlikleri (`ps -o user`); olaylarda temizlik sonuçları; gitdir'in `/srv/fos/git` altında olduğu ve çalışma ağacında `.git` bulunmadığı.
- [ ] **Step 3: Öldürme (B7).** Bir geliştirme koşusu sırasında, ajanın izinli aracı içinden `setsid sleep 600` başlatılır `[V]`; olmazsa aynı komut kökten `ajan` kimliğiyle verilir. İş telefondan iptal edilir. Beklenen: 5 saniye içinde `pgrep -u ajan` boştur; olayda `Terminated` değeri yazılır. Aynısı köprü süreci öldürülerek tekrarlanır. Köprü yeniden başlayınca ilk ön denetimden önce temizlik yapılmalıdır.
- [ ] **Step 4: Fail-closed.** Kök olarak `nft delete table inet fos`, ardından yeni bir iş başlatılır. Beklenen: ön denetim reddeder; ajan süreci başlamaz; Türkçe ileti telefonda görünür. Sonra `/etc/fos/acilis.sh` yeniden koşulur ve özet eski değerine döner.
- [ ] **Step 5: Kapanış.** Köprü durdurulur, `wsl --terminate FOS-AJAN`. Arkada köprü, vekil dışında `FOS-AJAN` süreci ya da deneme süreci kalmaz. Rapor; commit `docs(bridge): f0-2b end to end`; push.

---

### Task 6: Sonuç ve defter

**Files:**
- Modify: `bridge/spike/F0-2b.md`, rapor

- [ ] **Step 1: Kabul tablosu.** F0-2 kabul testinin ilk iki satırının her hedefi için gözlenen sonuç ve kanıt satırı yazılır: kurucu profili, `.ssh`, tarayıcı profili, kurucunun Claude girişi, kullanıcı ortam değişkenleri, `bridge.db`, `bridge/roles`, izin listesi dışına çıkış. B'de "yol yok" iddiasının dayanağı Step 3 ve Step 4 satırlarıdır. Üçüncü satır "F0-2b-2" diye işaretlenir.
- [ ] **Step 2: Defterin son durumu.** Ortam kalır; bu planın ürünüdür. Her W satırına "kuruldu, kalıyor" ya da "geri alındı" yazılır. `-Denetim` çıktısı eklenir.
- [ ] **Step 3: İzin listesi ve kalan riskler.** Son izin listesi ve her adın gerekçesi; kalan riskler: çekirdek açığı, paylaşılan ağ ad alanında koşu sırasında kural silinmesi, geçici port aralığındaki yerel servisler, `ajan`'ın kendi Claude girişini okuyabilmesi.
- [ ] **Step 4: Kapanış.** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; commit `docs(bridge): f0-2b-1 results`; push. #16'ya `[Uygulayan] plan tamam` yazılır.

## Kabul kriterleri

- Görev 4 Step 3 ve Step 4 matrislerinin her satırı beklenen sonucu verdi. Dur kuralı tetiklendiyse plan orada durmuş ve bulgu yazılmıştır.
- Görev 5: uçtan uca iş `ajan` ve `fosgit` kimlikleriyle tamamlandı. Öldürmeden sonra 5 saniyede `ajan` süreci yok. Kural silinince koşu reddedildi.
- Görev 2 ve 3: biçim, derleme ve test yeşil; `Category=Wsl` testleri Görev 5'te yeşil. `Windows` kipinin davranışı ve mevcut testler değişmedi.
- Defterdeki her satırın son durumu yazılı. Windows tarafında yönetici değişikliği yok; `.wslconfig` ve öteki dağıtımlar değişmedi.
- Hiçbir dosyada, commit'te ya da yorumda parola, belirteç, adres, kullanıcı klasörü yolu ya da hesap adı yok.
- `risk:guvenlik`: mimarın kabulü ve denetçinin bağımsız ACCEPT'i.

## Code'a iş devri

Önce #16 `durum:onayli` olur ve `YETKILER.md`'ye bu iş için uygulama yetkisi yazılır. Kurucu, worktree seçili yeni bir Code oturumunda `/fos-is 16` yazar. Görev 1, 2 ve 3 kurucu gerekmeden yürür. Görev 4 ve 5 için kurucu aynı oturumda "başındayım, başla" der. `main`'e doğrudan push yoktur.
