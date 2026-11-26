# F0-1 köprü sertleştirme — rapor

Plan: `docs/superpowers/plans/2026-11-26-f0-1-kopru-sertlestirme.md` (r3). Issue #2. Dal: `f0-1/kopru-sertlestirme`.

## Durum
Takıldı — Görev 1-3 bitti; Görev 4 başlamadan plan ile kod çelişkisi (aşağıda "Sorunlar"). Mimarın kararı bekleniyor.

## Kaldığı yer
- Son biten görev: Görev 3 (`fix(bridge): fail-closed process containment, git hooks off`, `85eeb81`).
- Sıradaki görev: Görev 4 (`git clean` kalkar; yerel exclude ve aşamalanan yol denetimi). Görev 2-5 kurucu başında olmadan yürüyebilir; Görev 6 yeniden kurucu başındayken.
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

## Plandan sapmalar
- Dala F0-1'e ait olmayan üç commit düştü: `b2f4e94`, `3a51f4a`, `5864ccd` (K6 denemesi: `bridge/spike/K6.md`, `bridge/spike/samples/k6-*.jsonl`, K6 deneme raporu). Neden: aynı çalışma klasörünü paylaşan başka bir Code oturumu, dal `f0-1/kopru-sertlestirme` seçiliyken commit atıp push etti. Mimarın issue #2 yorumu ve kurucunun talimatıyla üçü `git revert` ile geri alındı (`303040d`, `d00cca9`, `33052d9`; force ve reset yok). Sonuç ağacı `a90818e` ile aynı. K6 çalışması `k6/deneme-2026-11-26` dalında (`5864ccd`) duruyor.
- Görev 1 deneme kipleri planın andığı `bridge/spike/Runner/` yerine ayrı bir projede: `bridge/spike/F0Probe/`. Neden: `Runner` K1'in tek dosyalık denemesi; ona kip eklemek K1 kaydını değiştirirdi. Çözüme (`FounderOs.Bridge.sln`) eklenmedi, ürün derlemesine ve testlere girmez.

## Sorunlar
- Çözülen (deneme düzeyi): Git Bash `/c` argümanını yola çevirdi (`cmd /c set` etkileşimli kabuk açtı); `MSYS_NO_PATHCONV=1` ile düzeldi. `Start-Process -ArgumentList` boşluklu git yolunu böldü ("C:\Program" bulunamadı); yol tırnaklanarak düzeldi. İkisi de deneme kabuğunun sorunu, köprüyü etkilemez.

- **Açık (Görev 4, plan ile kod çelişkisi):** Plan, yol kapısı ihlalinde "commit atılmaz, `ProtectedPathStagedException` atılır, otomatik `reset` yok, index ve ağaç olduğu gibi bırakılır, iş `failed` olur" diyor ve `JobWorker`'da yalnız iki değişiklik tanımlıyor (`EnsureLocalExcludesAsync` çağrısı, `CleanIgnoredAsync` bloğunun kaldırılması). Mevcut kodda bu sonuca ulaşılamıyor:
  1. Geliştirme sonunda `CommitAllAsync` `ProtectedPathStagedException` atar; index aşamalı kalır.
  2. `RunStageAsync` hata yolu (`Application/JobWorker.cs:280-289`) `FailAsync`'ten önce `TrySaveWipAsync`'i çağırır; o da `CommitAllAsync` çağırır (`:603-625`).
  3. Index artık boş olmadığı için planın zorunlu önkoşulu `InvalidOperationException("Index köprü dışında değiştirilmiş; commit atılmadı.")` atar. `TrySaveWipAsync` yalnız `GitException` yakalar (`:611`), istisna kaçar, `FailAsync` hiç çalışmaz: iş `running`'de takılı kalır.
  4. Yeniden başlatmada `RecoverAsync` → `SaveInterruptedAsync` (`:111, :128-151`, yine yalnız `GitException`) aynı istisnayla arka plan servisini düşürür; .NET 8 varsayılanıyla köprü kapanır. Doğrulamanın yarım kayıt yolu da aynı durumda.
  Planın `JobWorkerFeatureLoopTests` testi ilk commit'te atan bir sahte istemciyle bunu göstermeden geçebilir. Öneri (A): `TrySaveWipAsync` ve `SaveInterruptedAsync` iki kapı istisnasını da yakalayıp günlüğe yazsın (commit yok, reset yok), böylece iş `failed` olur ve köprü açık kalır; bu, `JobWorker`'da üçüncü küçük bir değişiklik. (B) `ProtectedPathStagedException`'da yarım kaydı atlamak + `SaveInterruptedAsync` genişletmesi. (C) iki istisnayı mevcut yakalayıcıların gördüğü türden türetmek; planın türleriyle çelişir, `GitException` `sealed`.

## Ertelenen bulgular
- Görev 2 incelemesi (küçük): `PATH=` denetimi harf duyarlıydı; Görev 3'te harf duyarsız yapıldı (kapandı).
- Görev 2 incelemesi (küçük): `ClaudeCliRunnerTests` içindeki ortam testi artık yalnız `ChildEnvironment.Apply`'ı sınıyor; `ClaudeCliRunner` çağrı yeri dolaylı olarak, süreç düzeyi testle kapsanıyor.

## İlyas'tan beklenen
- Görev 6 için yeniden bilgisayar başında olmak (sentetik proje, köprüyü öldürme, telefondan karar).

## Mimara sorular
- Görev 1 Step 7: `ProjectsRoot` projelerinde Görev 4 exclude bloğunda olmayan yok sayılan kalıplar var: `.dart_tool/`, `build/`, `.idea/`, `*.iml`, `GeneratedPluginRegistrant.{java,h,m}`, `android/gradlew`, `android/gradlew.bat`, `android/gradle/wrapper/gradle-wrapper.jar`. Hepsi sır değil ve projelerin kendi `.gitignore` dosyalarında yok sayılıyor. Plan bloğu birebir verdiği için ekleme yapmıyorum. Eklenmeli mi, yoksa blok yalnız sırlar ve makineye özgü dosyalar için mi kalsın?
- Görev 3: `JobWorker`'ın git çağrı yerleri (`RecoverAsync` ~151, `TrySaveWipAsync` ~611) yalnız `GitException` yakalıyor. Açılış kurtarmasında git `ProcessContainmentException` atarsa (`EnterSelf` başarılı olduktan sonra `Add` hatası; olası değil) arka plan servisi düşer ve köprü kapanır. Davranış fail-closed (iş önceden `failed` olmuş), ama plan `JobWorker`'ı değiştirmiyor. Yakalanmalı mı, yoksa kapanma doğru davranış mı?
- Görev 1 Step 6: `--safe-mode` altında `--settings` ile `deny` kuralı çalışıyor, hook çalışmıyor. F0-2 tasarımı için kayıt.
