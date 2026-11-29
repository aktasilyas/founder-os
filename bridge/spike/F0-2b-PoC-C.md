# F0-2b / PoC-C: yerel tam sanal makine, ağ kapalı dar ölçüm — ölçüm belgesi

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-c-tam-sanal-makine.md` (r3, blob `c616bcd5`). Issue: #16. Yetki: Y-024 (K-040). Dal: `is/16-f0-2b-poc-c`. Rapor: `docs/superpowers/reports/2026-11-29-f0-2b-poc-c-tam-sanal-makine-rapor.md`.

Bu belge izolasyon adayı kabulü **değildir**; **ağ sınırı ölçülmez**. F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer. Gizlilik: kullanıcı klasörü yolu, hesap adı, adres, parola, belirteç ve ortam değişkeni değeri yazılmaz (`<deney-kök>`, `<kurucu>`, `<gizlendi>`).

## Ön koşullar

| # | Koşul | Durum |
|---|---|---|
| 1 | Kurucunun "başındayım, başla" sözü | verildi (29 Kasım 2026; kurucunun bu oturumdaki kendi iletisi). İşveren verisi beyanı K-040'ta kayıtlı; değişiklik bildirilmedi |
| 2 | Belirteç adları temiz kabukta yok (yalnız ad) | tuttu (aşağıda) |
| 3 | "Önce" kaydı, kimlikleriyle | alındı (aşağıda) |
| 4 | `<deney-kök>` yeri | bekleniyor |

### Ön koşul 2: temiz çağrı kabuğu (PoC-A r3 kuralı)

Her `wsl` ve `VBoxManage` çağrısı, uygulayanın araç kabuğundan açılan ayrı ve profilsiz alt kabukta (`powershell.exe -NoProfile -NonInteractive -EncodedCommand`) yapılır. Alt kabuk her çağrıda: `ANTHROPIC_API_KEY` varsa çıkar (99); adı `(?i)(token|key|secret|pass|cred|auth)` desenine uyan ya da kayıtlı dört addan biri olan değişkenleri değer okumadan `SetEnvironmentVariable(<ad>, $null, 'Process')` ile kaldırır; ad kalmışsa çıkar (98); `WSLENV` doluysa çıkar (97); değilse `CLEAN-OK`.

Temizlik öncesi görülen adlar (8): `Bridge__Token`, `CLAUDE_CODE_MESSAGING_TOKEN`, `CLAUDE_CODE_SDK_HAS_HOST_AUTH_REFRESH`, `GIT_ASKPASS`, `OPENAI_API_KEY`, `STITCH_API_KEY`, `USE_LOCAL_OAUTH`, `USE_STAGING_OAUTH`. `ANTHROPIC_API_KEY` yok. İlk çağrıda `CLEAN-OK`, çıkış 0.

## "Önce" kaydı (29 Kasım 2026, salt okunur)

| Konu | Değer |
|---|---|
| Kurulu programlarda `VirtualBox` | 0 (üç Uninstall anahtarı; toplam 208 program adı) |
| `VBox*` hizmet | 0 (toplam 293 hizmet) |
| `VBox` geçen sürücü (`Win32_SystemDriver`) | 0 (toplam 435 sürücü) |
| `VirtualBox` geçen aygıt (PnP) | 0 |
| `Program Files\Oracle\VirtualBox`, kullanıcı `.VirtualBox`, `VirtualBox VMs` | üçü de yok |
| Ağ bağdaştırıcıları (gizli dahil, 20) | `6to4 Adapter`, `Bluetooth Ağ Bağlantısı`, `Ethernet`, `Ethernet (Çekirdek Hata Ayıklayıcısı)`, `Microsoft IP-HTTPS Platform Interface`, `Tailscale`, `Teredo Tunneling Pseudo-Interface`, `vEthernet (WSL (Hyper-V firewall))`, `vSwitch (WSL (Hyper-V firewall))`, `Wi-Fi`, `Yerel Ağ Bağlantısı* 1`–`10` (Wi-Fi Direct ×2, WAN Miniport ×8) |
| Güvenlik duvarı | gelen 319, giden 261 kural (toplam 580 ad); `VirtualBox`/`VBox` geçen gelen kural 0 |
| `wsl -l -v` (temiz kabuk) | `* Ubuntu` (Stopped, 2), `docker-desktop` (Stopped, 2); çıkış 0 |
| Boş disk | C: ~116 GB, D: ~238 GB |
| Bellek | toplam ~15,9 GB, boş ~6,3 GB |
| Windows | 11 Home Single Language 10.0.26300; hipervizör katmanı etkin (`HypervisorPresent` True) |

Ad listeleri (hizmet, sürücü, bağdaştırıcı, kural adı, program) "sonra" farkı için yalnız oturumun geçici klasöründe tutuldu; depoya girmez.

## Resmi sürüm, lisans ve kurulum biçimi (29 Kasım 2026'da okundu)

| Konu | Değer | Kaynak |
|---|---|---|
| Sürüm | VirtualBox 7.2.22 (yapı 175245) | virtualbox.org "Downloads" |
| Kurulum paketi | `https://download.virtualbox.org/virtualbox/7.2.22/VirtualBox-7.2.22-175245-Win.exe` | aynı |
| Yayımlanan SHA-256 | `afd0ff1656cbe04ed88ce619594ae021419d97cce89fa9bdc443e9a963f1713f` | aynı dizindeki `SHA256SUMS` |
| Eş sürüm konuk eklentileri | `VBoxGuestAdditions_7.2.22.iso`, SHA-256 `fc41354d8b974051fa33ca5a4f9c999a58c6e0dfc595b02a924a544392234b3d` (kurulum paketiyle de gelir) | aynı |
| Lisans | çekirdek paket GPLv3; Extension Pack PUEL (kişisel ve eğitim) → **kurulmaz** | "Licensing FAQ" |
| Bileşen seçimi | `-msiparams ADDLOCAL=VBoxApplication` (yalnız ana bileşen; `VBoxUSB`, `VBoxNetwork`/`VBoxNetworkFlt`/`VBoxNetworkAdp`, `VBoxPython` dışarıda). Özellikler: `VBOX_INSTALLDESKTOPSHORTCUT`, `VBOX_INSTALLQUICKLAUNCHSHORTCUT`, `VBOX_REGISTERFILEEXTENSIONS`, `VBOX_START` (0/1). Başlat menüsü grubu için anahtar yok (kalan iz) | kılavuz 7.x "Installing on Windows Hosts" |
| Konuk imajı | `https://releases.ubuntu.com/noble/ubuntu-24.04.5-live-server-amd64.iso` (~3,8 GB), SHA-256 `97f3d7ffb032c3eb3b23d2c8be9cc76e60c2c1f2c0146ba5ba9fe01cafae0fd8` | Canonical `SHA256SUMS` |

Not: Downloads sayfası "son değişiklik" tarihi eski görünüyor; sürüm sayfanın gösterdiğidir. `VBoxManage --help` biçimleri kurulumdan sonra okunur (araç kurulmadan yok).
