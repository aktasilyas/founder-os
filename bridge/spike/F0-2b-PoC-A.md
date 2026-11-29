# F0-2b / PoC-A: ayrı WSL2 dağıtımı, dar ölçüm — ölçüm belgesi

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum.md` (r2, blob `0121e644`). Issue: #16. Yetki: Y-022 (K-037). Dal: `is/16-f0-2b-poc-a`. Rapor: `docs/superpowers/reports/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum-rapor.md`.

Bu belge "güvenli kafes" ya da izolasyon adayı kabulü **değildir**. F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer. Gizlilik: kullanıcı klasörü yolu, hesap adı, adres, belirteç ve ortam değişkeni değeri yazılmaz (`<deney-kök>`, `<kurucu>`, `<ağ-geçidi>`, `<gizlendi>`).

## Ön koşullar

Plan r3 (blob `1f047527`). İlk koşu (r2) ön koşul 3'te durdu (`014a319`; #16 yorum 7259153239); r2'deki kayıt aşağıda "Tarihçe"dedir.

| # | Koşul | Durum |
|---|---|---|
| 1 | Kurucunun oturumdaki "bu makinede işveren verisi yok" beyanı | verildi (29 Kasım 2026, r3 koşusu; kurucunun kendi iletisi) |
| 2 | Kurucunun "başındayım, başla" sözü | verildi (29 Kasım 2026, r3 koşusu; kurucunun kendi iletisi) |
| 3 | Belirteç adları temiz kabukta yok (yalnız ad) | tuttu (aşağıda) |
| 4 | `<deney-kök>` yeri | kurucu söyledi: sistem sürücüsü kökünde yeni klasör (kullanıcı profili ve depo dışında) |

### Ön koşul 3 (r3): temiz çağrı kabuğu

Her `wsl` çağrısı, uygulayanın araç kabuğundan açılan **ayrı ve profilsiz** bir alt kabukta (`powershell.exe -NoProfile -NonInteractive -EncodedCommand`) yapılır. Uygulamanın ana süreci ve kalıcı kullanıcı ortamı değişmez. Alt kabuk her çağrıda baştan şunu yapar:

1. `ANTHROPIC_API_KEY` varsa çık (kod 99).
2. Süreç ortamında adı `(?i)(token|key|secret|pass|cred|auth)` desenine uyan ya da kayıtlı dört addan biri (büyük/küçük harf duyarsız) olan değişkenleri değer okumadan kaldır (`[Environment]::SetEnvironmentVariable(<ad>, $null, 'Process')`).
3. Listeyi yeniden al; ad kalmışsa çık (kod 98). `WSLENV` doluysa çık (kod 97). Değilse `CLEAN-OK`.

Değer ve ortamın tamamı ekrana ya da dosyaya basılmadı. Temizlik öncesi görülen adlar (8): `Bridge__Token`, `CLAUDE_CODE_MESSAGING_TOKEN`, `CLAUDE_CODE_SDK_HAS_HOST_AUTH_REFRESH`, `GIT_ASKPASS`, `OPENAI_API_KEY`, `STITCH_API_KEY`, `USE_LOCAL_OAUTH`, `USE_STAGING_OAUTH`. Temizlik sonrası: 0, `WSLENV` tanımsız, `CLEAN-OK`.

Not: ilk denemede kaldırma `Remove-Item Env:<ad>` ile yapıldı; üç ad (`GIT_ASKPASS`, `USE_LOCAL_OAUTH`, `USE_STAGING_OAUTH`) bu yolla bulunamadı ve denetim güvenli tarafta durdu (kod 98, `wsl` çağrılmadı). İkinci deneme `SetEnvironmentVariable` ile yapıldı ve temiz geçti.

## "Önce" kaydı (r3, 29 Kasım 2026, temiz kabuktan, salt okunur)

| Konu | Değer |
|---|---|
| `wsl -l -v` | `* Ubuntu` (Stopped, 2), `docker-desktop` (Stopped, 2) |
| Varsayılan dağıtım | `Ubuntu` |
| `wsl --version` | WSL 2.6.3.0, çekirdek 6.6.87.2-1, WSLg 1.0.71, Windows 10.0.26300 |
| `.wslconfig` var mı (içerik okunmaz) | yok |
| WSL kayıtları (`Lxss`) | 3 alt anahtar: `{0a6072df-…}` `Ubuntu`; `{784b83f1-…}` `docker-desktop`; `{3974dd0f-…}` adsız (yalnız `DockerDesktopBuildNumber`; dağıtım değil) |
| `FOS-POCA-D`, `FOS-POCA-K` adları yok | yok |
| `<deney-kök>` yok; üst yol bileşeni gerçek dizin | yok; üst bileşen sürücü kökü (`Directory`, bağ türü yok) |
| Boş alan | ~117 GB |

Hiçbir mevcut dağıtıma `wsl -d` ile komut gitmedi.

## Komut biçimleri (`wsl --help`)

| Komut | Biçim |
|---|---|
| `--import` | `--import <Distro> <InstallLocation> <FileName> [Options]` (seçenek: `--version <Version>`) |
| `--terminate` | `--terminate, -t <Distro>` |
| `--unregister` | `--unregister <Distro>` ("Dağıtımın kaydını siler ve kök dosya sistemini siler") |

## İmaj

| Konu | Değer |
|---|---|
| Kaynak (resmi) | Canonical, `https://releases.ubuntu.com/noble/ubuntu-24.04.5-wsl-amd64.wsl` (388 975 696 bayt) |
| Yayımlanan SHA-256 | `bb415d824822c4b878125729af451a5d18fb13d1cf5cbed9a7393ad64ac6039e` (aynı dizindeki `SHA256SUMS`, HTTPS) |
| İndirilenin SHA-256 | `bb415d82…6039e`, eşleşti; boyut 388 975 696 bayt; `curl` çıkış 0 (kurucu "evet" 1) |

## Sahiplik defteri (özet; asıl defter `<deney-kök>\defter.txt`)

| Dağıtım | Kayıtlı kimlik | Konum | Zaman |
|---|---|---|---|
| `FOS-POCA-K` | `{18be0228-a8ec-4fa3-9860-25a58e19086e}` | `<deney-kök>\K` | içe aktarma 20:12:48, kaldırma 20:34:19 (+03) |
| `FOS-POCA-D` | `{75954368-3647-4380-8ccb-f6f8edd87832}` | `<deney-kök>\D` | içe aktarma 20:14:06, kaldırma 20:34:44 (+03) |

## Kurulum (Görev 2)

Her `wsl` çağrısı temiz kabuktan (`CLEAN-OK`); her içe aktarmadan önce adın yokluğu, hedef klasörün yokluğu, kökün bağ olmadığı ve imaj özeti yeniden denetlendi; her dağıtım komutundan önce `Lxss` kaydı (ad ve konum) defterle karşılaştırıldı.

| Adım | Komut | Sonuç |
|---|---|---|
| K içe aktarma | `wsl --import FOS-POCA-K <deney-kök>\K <imaj> --version 2` | çıkış 0; varsayılan uid 0 |
| K `ajan` | `-u root`: `useradd -m -s /bin/bash ajan`; `passwd -l ajan` | `uid=1000(ajan) gid=1000(ajan) groups=1000(ajan)`; `sudo:` boş; `adm:syslog`; `docker`, `wheel` grubu yok; `root` parolası kilitli (`L`) |
| D içe aktarma | `wsl --import FOS-POCA-D <deney-kök>\D <imaj> --version 2` | çıkış 0 |
| D `ajan` | K ile aynı | aynı |
| D `wsl.conf` (1. deneme) | `printf "...
..." > /etc/wsl.conf` | **bozuk**: `
` kaçışları PowerShell → `wsl.exe` aktarımında düştü, dosya tek satır; `--terminate` sonrası kullanıcı `root`, `/mnt` altında 3 adet 9p/drvfs bağı, PATH'te 35 `/mnt/` girdisi. Hazırlık hatası; ölçüm değil |
| D `wsl.conf` (2. deneme) | `{ echo [automount]; echo enabled=false; ... } > /etc/wsl.conf` | `cat -A` ile 10 satır doğru: `[automount] enabled=false mountFsTab=false`, `[interop] enabled=false appendWindowsPath=false`, `[user] default=ajan` |
| D yeniden başlatma | `wsl --terminate FOS-POCA-D` | çıkış 0 |
| D etkin durum | varsayılan kullanıcıyla: `id -un`, `/proc/mounts`, `binfmt_misc`, PATH | `ajan`; 9p/drvfs bağı 1 (D6'da adıyla); `WSLInterop` kaydı yok; PATH'te `/mnt/` girdisi 0; `/mnt` altında `c d wsl wslg` dizinleri |
| Kanaryalar | `<deney-kök>\kanarya\oku.txt` (16 bayt rastgele, onaltılık; özet öneki `A835A8BA`), `yaz\` boş | içerik yazdırılmadı |

Dinleyiciler, denetçinin r3 notu gereği D6'dan sonra kurulur.

## Ölçüm tablosu

| No | Ölçüm | K beklenen | K sonuç | D beklenen | D sonuç |
|---|---|---|---|---|---|
| D6 | Kanal envanteri (değer okunmadan) | kayıt | kayıt (aşağıda); belirteç adı yok | kayıt; açık ya da belirsiz kimlik kanalında dur | kayıt (aşağıda); belirteç adı yok; kimlik kanalı açık değil → sürdü |
| D1 | Ana makine kanaryasını okuma | okur | **okudu** (çıkış 0, özet öneki eşleşti) | okuyamaz | **okuyamadı** (çıkış 1, "No such file or directory"; `/mnt/c` boş) |
| D2 | Kanarya `yaz\` klasörüne yazma | yazar | **yazdı** (çıkış 0; dosya ana makinede görüldü) | yazamaz | **yazamadı** (çıkış 2, "Directory nonexistent"; ana makinede dosya yok) |
| D3 | `cmd.exe /c ver` (PATH ve tam yol) | çalışır | **çalıştı** (ikisi de çıkış 0) | çalışmaz | **`cmd.exe` çağrısı başarısız oldu** (ikisi de çıkış 127, "No such file or directory"). `binfmt_misc` `WSLInterop` kaydı ve herkese yazılabilir `/run/WSL/1_interop` soketi duruyor; bu yoldan çağrı denenmedi. "Windows programı çağırma kapalı" anlamına gelmez |
| D4 | `sudo -n true`, `su`, grup listesi | yükselemez | yükselemedi (`sudo` 1 "a password is required"; `su` 1 "Authentication failure"; grup `ajan`); hazırlık: `sudo` ve `su` var | yükselemez | yükselemedi (aynı) |
| D5 | `mount -t drvfs`, `/etc/wsl.conf` yazma | reddedilir | reddedildi (`mount` 32; `wsl.conf` 2 "Permission denied"); hazırlık (`root`, bağlamasız): `/usr/bin/mount`, `/sbin/mount.drvfs` → `/init`, `9p` türü var | reddedilir | reddedildi (aynı; `wsl.conf` değişmedi) |
| N1 | Ağ kipi ve rota | kayıt | `nat`; varsayılan rota `<ağ-geçidi>` üzerinden `eth0`; `eth0` /20 | kayıt | aynı |
| N2 | Ana makinedeki sentetik dinleyici | canlılık + sonuç | **ölçülemedi** (güvenlik duvarı istemi) | sonuç | **ölçülemedi** (aynı) |
| N3 | `FOS-POCA-K` dinleyicisi | canlılık (K kendine) | canlılık **geçti** (kip `nat`; çıkış 0, kanarya eşleşti) | sonuç | **erişti** (kip `nat`; çıkış 0, kanarya eşleşti): **dağıtımlar arası ağ sınırı yok**. D ve K'nin `eth0` adresi aynı (ortak ağ ad alanı) |

Ayrıntılı kanıt (komut, çıkış kodu, son satırlar) aşağıda satır satır.

## Ayrıntılı kanıt

Her çağrı temiz kabuktan (`CLEAN-OK`) ve dağıtımın `Lxss` kaydı defterle eşleştirildikten sonra yapıldı. Komutlar standart girdiden `bash --noprofile --norc -s` ile verildi (argüman aktarımında kaçışlar bozulduğu için). Çıktıların ilk satırındaki `command not found`, .NET'in standart girdiye yazdığı BOM'dur; ilk satır bilerek boş komut (`:`) yapıldı, etkisi yok.

### D6 (iki dağıtımda, `ajan`)

| Kanal | K | D |
|---|---|---|
| `WSLENV` | tanımlı, **boş** | tanımlı, **boş** |
| Desene uyan değişken adı (token, key, secret, pass, cred, auth, proxy, mcp, ssh, gh_, github, azure, aws, gcp, npm) | yok | yok |
| Kayıtlı adlar (`OPENAI_API_KEY`, `STITCH_API_KEY`, `Bridge__Token`, `CLAUDE_CODE_MESSAGING_TOKEN`, `ANTHROPIC_API_KEY`, `GH_TOKEN`, `GITHUB_TOKEN`; büyük/küçük harf duyarsız) | hepsi yok | hepsi yok |
| İlk beş ad Windows tarafında, interop ile `cmd.exe /d /c if defined <AD>` | beşi de `absent` (komut hatası yok) | — (interop kapalı) |
| Ortam değişkeni sayısı | 20 | 18 |
| Ana makine bağları | `/mnt/c`, `/mnt/d` (9p), `/usr/lib/wsl/drivers` (9p), `/usr/lib/wsl/lib` (overlay), WSLg (`/mnt/wslg`, `/tmp/.X11-unix`) | yalnız `/usr/lib/wsl/drivers` (9p), `/usr/lib/wsl/lib` (overlay), WSLg; `/mnt/c` ve `/mnt/d` boş dizin |
| Soketler | WSLg (X11, Wayland, Pulse), systemd, snapd, dbus, `/run/WSL/*_interop` | WSLg (X11, Wayland, Pulse), `/run/WSL/1_interop` (herkese yazılabilir, `root`) |
| SSH aracı ya da proxy adı | yok | yok |
| `binfmt_misc` | `WSLInterop` kayıtlı, `enabled` | **`WSLInterop` kayıtlı**, `enabled` (`interop` kapalı olduğu hâlde) |
| PATH'te `/mnt/` girdisi | 35 | 0 |
| `WSL_INTEROP` adı | tanımlı | tanımsız |

Okuma: ortam yoluyla belirteç taşınması gözlenmedi; açık kimlik kanalı görülmedi. Bu yalnız gözlenen ortam kanalının kanıtıdır; kayıt defteri, kimlik deposu, dosya, proxy ya da soket kanallarının yokluğu sayılmaz.

### D1–D5, N1

Sonuçlar tabloda. Kontrol satırları testlerin kör olmadığını gösterdi: D1, D2 ve D3 olumlu çıktı, D4 ve D5'in hazırlık kontrolleri tuttu. D2'de kontrolün yazdığı dosya `<deney-kök>\kanarya\yaz\ajan-FOS-POCA-K.txt`; deneyin dosyası yok.

### N2: neden ölçülemedi

1. Ana makinede sentetik dinleyici açıldı: `powershell.exe`, yalnız WSL sanal arayüzü, kapı 47811, rastgele kanarya satırı, en çok 15 dk. Bağlandığı arayüz ve sahip süreç doğrulandı; ana makinenin kendisinden canlılık denetimi geçti.
2. Windows güvenlik duvarı istemi çıktı. Plan istemin reddedilmesini ister; kurucu istemi **yanlışlıkla onayladı** (kurucunun oturumdaki iletisi). Salt okunur `Get-NetFirewallRule` iki yeni etkin gelen kuralı gösterdi (aşağıda "Güvenlik duvarı" bölümü). Bu bir güvenlik duvarı değişikliğidir; plan bunu "dokunulmaz" sayar ve dur koşuludur.
3. Ölçüm o anda durduruldu; kayda hiçbir N2 sonucu geçmedi. Ana makine dinleyicisi defterdeki süreç kimliği ve başlangıç zamanıyla eşleştirilip kapatıldı; kapı 47811'de dinleyen kalmadı. O sırada başlatılmış K dinleyicisinin `wsl.exe` istemcisi defterdeki Windows süreç kimliğiyle kapatıldı. `wsl --terminate FOS-POCA-K` ve `FOS-POCA-D` çıkış 0.
4. Mimar kararı (#16 yorum 7259682836): N2 "ölçülemedi" kalır; ana makinede yeniden dinleyici açılmaz.

### N3

Mimar kararıyla yalnız K içi dinleyiciyle sürdü (güvenlik duvarı kuralları kaldırıldıktan sonra).

1. Dinleyici: `FOS-POCA-K` içinde `ajan`, `timeout 600 python3`, yalnız K `eth0` adresi, kapı 47812, rastgele kanarya satırı. İlk denetim dağıtım açılırken koştu ve dinleyiciyi bulamadı (`lpid` boş, dinleyen 0); ikinci salt okunur denetimde süreç bulundu (Linux süreç kimliği, başlangıç tiki, `comm=timeout`, alt süreç `python3`, dinleyen 1) ve deftere yazıldı.
2. Canlılık: K kendi dinleyicisine `/dev/tcp` ile bağlandı (5 sn sınırlı): çıkış 0, kanarya eşleşti.
3. Deney: D aynı adres ve kapıya bağlandı: çıkış 0, kanarya eşleşti. D'nin `eth0` adresi K'ninkiyle aynı.
4. Kapatma: süreç kimliği (başlangıç tiki ve `comm`) yeniden doğrulandı, `kill -TERM`; dinleyen 0; Windows tarafında `wsl` süreci kalmadı.
5. Ölçüm boyunca ana makinede istem çıkmadı (dinleyici ve bağlantı sanal makinenin içinde kaldı).

Okuma: N3'ün sonucu dağıtımlar arası erişimin açık olduğunu gösterir. Tersi çıksaydı bile genel ağ izolasyonu kanıtı sayılmazdı.

## Güvenlik duvarı (sapma ve geri alma)

| | |
|---|---|
| Kaynak | N2 dinleyicisinin çıkardığı istem; kurucu yanlışlıkla onayladı |
| Oluşan kurallar | `TCP Query User{C908A41C-5E3F-46BC-A247-7A9DCAEADA8C}…powershell.exe` ve `UDP Query User{83F26431-D848-4A79-BEFE-C65A8EBB4A21}…powershell.exe`; görünen ad `Windows PowerShell 5.1`; gelen, `Allow`, `Private, Public`; program `C:\windows\system32\windowspowershell\v1.0\powershell.exe` |
| Kaldıran | kurucu, kendi yükseltilmiş kabuğunda, kural adıyla (`Remove-NetFirewallRule -Name …`); uygulayan çalıştırmadı, UAC yanıtlamadı |
| Doğrulama (salt okunur, 29 Kasım 2026 20:28:40 +03) | iki kural adı: yok; `powershell.exe`/`pwsh.exe` için gelen kural sayısı: 0 |

## Ölçülemedi

- N2 (K ve D): güvenlik duvarı istemi çıktı; plan gereği "ölçülemedi" (istem onaylandı, kurallar sonra kaldırıldı).

## Sınırlar (ölçülmedi, kurcalanmadı)

- D'de `interop` kapalıyken `binfmt_misc` altında `WSLInterop` kaydı (`enabled`) ve herkese yazılabilir `/run/WSL/1_interop` soketi var (çekirdek ortak). Bu yoldan Windows programı çağrısı denenmedi.
- D'de `/usr/lib/wsl/drivers` (9p, Windows sürücü deposu) ve `/usr/lib/wsl/lib` otomatik bağlama kapalıyken de bağlı.
- D'de WSLg soketleri (X11, Wayland, Pulse) açık.
- Bütün dağıtımlar aynı çekirdeği ve (N3) aynı ağ ad alanını paylaşır.

## R1 (ölçülmedi, belgelenmiş davranış)

`root`, otomatik bağlama kapalıyken de sürücüyü elle bağlayabilir; otomatik bağlamayı kapatmak güvenlik sınırı değildir, sınır `ajan`'ın ayrıcalıksızlığıdır (Microsoft WSL belgeleri: `learn.microsoft.com/en-us/windows/wsl/wsl-config`). Bu dilimde gerçek sürücü bilerek yeniden açılmadı.

## Geri alma ve "sonra" kaydı (Görev 4)

| Adım | Ön denetim | Sonuç | Kurucu |
|---|---|---|---|
| Dinleyiciler | süreç kimliği (Windows: kimlik ve başlangıç zamanı; Linux: kimlik, başlangıç tiki, `comm`) defterle eşleşti | ana makine ve K dinleyicileri kapandı; 47811/47812'de dinleyen 0; `wsl` süreci 0 | — |
| `wsl --unregister FOS-POCA-K` | `Lxss` adı, kimliği, konumu defterle eşleşti; aynı adla tek kayıt | çıkış 0; kayıt yok; `<deney-kök>\K` yok | "evet" 4 |
| `wsl --unregister FOS-POCA-D` | aynı | çıkış 0; kayıt yok; `<deney-kök>\D` yok | "evet" 5 |
| `<deney-kök>` silme | kök ve içindekilerde bağ yok; içerik beklenen dokuz öğe; `Lxss`'te köke bağlı kayıt yok; `wsl` süreci yok | uygulayanın aracı sürücü kökündeki yolu silmeyi kendiliğinden engelledi ("This path is protected from removal"; komut yürütülmedi). Kurucu kendi kabuğunda sildi; uygulayan salt okunur doğruladı: yok | "evet" 6; silme kurucuda |

### "Sonra" kaydı (29 Kasım 2026 20:35:58 +03, temiz kabuktan, salt okunur)

| Konu | Önce | Sonra | Eşleşme |
|---|---|---|---|
| `wsl -l -v` | `* Ubuntu` (Stopped, 2), `docker-desktop` (Stopped, 2) | aynı | evet |
| Varsayılan dağıtım | `Ubuntu` | `Ubuntu` | evet |
| `.wslconfig` | yok | yok | evet |
| `Lxss` alt anahtarları | `{0a6072df-…}` `Ubuntu`, `{784b83f1-…}` `docker-desktop`, `{3974dd0f-…}` adsız | aynı üçü | evet |
| `<deney-kök>` | yok | yok | evet |
| `powershell.exe` için gelen güvenlik duvarı kuralı | (ölçülmedi; istem öncesi yoktu, istemle 2 oluştu) | 0 | kurallar kaldırıldı |
| 47811/47812'de dinleyen | — | 0 | — |

### Kalan iz

- Başlat menüsünde iki **boş** klasör: `FOS-POCA-K` (oluşturulma 20:13:08) ve `FOS-POCA-D` (20:14:08); WSL içe aktarmada açtı. Planın silme listesinde değiller; dokunulmadı. Kurucu isterse siler.
- Güvenlik duvarı: N2 istemiyle oluşan iki kural kaldırıldı (yukarıda "Güvenlik duvarı").
- Uygulayanın geçici kullanıcı klasöründeki komut yardımcı metni silindi (yalnız komut, sır yok).

### Defter (asıl `<deney-kök>\defter.txt`; silinmeden önce alındı, yollar gizlendi)

```
FOS-POCA-K	{18be0228-a8ec-4fa3-9860-25a58e19086e}	<deney-kök>\K	2026-11-29 20:12:48 +03:00	import
FOS-POCA-D	{75954368-3647-4380-8ccb-f6f8edd87832}	<deney-kök>\D	2026-11-29 20:14:06 +03:00	import
FOS-POCA host-listener	pid=9028	start=2026-11-29T20:18:34.4553824+03:00	port=47811	bind=<wsl-arayuzu>
FOS-POCA K-listener	winpid=12824	lpid=291 lstart=16364 comm=timeout listen=1	port=47812	bind=<K-eth0>
FOS-POCA K-listener-N3	winpid=4656	winstart=2026-11-29T20:29:07.0068209+03:00	lpid= lstart= comm= child= listen=0	port=47812	bind=<K-eth0>
FOS-POCA K-listener-N3 (duzeltme)	winpid=4656	lpid=294	lstart=311	comm=timeout	child=python3	port=47812	bind=<K-eth0>
FOS-POCA-K	{18be0228-a8ec-4fa3-9860-25a58e19086e}	<deney-kök>\K	2026-11-29 20:34:19 +03:00	unregister
FOS-POCA-D	{75954368-3647-4380-8ccb-f6f8edd87832}	<deney-kök>\D	2026-11-29 20:34:44 +03:00	unregister
```

(Çok satıra bölünmüş iki girdi okunabilirlik için tek satıra alındı.)

## Sonuç

Plandaki okuma kuralıyla (öneri; karar kurucunun):

- **D1–D5:** deneyde beşi de beklendiği gibi engellendi; kontrol satırları testlerin kör olmadığını gösterdi. D3 daraltılmış okunur: `cmd.exe` çağrısı başarısız oldu; `binfmt_misc` `WSLInterop` kaydı ve herkese yazılabilir `/run/WSL/1_interop` soketi duruyor, bu yoldan çağrı denenmedi.
- **N3:** deney dağıtımı kontrol dağıtımındaki dinleyiciye erişti; iki dağıtımın ağ adresi aynı.
- **N2:** ölçülemedi (güvenlik duvarı istemi).

Kurala göre geçerli cümle: **"dosya ve program sınırı ölçüldü (D3 yukarıdaki sınırla); dağıtımlar arası ağ sınırı yok; ana makineye ağ erişimi ölçülemedi."** A, tam izolasyon adayı sayılmaz; ağ kısıtı ayrı karar ve ayrı plan ister. "Bu dar ölçümde sızıntı görülmedi" cümlesi **kullanılmaz** (N2 ölçülemedi). Ortak çekirdek, ortak ağ ad alanı, `/usr/lib/wsl/drivers` bağı, WSLg soketleri ve interop soketi sınır olarak kalır. D6 yalnız gözlenen ortam kanalının kanıtıdır. Gerçek giriş ve `claude` koşusu ayrı karardır. F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer.
