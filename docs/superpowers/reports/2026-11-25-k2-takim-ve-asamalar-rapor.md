# K2 takım ve aşamalar — rapor

Plan: `docs/superpowers/plans/2026-11-25-k2-takim-ve-asamalar.md`

## Durum

**Sürüyor — Görev 1 bitti.**

## Kaldığı yer

- Son biten: Görev 1 (koşu yalıtımı, süreç bağlama, geliştirici izinleri). Commit: `feat(bridge): isolate runs and bind child processes to the bridge`.
- Sıradaki: Görev 2 (aşamalar, proje kaydı ve şema v2).
- Yarım kalan: yok.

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

## Ertelenen bulgular

- **Salt-okunur komutlar kuralsız izinli:** `git status`, `git log` benzeri, `ls`, `cat`, `echo`, `which`, `head`/`tail` geliştiricide `--allowedTools`'ta olmadan çalışıyor (Claude Code bunları güvenli sayıyor). Klasör dışını okuma (`cat ../x`) ve yazma reddedildi. Plan "`git` reddedilir" diyor; yazan `git` komutları reddediliyor, okuyanlar değil. Görev 4'te ajanın `git status` görmesi sorun mu, mimar karar versin.
- `flutter *` kuralı her `flutter` alt komutunu açıyor (`flutter pub add`, `flutter pub get` ağa çıkar, `flutter create` vb.). Plan bunu istiyor; paket ekleme yasağı yalnız rol dosyasında.
- Hiçbir yalıtım kipinde çalışma klasöründeki `AGENTS.md` sistem istemine kendiliğinden girmiyor; rollerin onu `Read` ile okuması gerekiyor (geliştirici koşusu ilk komutta okudu).
- `Bash` aracı Git Bash'e dayanıyor. Git Bash olmayan bir makinede araç adı farklı olabilir (`PowerShell`); şimdilik yalnız bu makine.
- Süreç başlatıldıktan sonra Job Object'e ekleniyor; arada çok kısa bir an var (çocuğun o an torun başlatması pratikte beklenmez). Askıda başlatma (`CREATE_SUSPENDED`) .NET `Process` ile mümkün değil.

## İlyas'tan beklenen

- Yok (Görev 1 için). İstersen `C:\FounderOS\projeler\k2-surec-deneme` deneme klasörünü ve veritabanındaki iki deneme işini silebilirsin; zararsızlar.

## Mimara sorular

1. Salt-okunur `git` komutları (`git status`, `git log`, `git diff`) geliştiricide izinli kalabilir mi, yoksa `--disallowedTools`'a `Bash(git *)` eklensin mi? (Eklenirse `flutter --version && git status` gibi bileşik komutların da reddedilmesi beklenir; bu denenmedi.)
2. `--restricted` sabit komuta eklendi (klasör dışına yazmayı yalnız o durduruyor). `bridge/AGENTS.md` kural 10 ve plan Global Constraints'teki bayrak listesi buna göre güncellensin mi?
