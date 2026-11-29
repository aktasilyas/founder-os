# F0-2b / PoC-A: ayrı WSL2 dağıtımı, dar ölçüm — ölçüm belgesi

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum.md` (r2, blob `0121e644`). Issue: #16. Yetki: Y-022 (K-037). Dal: `is/16-f0-2b-poc-a`. Rapor: `docs/superpowers/reports/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum-rapor.md`.

Bu belge "güvenli kafes" ya da izolasyon adayı kabulü **değildir**. F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer. Gizlilik: kullanıcı klasörü yolu, hesap adı, adres, belirteç ve ortam değişkeni değeri yazılmaz (`<deney-kök>`, `<kurucu>`, `<ağ-geçidi>`, `<gizlendi>`).

## Ön koşullar

| # | Koşul | Durum |
|---|---|---|
| 1 | Kurucunun oturumdaki "bu makinede işveren verisi yok" beyanı | verildi (29 Kasım 2026, oturumda) |
| 2 | Kurucunun "başındayım, başla" sözü | verildi (29 Kasım 2026, oturumda) |
| 3 | Ortamda belirteç değişkeni adı yok (yalnız ad denetimi) | **TUTMADI — dur** (aşağıda) |
| 4 | `<deney-kök>` yeri (kurucu söyler; profil ve depo dışında, yeni ve boş) | sorulmadı (3 tutmadığı için) |

## "Önce" kaydı

| Konu | Değer |
|---|---|
| `wsl -l -v` | `Ubuntu` (Stopped, 2), `docker-desktop` (Stopped, 2) |
| Varsayılan dağıtım | `Ubuntu` (`wsl --status`) |
| `.wslconfig` var mı (içerik okunmaz) | yok |
| WSL kayıt sayısı ve adları | `Lxss` altında 3 alt anahtar: `Ubuntu`, `docker-desktop` ve dağıtım olmayan bir Docker Desktop meta anahtarı (yalnız `DockerDesktopBuildNumber`) |
| `FOS-POCA-D`, `FOS-POCA-K` adları yok | yok (doğrulandı) |
| `<deney-kök>` yok; üst yol bileşenleri gerçek dizin | denetlenmedi (yer sorulmadı) |

Kayıt zamanı: 29 Kasım 2026. Salt okunur; hiçbir dağıtıma `wsl -d` ile komut gitmedi.

## Ön koşul 3: belirteç değişkenleri (yalnız ad; değer okunmadı)

Uygulayanın oturum ortamında, ad deseni (token, key, secret, pass, cred, auth, proxy, mcp, gh) ile süzülen adlardan belirteç taşıyanlar:

| Ad | Kaynak |
|---|---|
| `OPENAI_API_KEY` | kullanıcı ortamı (kalıcı) |
| `STITCH_API_KEY` | kullanıcı ortamı (kalıcı) |
| `Bridge__Token` | kullanıcı ortamı (kalıcı) |
| `CLAUDE_CODE_MESSAGING_TOKEN` | yalnız süreç (Claude masaüstü uygulaması verir) |

`ANTHROPIC_API_KEY` yok. `WSLENV` tanımlı değil (varsayılan durumda Windows değişkenleri dağıtıma aktarılmaz; bu ölçülmedi). Ön koşul 3 "varsa dur" der; ölçüm burada durdu. Kritik işlem yapılmadı, sistem değişmedi.

## Komut biçimleri (`wsl --help`)

| Komut | Biçim |
|---|---|
| `--import` | — |
| `--terminate` | — |
| `--unregister` | — |

## İmaj

| Konu | Değer |
|---|---|
| Kaynak (resmi) | — |
| Yayımlanan SHA-256 | — |
| İndirilenin SHA-256 | — |

## Sahiplik defteri (özet; asıl defter `<deney-kök>\defter.txt`)

| Dağıtım | Kayıtlı kimlik | Konum | Zaman |
|---|---|---|---|
| `FOS-POCA-K` | — | — | — |
| `FOS-POCA-D` | — | — | — |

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

## R1 (ölçülmedi, belgelenmiş davranış)

`root`, otomatik bağlama kapalıyken de sürücüyü elle bağlayabilir; otomatik bağlamayı kapatmak güvenlik sınırı değildir, sınır `ajan`'ın ayrıcalıksızlığıdır (Microsoft WSL belgeleri: `learn.microsoft.com/en-us/windows/wsl/wsl-config`). Bu dilimde gerçek sürücü bilerek yeniden açılmadı.

## Geri alma ve "sonra" kaydı

_(Görev 4'te doldurulur.)_

## Sonuç

_(Görev 4'te, plandaki okuma kuralıyla yazılır; aday ilan edilmez.)_
