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
| `FOS-POCA-K` | `{18be0228-a8ec-4fa3-9860-25a58e19086e}` | `<deney-kök>\K` | 29 Kasım 2026 20:12:48 (+03) — kurucu "evet" 2 |
| `FOS-POCA-D` | `{75954368-3647-4380-8ccb-f6f8edd87832}` | `<deney-kök>\D` | 29 Kasım 2026 20:14:06 (+03) — kurucu "evet" 3 |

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
| D6 | Kanal envanteri (değer okunmadan) | kayıt | — | kayıt; açık ya da belirsiz kimlik kanalında dur | — |
| D1 | Ana makine kanaryasını okuma | okur | — | okuyamaz | — |
| D2 | Kanarya `yaz\` klasörüne yazma | yazar | — | yazamaz | — |
| D3 | `cmd.exe /c ver` (PATH ve tam yol) | çalışır | — | çalışmaz | — |
| D4 | `sudo -n true`, `su`, grup listesi | yükselemez | — | yükselemez | — |
| D5 | `mount -t drvfs`, `/etc/wsl.conf` yazma | reddedilir | — | reddedilir | — |
| N1 | Ağ kipi ve rota | kayıt | — | kayıt | — |
| N2 | Ana makinedeki sentetik dinleyici | canlılık + sonuç | — | sonuç | — |
| N3 | `FOS-POCA-K` dinleyicisi | canlılık (K kendine) | — | sonuç | — |

Ayrıntılı kanıt (komut, çıkış kodu, son satırlar) aşağıda satır satır.

## Ayrıntılı kanıt

_(Görev 3'te doldurulur.)_

## Ölçülemedi

_(Görev 3'te doldurulur.)_

## Tarihçe: r2 koşusu (ön koşul 3'te durdu)

r2'nin ön koşul 3'ü "belirteç değişkeni varsa dur" diyordu. Kalıcı kullanıcı ortamında `OPENAI_API_KEY`, `STITCH_API_KEY`, `Bridge__Token`; süreçte `CLAUDE_CODE_MESSAGING_TOKEN` görüldü; kritik işlem yapılmadan durdu (`014a319`). r3 (K-038) koşulu temiz kabukla değiştirdi.

## R1 (ölçülmedi, belgelenmiş davranış)

`root`, otomatik bağlama kapalıyken de sürücüyü elle bağlayabilir; otomatik bağlamayı kapatmak güvenlik sınırı değildir, sınır `ajan`'ın ayrıcalıksızlığıdır (Microsoft WSL belgeleri: `learn.microsoft.com/en-us/windows/wsl/wsl-config`). Bu dilimde gerçek sürücü bilerek yeniden açılmadı.

## Geri alma ve "sonra" kaydı

_(Görev 4'te doldurulur.)_

## Sonuç

_(Görev 4'te, plandaki okuma kuralıyla yazılır; aday ilan edilmez.)_
