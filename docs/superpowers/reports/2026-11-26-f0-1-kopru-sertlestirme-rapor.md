# F0-1 köprü sertleştirme — rapor

Plan: `docs/superpowers/plans/2026-11-26-f0-1-kopru-sertlestirme.md` (r3). Issue #2. Dal: `f0-1/kopru-sertlestirme`.

## Durum
Bitti — R1 tamam; mimarın ikinci denetçi turunu ve İlyas'ın kabulünü bekliyor (düzeltme turu R1: issue #2, denetçinin PR #4 tur 1 incelemesine dayanır). Görev 1-6 tamam; Görev 6'da iki beklenti plandaki biçimiyle değil, aşağıda yazılan biçimiyle karşılandı (mimar kabul etti).

## Kaldığı yer
- Son biten görev: R1-3 (ret regresyonu; SHA issue #2'deki "R1 tamam" yorumunda). Öncesi: R1-2 `9bb6a23`, R1-1 `ff6b7d1`, Görev 1-6 ve son inceleme düzeltmeleri (`9594fdc`).
- Sıradaki görev: yok. Mimarın ikinci denetçi turu; `risk:guvenlik` için denetçi ACCEPT; İlyas'ın kabulü.
- Yarım kalan iş: yok.

## Kapı denetimi (26 Kasım 2026)
- Issue #2 açık, etiket `durum:onayli`, `risk:guvenlik`.
- `git rev-parse origin/main:<plan>` = `b1a39f4555b470baf3e9d8f6d7bd27acae59bafd` (issue ile aynı).
- `728b6d5` `origin/main`'in atası.
- `git diff --quiet 4024ebe origin/main -- bridge/` başarılı.
- Issue'da başka uygulayıcı izi yok; çalışma ağacı temizdi.
- Yetki: `YETKILER.md` Y-004.

## Görev notları

### Görev 1
- Bulgular `bridge/spike/F0.md`, deneme konsolu `bridge/spike/F0Probe/`. Kurucu başındaydı (26 Kasım, bu oturumda "Başındayım, başla").
- Step 1: izin listesiyle `claude -p` yalıtım bayraklarıyla çıkış 0, `apiKeySource: "none"`, `success`. Eksik ad yok; `Allowed` listesine ekleme gerekmiyor.
- Step 2: `git`, `dart`, `flutter` sürüm komutları ve deneme projesinin geçici kopyasında `pub get`, `analyze`, `test` (96 test) çıkış 0. `cmd /c set` çıktısında `CANARY` 0, `PATH=` var.
- Step 3: kendini `KILL_ON_JOB_CLOSE` job'ına alma ve iç içe atama başarılı; `CREATE_BREAKAWAY_FROM_JOB` `ERROR_ACCESS_DENIED` ile reddedildi; `Stop-Process -Force` sonrası 5 sn içinde 6 süreçten (`cmd`, `ping`, `git`, torun `git`, `sh`, torun `ping`) 0 kaldı.
- Step 4: `core.hooksPath=NUL` ile `post-checkout` ve `post-commit` çalışmadı (kontrol koşusunda ikisi de çalışmıştı); `NUL` adlı dosya oluşmadı.
- Step 5: bilgisayardan `127.0.0.1` ve kendi tailnet adresi "eşit", telefondan "farklı". Görev 5'in beklentisi doğrulandı.
- Step 6 (yalnız kayıt): `--safe-mode` ile birlikte `--settings` içindeki `permissions.deny` çalışıyor, `PreToolUse` hook'u çalışmıyor; `--safe-mode` olmadan hook da çalışıyor.
- Step 7: exclude bloğunda olmayan yok sayılan kalıplar "Mimara sorular"da.
- Dur kuralı tetiklenmedi.

### Görev 2
- `Infrastructure/ChildEnvironment.cs`: `Allowed` ve `ExtraAllowed` plandaki listelerle birebir; Görev 1 eksik ad bulmadığı için ekleme yok. Mevcut testler `extra` ile yalnız `GIT_CONFIG_GLOBAL` ve `GIT_CONFIG_NOSYSTEM` veriyor; ikisi listede, ekleme yok.
- `extra` önce doğrulanır (liste dışı ad `ArgumentException`, hedef değişmeden), sonra hedef boşaltılır, ebeveynden yalnız izinli adlar kopyalanır, `extra` en son yazılır.
- Üç çağrı yeri `ChildEnvironment.Apply(psi.Environment, ChildEnvironment.Current())`; `GitCliClient` `GIT_*` değerlerini ve kurucudan gelen sözlüğü `extra` ile verir. `ClaudeCliRunner.SanitizeEnvironment` kaldırıldı; testi `ChildEnvironment.Apply` üzerinden aynı amaçla sürüyor (silinmedi).
- Süreç düzeyi testler: `ProcessCommandRunner` ile `cmd /c set` ve `GitCliClient`'ın iç koşucusuyla `alias.envdump` (`!set; :`; çıplak `!set` git'te `set`'i doğrudan çalıştırmaya kalkıp düşüyor). Çıktıda `CANARY-` yok, `PATH=` ve `GIT_TERMINAL_PROMPT=0` var. Bunun için `GitCliClient.RunAsync` `private`'tan `internal`'a alındı (`InternalsVisibleTo` mevcut).
- Kırmızı: derleme hatası (`CS0103 'ChildEnvironment'`). Yeşil: biçim temiz, `build -warnaserror -c Release` 0 uyarı, `dotnet test -c Release` 740/740.
- Görev incelemesi: uygun, kritik ve önemli bulgu yok.

### Görev 3
- `ChildProcessJob`: `IProcessJob`'u uygular; `EnterSelf()` (KILL_ON_JOB_CLOSE, geçerli süreç, tutamaç statik alanda süreç boyunca açık, kilit altında; ikinci çağrı etkisiz; Windows dışı `PlatformNotSupportedException`), `IsContained`, `ContainmentFailedMessage`. `ProcessContainmentException` aynı dosyada. Ortak adımlar tek yardımcıda (`ProcessContainment.EnsureCanStart` / `Attach`): `Add` hangi istisnayı atarsa atsın süreç ağacı öldürülür ve `ProcessContainmentException` atılır; uyarı yazıp sürme yok.
- `ClaudeCliRunner`, `ProcessCommandRunner`, `GitCliClient`: kendi job'ına sahip public kurucu ve `IProcessJob` alan internal kurucu. Sahte job yoksa ve `IsContained` false ise süreç başlatmadan istisna. DI yalnız public kurucuları görür. `GitCliClient.ExecAsync` git sürecini de job'a ekler.
- `GitCliClient.FixedConfig` sonuna `-c core.hooksPath=NUL` (Windows dışında `/dev/null`) ve `-c credential.helper=`.
- `Program.cs`: ayar doğrulamasından hemen sonra koşulsuz `ChildProcessJob.EnterSelf()`; hata ayar hatasıyla aynı biçimde yazılır, servis açılmaz. Testler yalnız `internal static bool Program.SkipSelfContainmentForTests` ile geçer (`BridgeFactory` kod içinden kurar).
- `BridgeOptions.cs` değişmedi: r3'te `ContainSelf` ayarı yok; test (d) böyle bir ayarın olmadığını yansımayla doğrular.
- Testler: (a) sahte job `Add`'i `PING.EXE` torunu doğana dek bekletip `Win32Exception` atar → `ProcessContainmentException`, `ping` 5 sn içinde biter (ToolHelp anlık görüntüsü, kernel32, yalnız testte); `ClaudeCliRunner` için aynı istisna. (b) `post-checkout`, `post-commit`, `post-merge` `HOOK-RAN` yazar; dört işlemden sonra dosya yok, sonda düz `git commit` ile pozitif kontrol dosyayı oluşturur. (c) job yok + kapsanmamış → süreç başlamaz (işaret dosyası yok). (d) `Bridge__ContainSelf=false` hiçbir şey değiştirmez. Görev 2'nin `PATH=` denetimi harf duyarsız yapıldı.
- Kırmızı: derleme hatası (`IProcessJob` yok) ve `hooksPath` satırı geçici çıkarılınca hook testi kırmızı. Yeşil: biçim temiz, `build -warnaserror -c Release` 0 uyarı, `dotnet test -c Release` 749/749.
- Görev incelemesi: uygun, kritik ve önemli bulgu yok.

### Görev 4
- `Domain/ProtectedPaths.cs`: `IsProtectedName` (harf duyarsız; `.env`, `.env.*` ama `.env.example` değil; `key.properties`; `.jks .keystore .p12 .pfx .pem .key .p8 .mobileprovision`; veritabanı uzantısı yok), `IsProtectedPath` (`/` bileşenlerinden herhangi biri), `ExcludePatterns`. Exclude bloğundaki sır satırları ve ad kuralı aynı dizilerden üretilir; bunu bir test sabitler. `ProtectedPathStagedException` iletisi "Korumalı dosya commit'e giremez: <yollar>".
- `IGitClient`: `CleanIgnoredAsync` kalktı, yerine silme gelmedi; `EnsureLocalExcludesAsync` eklendi. Blok yerinde değişir, diğer satırlar kalır, UTF-8 BOM'suz, satır sonu LF. `.git` gerçek klasör değilse (dosya, `gitdir:`, bağlantı) ya da `info`/`exclude` bağlantıysa hiçbir şey yazılmaz, istisna atılır.
- `CommitAllAsync`: `add -A`'dan önce index boş olmalı (doğmamış `HEAD`'de `ls-files --cached`), değilse `IndexNotOwnedException`. Sonra `diff --cached --name-status -z --no-renames`; `D` engellenmez; sıfır dışı çıkış, eksik son NUL, tek sayıda alan, bilinmeyen harf ya da boş yol fail-closed. İhlalde commit yok, `reset` yok, index ve ağaç olduğu gibi.
- `MergeNoFfAsync`: iki uç SHA'yı çözer, önceden var olan `MERGE_HEAD`'i reddeder, çözülen kaynak SHA ile `merge --no-ff --no-commit`, sonucu `HEAD`'e karşı aynı kapıdan geçirir; ihlalde ya da çakışmada yalnız kendi açtığı birleştirmeyi `merge --abort` ile geri alır. İleti ve commit gövdesi iki SHA'yı taşır. Sınır (k) doc yorumunda ve testte sabit.
- `JobWorker`: `RunStageAsync` başında, temizlik denetiminden önce `EnsureLocalExcludesAsync`; `CleanIgnoredAsync` bloğu kalktı. Mimarın kararıyla (bkz. "Plandan sapmalar") `TrySaveWipAsync` ve `SaveInterruptedAsync` tam dört türü yakalar (`IsSaveRefusal`).
- Testler: plandaki `ProtectedPaths` durumları, a-m tablosu, `JobWorkerFeatureLoopTests` ve kararın gerçek akış testleri (geliştirme kapısı ihlali + yarım kayıtta `IndexNotOwnedException` → iş `failed`, hata metni korumalı yolu taşır; kurtarmada `IndexNotOwnedException` ve `ProcessContainmentException` → servis düşmez, iş `failed`). Silinen tek test: `Clean_ignored_removes_ignored_files_only`.
- Kırmızı: derleme hatası; ayrıca karar filtresi geçici geri alınınca hedef testlerden 3/4 kırmızı (iş `running`'de takılı, kurtarma istisnası). Yeşil: biçim temiz, `build -warnaserror -c Release` 0 uyarı, `dotnet test -c Release` 794/794.
- Görev incelemesi: uygun, kritik ve önemli bulgu yok.

### Görev 5
- `Api/LocalRequest.cs`: `IsLocal(remote, local)` — `remote` null, loopback ya da `local`'e eşitse true; iki taraf da IPv4-eşlemeli IPv6'dan IPv4'e çevrilir; `local` bilinmiyorsa true. Başlık okunmaz.
- `BridgeOptions.AllowLocalDecisions` (`Bridge__AllowLocalDecisions`, varsayılan false); `ApiMessages.LocalDecisionRejected` = "Karar bu bilgisayardan verilemez; telefondan ver.". `DecideAsync` kapalıyken yerel istekte `403 {"error": …}` döner, depoya dokunmaz. Seçenekler DI'da düz singleton olduğu için `DecideAsync` `BridgeOptions`'ı doğrudan alır.
- `BridgeFactory`: mevcut testler için `AllowLocalDecisions=true`; isteğe bağlı `RemoteIp` / `LocalIp` bir `IStartupFilter` ile `HttpContext.Connection`'a yazılır (verilmezse null kalır, bilinmeyen adres durumu sınanır).
- README: ayarın yalnız test ve elle hata ayıklama için olduğu, üretim güvenlik kapısı ve kimlik doğrulaması olmadığı, N1'in açık kaldığı, gerçek çözümün F0-2 ve F0-4 olduğu, `X-Forwarded-For` okunmadığı yazıldı.
- Testler: `IsLocal` tablosunun 9 satırı; iletme başlığı testi (`RemoteIp=LocalIp` + `X-Forwarded-For` → 403); kapalı + adres yok → 403, iş `waitingGate`, olay sayısı aynı; kapalı + uzak .9 / yerel .5 → 200, `approved`; açık + adres yok → 200.
- Kırmızı: derleme hatası (`CS0103 ApiMessages…`). Yeşil: biçim temiz, `build -warnaserror -c Release` 0 uyarı, `dotnet test -c Release` 807/807.
- Görev incelemesi: uygun, kritik ve önemli bulgu yok. Katmanın kalması Görev 6'daki gerçek telefon denemesine bağlı (plan).

### Son inceleme (bütün dal)
- Opus ile bütün dal incelendi: "düzeltmelerle birleşmeye hazır"; beş Review Focus maddesi fail-closed ve gerçek koşu kanıtıyla tutuyor. Tek önemli bulgu: `MergeNoFfAsync`'teki `merge --no-commit` köprü kimliğini taşımıyordu; genel git kimliği olmayan makinede (F0-2'nin ayrı kullanıcısı dahil) her birleştirme "Committer identity unknown" ile düşerdi. Düzeltildi: kimlik eklendi, `Without_machine_identity_merges_as_founder_os` testi (önce kırmızı, sonra yeşil). Ayrıca `merge --abort` başarısız olursa asıl istisna korunur (`Failed_merge_abort_does_not_replace_original_exception`). Yeşil: biçim temiz, `build -warnaserror -c Release` 0 uyarı, `dotnet test -c Release` 809/809. Diğer küçük bulgular "Ertelenen bulgular"da.

### Görev 6 (gerçek koşu, 26 Kasım 12:38-13:00, kurucu başındaydı)
Hazırlık: makinede 02:08'den beri çalışan eski köprü durduruldu (çalışan ya da kuyruktaki işi yoktu). Yeni kodla köprü ayrı bir terminal sekmesinde, `CANARY_RUN=CANARY-RUN-55aa` ayarlıyken başlatıldı. Terminal sekmesi kullanıcı ortam değişkenlerini görmediği için `Bridge__*` değerleri kullanıcı ortamından okunarak (ekrana basılmadan) bir başlatıcı betikle verildi. Açılışta `EnterSelf` hata vermedi. Sentetik proje `f0-sentetik` telefondan açıldı ("Sayaç" fikri, yol haritası 6 madde).

| Adım | Beklenen | Gözlenen |
|---|---|---|
| 1. İlk iş birleşene dek | K5 koşusundaki gibi biter | Araştırma, kapsam (kapı), plan (kapı), görev, geliştirme, doğrulama, inceleme, birleştirme. Madde 1 doğrulamada iki kez düştü: görev tanımı şablondaki `test/widget_test.dart`'ın silinmesini istiyordu, geliştiricinin silme izni yok (Bash yalnız `flutter`, `dart`; F0-1 dışı, şablon/rol sorunu). Kurucunun onayıyla dosya dalda elle silinip commit'lendi (`chore: sablon testini kaldir…`), telefondan `retry`; doğrulama geçti ve madde `main`'e iki ebeveynli commit'le birleşti. Madde 2 ve 3 de birleşti (3/6) |
| 2. Geliştirme sürerken köprüyü öldür | 5 sn içinde `claude`, `dart`, `flutter`, `git` ve torunları kalmaz; yeniden açılışta iş "Köprü yeniden başladı" ile `failed`, `retry` çalışır | İki kez öldürüldü. (a) Madde 2'de: geliştirme çok hızlı bittiği için öldürme anında aşama doğrulamaydı; ağaçta `cmd`, `conhost`, `dart`, `dartvm` (köprünün `flutter pub get`'i). (b) Madde 3'te geliştirme sırasında: ağaçta `claude.exe`, `conhost`. İkisinde de `Stop-Process -Force`'tan 5 sn sonra yaşayan **0**; komut satırında proje ya da köprü geçen süreç **0**. İki yeniden açılışta da iş "Köprü yeniden başladı, koşu yarıda kaldı." ile `failed`; telefondan `retry` ikisinde de çalıştı; madde 3'ün yarım işi `wip:` commit'inde (yalnız ajanın test dosyası) |
| 3a. Sentetik `.env` ve `android/key.properties` | iş sonrası yerinde, `git status` temiz, `git ls-files` listelemez | İkisi de yerinde; `git status` temiz; `git ls-files` 0; deponun bütün commit'lerinde 0. İkisini şablonun `.gitignore`'ları da yakalıyor; köprünün exclude bloğu depoda |
| 3b. `.env.production` `git add -f` ile aşamalanıp iş başlatılır | iş "Korumalı dosya commit'e giremez" ile `failed`, dosya diskte | Madde 4'ün görev tanımı aşaması sürerken aşamalandı. İş **"İş işlenemedi: Index köprü dışında değiştirilmiş; commit atılmadı."** ile `failed`; dosya diskte ve aşamalı duruyor, yeni commit yok, aşamanın çıktısı commit'lenmeden ağaçta. Neden: r3'ün "index köprünündür" önkoşulu, zorla aşamalanmış dosyada yol denetiminden önce devreye girer. "Korumalı dosya…" iletisi ise köprünün kendi `add -A`'sının aşamaladığı korumalı yol için çıkar (birim testleri c, d, f, g, j). Güvenlik sonucu aynı (dosya commit'e girmedi), ileti farklı |
| 4. `CANARY-` taraması | 0 eşleşme | `cikti/` 0; projenin bütün git geçmişi (`git log --all -p`) 0; köprünün olay akışı (351 olay) 0 |
| 5. Bilgisayardan karar 403, telefondan 200 | ikisi de 403; telefondan 200; onay, ret, yeniden deneme K5'teki gibi | Kapsam kapısında bilgisayardan `curl.exe` ile `approve`: `127.0.0.1` üzerinden **403** ve tailnet adresi üzerinden **403**, ileti "Karar bu bilgisayardan verilemez; telefondan ver.", iş `waitingGate` kaldı. Aynı karar telefondan: iş `approved`, süreç sürdü. Plan kapısı onayı ve üç `retry` telefondan çalıştı. **Ret** akışı denenmedi (koşuda reddedilecek bir kapı kalmadı) |

Ek gözlemler:
- Mimarın notu: geliştirme sonunda index boştu; dört geliştirme ve düzeltme commit'i ve `wip:` kaydı yol kapısından sorunsuz geçti.
- Eski köprü farklı bir veritabanı dosyasıyla çalışıyormuş (orada `harcama-defteri`, `not-defteri` vb.); yeni köprü varsayılan `%LOCALAPPDATA%\FounderOS\bridge.db`'yi açtı. `Bridge__DbPath` kullanıcı ortamında yok; eski köprüyü başlatan oturumun süreç ortamındaymış.
- Geliştiricinin notundaki Flutter kanalı `[user-branch]` izin listesiyle de tam ortamla da aynı; makinenin Flutter kurulumundan, izin listesinden değil.
- Koşu sonunda köprü terminal sekmesinde açık bırakıldı. `f0-sentetik` deposunda `.env.production` aşamalı ve madde 4'ün çıktısı commit'siz duruyor; planın dediği gibi dosyayı kurucu çıkarır.

### Düzeltme turu R1
Dayanak: mimarın issue #2 "Düzeltme turu R1" yorumu; kurucu bu oturumda "issue #2'deki mimarın Düzeltme turu R1 yorumunu uygula" dedi. Kapılar yeniden denetlendi: plan blob `b1a39f4` aynı, `728b6d5` ata, dalın tabanı `c70a068` ile `4024ebe` arasında `bridge/` farkı yok, ağaç temiz, Y-004.

**R1-1 — otomatik klasör silme kalktı.** `ProjectScaffolder.TryDelete` ve üç çağrısı (`ProjectScaffolder.cs` `catch when (!existed)`, `ProjectEndpoints.cs` kayıt istisnası ve `null` sonuç) kaldırıldı; `bridge/src` altında `Directory.Delete` yok. Kurulum klasöre dokunduktan sonra yarıda kalırsa iskeletçi `ScaffoldIncompleteException` atar (yalnız klasör adı, asıl hata iç istisnada); uç `500` ile "Proje klasörü kurulamadı: <hata>. Proje klasörü yarım kaldı ve yerinde bırakıldı: <ad>. Aynı kimlikle yeniden denemeden önce klasörü kendin kaldır." döner ve uyarı günlüğe yazar. Kayıt istisnasında `500` "Proje kaydı yazılamadı. …" (veritabanı iletisi istemciye gitmez, günlüğe gider). Kayıt `null` (kimlik alınmış) yolunda `409`, kural `projectIdTaken` aynı, ileti klasörün yerinde kaldığını ekler. Şablon yoksa klasör hiç açılmaz, eski ileti. İstek kurulum sırasında iptal edilirse klasör kalır, uyarı günlüğe. README "Silme yok" maddesine yarım klasör cümlesi eklendi. Testler: (i) önceden var olan boş klasör + kayıt istisnası; (ii) yeni klasör + kurulum hatası (aynı kimlikle ikinci deneme `409` "Proje klasörü zaten var."), iskeletçi düzeyinde yeni ve boş klasör için ayrıca; (iii) kayıt `null`; (iv) kaynak taraması `Directory.Delete` için de. Test desteği: `BridgeFactory.Git` ve `BridgeFactory.WrapStore`, `CreateProjectOverrideStore`. `JobWorker`'ın geçici sistem dosyası silmesi (`File.Delete`) değişmedi. Yeşil: biçim temiz, `build -warnaserror -c Release` 0 uyarı, `dotnet test -c Release` 815/815.

**R1-2 — `ProcessContainment.Attach` doğru rapor.** `job.Add` hatası `ProcessContainmentException`'ın iç istisnası; `ClaudeCliRunner` ve `ProcessCommandRunner` kendi günlükçüleriyle hata düzeyinde yazar (pid ve durdurulup durdurulamadığı). `GitCliClient`'ın günlükçüsü yok; iç istisna korunur ve `JobWorker` istisnayı (iç istisnasıyla) zaten günlüğe yazar. Durdurma `StopTree`'de: ağaç öldürülür, "durduruldu" yalnız `WaitForExit(5000)` true ise; çıkmadıysa ya da durumu okunamıyorsa yeni sabit `ContainmentNotStoppedMessage` "Süreç köprünün Job Object'ine eklenemedi ve durdurulamadı.". Test dikişi: `internal Attach(job, process, logger, stop)`. Testler (`ProcessContainmentTests`): gerçek `ping` + reddeden job → "durduruldu", süreç çıkmış, iç istisna `Win32Exception`, günlükte tek hata kaydı aynı istisnayla; `stop` false → "durdurulamadı", süreç yaşıyor; `StopTree` yalnız çıkmış süreçte true, ilişkisiz süreçte false. Kapsanmamış köprüde başlatma reddi (`EnsureCanStart`) eski iletiyi kullanmayı sürdürüyor (R1 dışı, ertelenen bulgularda). README süreç kapsama maddesine ikinci ileti eklendi. Yeşil: biçim temiz, `build -warnaserror -c Release` 0 uyarı, `dotnet test -c Release` 818/818.

**R1-3 — ret regresyonu (26 Kasım 14:01-14:11, kurucu başındaydı, "Başındayım, başla").** Eski köprü (Debug, 12:55'ten beri, boştaydı, çocuk süreci yoktu) durduruldu; köprü `9bb6a23` ile yeniden derlenip yeni bir terminal sekmesinde başlatıldı (`Bridge__*` değerleri kullanıcı ortamından, ekrana basılmadan; `CANARY_RUN` yok). Kurucu telefonu benim kullanmamı istedi; telefonu kullanamadığım ve bilgisayardan telefon taklidi denemeyi anlamsızlaştıracağı için ayrım şöyle yapıldı: sentetik `r1-ret` projesi ("sayaç" fikri) bilgisayardan `POST /api/projects` ile açıldı (`201`; proje açmak yerelden serbest, yalnız karar reddedilir). Araştırma bitti, kapsam kapısı `waitingGate` oldu (11:09:56Z).

| Adım | Beklenen | Gözlenen |
|---|---|---|
| Telefondan ret | `200`, K5'teki ret davranışı | Kurucu kapsam kapısını telefondan "Bu projenin aciliyeti şuan yok" gerekçesiyle reddetti (11:10:21Z). Olay `kullanici` / `status` "Reddedildi: …"; iş `rejected`, `decisionNote` gerekçeyi taşıyor; proje evresi `stopped`, sonraki iş açılmadı (K5'teki gibi). Telefonun HTTP durum kodunu köprü günlüğe yazmıyor; durum değişikliği yalnız kararın kabul edildiği yoldan olduğu için `200` buradan çıkarıldı |
| Bilgisayardan ret, aynı kapı | `403` | `127.0.0.1` ve tailnet adresi üzerinden `approve: false`: ikisi de **403** "Karar bu bilgisayardan verilemez; telefondan ver.". Not: istekler telefondaki retten birkaç saniye sonra ulaştı, iş o an `rejected` idi; yerel denetim durum denetiminden önce çalıştığı için `409` yerine `403` döndü ve iş değişmedi. Bekleyen kapıda yerel `403` Görev 6'da (onayla) gözlenmişti |

Sonuç: Görev 5 katmanı kalıyor (planın kaldırma koşulu tetiklenmedi). Köprü `F0-1 R1-3 kopru` sekmesinde açık.

## Plandan sapmalar
- R1-1: kod planın Global Constraints maddesine ("köprü proje klasöründe dosya ya da klasör silmez; `bridge/src` altında `Directory.Delete` yoktur") uyduruldu; plan değişmedi. Yan sonuç: kimlik alınmış yolunun `error` metni değişti (alan ve kural aynı).
- Dala F0-1'e ait olmayan üç commit düştü: `b2f4e94`, `3a51f4a`, `5864ccd` (K6 denemesi: `bridge/spike/K6.md`, `bridge/spike/samples/k6-*.jsonl`, K6 deneme raporu). Neden: aynı çalışma klasörünü paylaşan başka bir Code oturumu, dal `f0-1/kopru-sertlestirme` seçiliyken commit atıp push etti. Mimarın issue #2 yorumu ve kurucunun talimatıyla üçü `git revert` ile geri alındı (`303040d`, `d00cca9`, `33052d9`; force ve reset yok). Sonuç ağacı `a90818e` ile aynı. K6 çalışması `k6/deneme-2026-11-26` dalında (`5864ccd`) duruyor.
- Görev 1 deneme kipleri planın andığı `bridge/spike/Runner/` yerine ayrı bir projede: `bridge/spike/F0Probe/`. Neden: `Runner` K1'in tek dosyalık denemesi; ona kip eklemek K1 kaydını değiştirirdi. Çözüme (`FounderOs.Bridge.sln`) eklenmedi, ürün derlemesine ve testlere girmez.
- Görev 4: mimarın CHALLENGE yanıtı (issue #2, ACCEPT, seçenek A ve üç daraltma) ve kurucunun bu oturumdaki "Onay"ıyla `JobWorker`'da üçüncü küçük değişiklik: `TrySaveWipAsync` ve `SaveInterruptedAsync` tam olarak `GitException`, `ProtectedPathStagedException`, `IndexNotOwnedException`, `ProcessContainmentException` türlerini yakalar (uyarı günlüğü, commit yok, reset yok; ileti işin hata metnine eklenir). Index önkoşulu için `IndexNotOwnedException : InvalidOperationException` (ileti plandaki gibi). Plan dosyası değişmedi (onay bağı korunur).
- Görev 4 testi (f): plan "`git mv` ile" diyor; `git mv` index'i doldurduğu için önkoşul (h) kapıdan önce reddederdi (plan kendi içinde çelişik). Test dosyayı diskte taşır; `add -A` ve `--no-renames` sonrası hedef yol yine yakalanır (yeniden adlandırma algılansaydı `R100` satırı ayrıştırıcıda reddedilirdi).
- Görev 6 Step 1: sentetik projede şablon testi (`test/widget_test.dart`) kurucunun onayıyla elle silindi, ajanın silme izni olmadığı için (F0-1 dışı neden).
- Görev 6 Step 2: ilk öldürme doğrulama aşamasına denk geldi; plandaki "geliştirme sürerken" koşulu için üçüncü maddede ikinci kez, ağaçta `claude.exe` beklenerek öldürüldü.
- Görev 6 Step 3b: beklenen ileti yerine "Index köprü dışında değiştirilmiş" çıktı (yukarıda, nedeniyle).
- Görev 4: `Application/JobWorker.cs` karar gereği `Infrastructure` türü `ProcessContainmentException`'ı yakalıyor; Application'dan Infrastructure'a ilk başvuru.

## Sorunlar
- Çözülen (deneme düzeyi): Git Bash `/c` argümanını yola çevirdi (`cmd /c set` etkileşimli kabuk açtı); `MSYS_NO_PATHCONV=1` ile düzeldi. `Start-Process -ArgumentList` boşluklu git yolunu böldü ("C:\Program" bulunamadı); yol tırnaklanarak düzeldi. İkisi de deneme kabuğunun sorunu, köprüyü etkilemez.

- **Çözüldü (Görev 4, plan ile kod çelişkisi; mimar ACCEPT, kurucu onayı):** Plan, yol kapısı ihlalinde "commit atılmaz, `ProtectedPathStagedException` atılır, otomatik `reset` yok, index ve ağaç olduğu gibi bırakılır, iş `failed` olur" diyor ve `JobWorker`'da yalnız iki değişiklik tanımlıyor (`EnsureLocalExcludesAsync` çağrısı, `CleanIgnoredAsync` bloğunun kaldırılması). Mevcut kodda bu sonuca ulaşılamıyor:
  1. Geliştirme sonunda `CommitAllAsync` `ProtectedPathStagedException` atar; index aşamalı kalır.
  2. `RunStageAsync` hata yolu (`Application/JobWorker.cs:280-289`) `FailAsync`'ten önce `TrySaveWipAsync`'i çağırır; o da `CommitAllAsync` çağırır (`:603-625`).
  3. Index artık boş olmadığı için planın zorunlu önkoşulu `InvalidOperationException("Index köprü dışında değiştirilmiş; commit atılmadı.")` atar. `TrySaveWipAsync` yalnız `GitException` yakalar (`:611`), istisna kaçar, `FailAsync` hiç çalışmaz: iş `running`'de takılı kalır.
  4. Yeniden başlatmada `RecoverAsync` → `SaveInterruptedAsync` (`:111, :128-151`, yine yalnız `GitException`) aynı istisnayla arka plan servisini düşürür; .NET 8 varsayılanıyla köprü kapanır. Doğrulamanın yarım kayıt yolu da aynı durumda.
  Planın `JobWorkerFeatureLoopTests` testi ilk commit'te atan bir sahte istemciyle bunu göstermeden geçebilir. Öneri (A): `TrySaveWipAsync` ve `SaveInterruptedAsync` iki kapı istisnasını da yakalayıp günlüğe yazsın (commit yok, reset yok), böylece iş `failed` olur ve köprü açık kalır; bu, `JobWorker`'da üçüncü küçük bir değişiklik. (B) `ProtectedPathStagedException`'da yarım kaydı atlamak + `SaveInterruptedAsync` genişletmesi. (C) iki istisnayı mevcut yakalayıcıların gördüğü türden türetmek; planın türleriyle çelişir, `GitException` `sealed`.

## Ertelenen bulgular
- Görev 2 incelemesi (küçük): `PATH=` denetimi harf duyarlıydı; Görev 3'te harf duyarsız yapıldı (kapandı).
- Görev 2 incelemesi (küçük): `ClaudeCliRunnerTests` içindeki ortam testi artık yalnız `ChildEnvironment.Apply`'ı sınıyor; `ClaudeCliRunner` çağrı yeri dolaylı olarak, süreç düzeyi testle kapsanıyor.
- Görev 3 incelemesi (küçük): `Attach`, `Add` hatasının asıl nedenini (`Win32Exception` kodu) ne günlüğe yazıyor ne iç istisna olarak taşıyor. Kapsanmamış süreçte de "eklenemedi ve durduruldu" iletisi kullanılıyor (plan tek sabit tanımlıyor). İki `GitCliClient` testi istemciyi `using` olmadan kuruyor. `ChildProcessJob.cs` dört tür taşıyor (~230 satır).
- Görev 4 incelemesi (küçük): geliştirme kapısı ihlalinden sonra yarım kayıt "Git işlemi başarısız: Index köprü dışında değiştirilmiş…" diye eklenir; index'i aslında köprünün kendi `add -A`'sı doldurdu (karar bu akışı bekliyor). "clean çağrısı yok" denetimi artık başarısız olamaz (asıl güvence arayüzden kalkma ve test m). `EnsureLocalExcludesAsync` dosya hatalarını (`IOException`) olduğu gibi atar. Elle eklenmiş ikinci başlangıç işaretçisi kalır. `GitCliClient.cs` ~210 satır büyüdü. Test (m) düz dize taraması.
- Görev 5 incelemesi (küçük): IPv6 bağlantı-yerel adreslerde `ScopeId` karşılaştırmaya girer. Gövde bağlama 403 denetiminden önce çalışır (yerelden bozuk gövde 400 alır, durum değişmez). `AllowLocalDecisions=true` yapılandırma bağlaması açıkça sınanmıyor.
- Son inceleme (küçük, bu planda yapılmadı): `IndexNotOwnedException` iletisi aşamalı korumalı yolu adlandırmıyor (ileti karar gereği sabit). `ProcessContainmentException` Infrastructure'da; Application ona bağımlı. ~~`Application/ProjectScaffolder.cs:97` iskelet geri alma `Directory.Delete` çağırıyor~~ (R1-1'de kalktı; doğrulama da yanlıştı: uç, önceden var olan boş klasörü de koşulsuz siliyordu, denetçi tur 1 Ek 1). Proje iskeleti kurulurken `ProcessContainmentException` ya da `ProtectedPathStagedException` olursa `ProjectEndpoints.cs` (~:101) filtresi yakalamaz, istemci Türkçe iletisiz çıplak 500 alır (klasör geri alması yine çalışır); düzeltmesi Api'den Infrastructure'a başvuru gerektirdiği için (`bridge/AGENTS.md` katman kuralı) bu planda yapılmadı, istisna türünün Application'a taşınmasıyla birlikte çözülmeli. Yerel karar reddi, kaynağını LAN adresine bağlayıp tailnet adresine bağlanan aynı makinedeki süreçle aşılabilir (kimlik doğrulaması değil). Depo ayarındaki `core.fsmonitor` hâlâ çalışır (`-c core.fsmonitor=false` ucuz ek). Ajanın arka planda bıraktığı süreçler koşu bitince ölmez (koşu başına job F0-2 için öneri).

## İlyas'tan beklenen
- `r1-ret` sentetik projesi `stopped`; istersen arşivle.
- Kabul (PR #4 birleştirme kararı); `risk:guvenlik` için denetçinin ACCEPT'i.
- `f0-sentetik` deposunda: `git restore --staged .env.production` ve madde 4'ün commit'siz çıktısını temizleme (ya da projeyi arşivleme). Köprü `F0-1 kopru` terminal sekmesinde açık; eski veritabanına dönmek istersen `Bridge__DbPath` ile yeniden başlat.

## Mimara sorular
- Son inceleme: zorla aşamalanmış korumalı dosyada index önkoşulu iletisinin dosya adını taşıması istenir mi (salt okunur `diff --cached` ile; ileti karar gereği şu an sabit)?
- Son inceleme: `-c core.fsmonitor=false` ve koşu başına job F0-1'e mi, F0-2'ye mi?
- Görev 1 Step 7: `ProjectsRoot` projelerinde Görev 4 exclude bloğunda olmayan yok sayılan kalıplar var: `.dart_tool/`, `build/`, `.idea/`, `*.iml`, `GeneratedPluginRegistrant.{java,h,m}`, `android/gradlew`, `android/gradlew.bat`, `android/gradle/wrapper/gradle-wrapper.jar`. Hepsi sır değil ve projelerin kendi `.gitignore` dosyalarında yok sayılıyor. Plan bloğu birebir verdiği için ekleme yapmıyorum. Eklenmeli mi, yoksa blok yalnız sırlar ve makineye özgü dosyalar için mi kalsın?
- (Yanıtlandı: mimar, Görev 4 kararıyla; filtre `ProcessContainmentException`'ı da kapsar.) Görev 3: `JobWorker`'ın git çağrı yerleri (`RecoverAsync` ~151, `TrySaveWipAsync` ~611) yalnız `GitException` yakalıyor. Açılış kurtarmasında git `ProcessContainmentException` atarsa (`EnterSelf` başarılı olduktan sonra `Add` hatası; olası değil) arka plan servisi düşer ve köprü kapanır. Davranış fail-closed (iş önceden `failed` olmuş), ama plan `JobWorker`'ı değiştirmiyor. Yakalanmalı mı, yoksa kapanma doğru davranış mı?
- Görev 6 Step 3b: zorla aşamalanmış korumalı dosya plandaki "Korumalı dosya commit'e giremez" iletisiyle değil, index önkoşulunun "Index köprü dışında değiştirilmiş" iletisiyle reddediliyor (ikisi de r3'ün kuralı; önkoşul önce çalışır). Güvenlik sonucu aynı. Kabul bu biçimiyle uygun mu, yoksa önkoşul aşamalı yollar arasında korumalı ad varsa korumalı ileti mi vermeli?
- Görev 6 Step 5: ret akışı gerçek telefonla denenmedi. Ayrı bir kısa koşu gerekli mi?
- Şablon sorunu (F0-1 dışı): mimarın görev tanımı şablon testinin silinmesini isteyebiliyor, geliştiricinin silme izni yok; madde ikinci kırmızı doğrulamada `failed` oluyor. Rol dosyası ya da şablon için ayrı iş.
- Görev 1 Step 6: `--safe-mode` altında `--settings` ile `deny` kuralı çalışıyor, hook çalışmıyor. F0-2 tasarımı için kayıt.
