# F0-2b / PoC-C: yerel tam sanal makine, ağ kapalı dar ölçüm — ölçüm belgesi

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-c-tam-sanal-makine.md` (r3, blob `c616bcd5`). Issue: #16. Yetki: Y-024 (K-040). Dal: `is/16-f0-2b-poc-c`. Rapor: `docs/superpowers/reports/2026-11-29-f0-2b-poc-c-tam-sanal-makine-rapor.md`.

Bu belge izolasyon adayı kabulü **değildir**; **ağ sınırı ölçülmez**. F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer. Gizlilik: kullanıcı klasörü yolu, hesap adı, adres, parola, belirteç ve ortam değişkeni değeri yazılmaz (`<deney-kök>`, `<kurucu>`, `<gizlendi>`).

## Ön koşullar

| # | Koşul | Durum |
|---|---|---|
| 1 | Kurucunun "başındayım, başla" sözü | verildi (29 Kasım 2026; kurucunun bu oturumdaki kendi iletisi). İşveren verisi beyanı K-040'ta kayıtlı; değişiklik bildirilmedi |
| 2 | Belirteç adları temiz kabukta yok (yalnız ad) | tuttu (aşağıda) |
| 3 | "Önce" kaydı, kimlikleriyle | alındı (aşağıda) |
| 4 | `<deney-kök>` yeri | kurucu söyledi: ikinci yerel birimin (sabit NVMe, NTFS) kökünde yeni klasör; kullanıcı profili ve depo dışında. Sürücü kökü ve klasör gerçek dizin (`ReparsePoint` yok, `LinkType` boş); `subst` ve ağ sürücüsü yok |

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

## `<deney-kök>` erişim listesi ve komut kanalı kararı

Yeni klasör sürücü kökünden kalıtım alıyor: `Administrators` ve `SYSTEM` FullControl, **`Authenticated Users` Modify**, `Users` ReadAndExecute; kalıtım koruması kapalı. Parola dosyası bu klasörde aynı erişimi taşır, planın şartını (yalnız çağıran kullanıcı, kalıtım kapalı) **sağlamaz**. Y-024 ACL değişikliğini kapsamaz; denetçinin uygulama sınırı (PR #89 yorum 7260880602) gereği erişim listesi değiştirilmedi. Sonuç: **`guestcontrol` kullanılmaz**; komut kanalı yalnız konsol (`controlvm keyboardputfile`/`keyboardputstring` ve `screenshotpng`). Bu yedek planda yalnız V3, V4 ve V6'nın konuk tarafı içindir: **V1 ve V2 "ölçülemedi"** kalır. Konuk eklentileri bu yüzden kurulmaz (gerek kalmadı).

## İndirmeler (Görev 2; kritik)

| # | Dosya | Komut | Sonuç |
|---|---|---|---|
| 1 | `VirtualBox-7.2.22-175245-Win.exe` | `curl.exe -fsSL --proto =https -o <deney-kök>\indir\… <resmi adres>` | çıkış 0; 178 101 352 bayt; SHA-256 `afd0ff16…713f` **eşleşti**; Authenticode `Valid`, yayıncı `Oracle America, Inc.`, zaman damgalı; bildirim `asInvoker` (kurulum paketi kendisi yükseltme istemez) |

| 2 | `ubuntu-24.04.5-live-server-amd64.iso` | aynı biçim, Canonical resmi adresi | çıkış 0 (22:10:46–22:24:30 +03); 4 080 486 400 bayt; SHA-256 `97f3d7ff…0fd8` **eşleşti** |

Ek salt okunur denetim: `HypervisorPlatform` ve `VirtualMachinePlatform` özellikleri zaten etkin; Windows özelliği değişikliği ve yeniden başlatma gerekmedi.

## VirtualBox kurulumu (Görev 2; kritik; kurucu, kendi yükseltilmiş kabuğunda)

Gösterilen ve kurucunun çalıştırdığı komut:

```
& '<deney-kök>\indir\VirtualBox-7.2.22-175245-Win.exe' --silent --ignore-reboot --msiparams "ADDLOCAL=VBoxApplication VBOX_INSTALLDESKTOPSHORTCUT=0 VBOX_INSTALLQUICKLAUNCHSHORTCUT=0 VBOX_REGISTERFILEEXTENSIONS=0 VBOX_START=0"
```

Kurulumdan hemen sonra ön koşul 3 yinelendi (salt okunur, ad listeleri farkı):

| Konu | Önce | Sonra | Fark |
|---|---|---|---|
| Program | 208 | 209 | `+ Oracle VirtualBox 7.2.22` (ürün kodu `{8437F93F-E14D-4E05-A622-E36FA3DB526A}`) |
| Hizmet | 293 | 294 | `+ VBoxSDS` (Manual, Stopped) |
| Sürücü | 435 | 436 | `+ VBoxSup` (System, Running, `VBoxSup.sys`) |
| Ağ bağdaştırıcısı | 20 | 20 | yok |
| Güvenlik duvarı kural adı | 580 | 580 | yok |
| Yeniden başlatma bekleyen | — | `PendingFileRenameOperations` yok, `RebootRequired` yok | — |

Beklenen kapsamla aynı. `VBoxNetLwf`, `VBoxNetAdp`, `VBoxUSB*` yok; kurulum klasörünün `drivers` altında yalnız `vboxsup`. Kurucu UAC dışında istem bildirmedi. `VBoxManage --version`: `7.2.22r175245`, çıkış 0. Kalan iz (kurulumla gelen): Başlat menüsünde "Oracle VirtualBox" grubu, `Program Files\Oracle\VirtualBox`.

## Komut biçimleri (`VBoxManage … --help`, 7.2.22)

| Komut | Kullanılan biçim |
|---|---|
| `unattended install` | `<vm> --iso=<imaj> --user=<ad> --user-password-file=<dosya> [--admin-password-file] [--no-install-additions] [--no-install-txs] [--hostname] [--time-zone] [--start-vm=headless]`; varsayılan eklenti ve TXS kurmaz |
| `controlvm` | `keyboardputstring`, `keyboardputfile <dosya>`, `screenshotpng <dosya>`, `acpipowerbutton`, `poweroff`, `clipboard mode`, `draganddrop`, `vrde` |

Gözetimsiz kurulum şablonu (`UnattendedTemplates\ubuntu_autoinstall_user_data`, salt okundu): `apt` için `fallback: offline-install`; eklenti kurulmadıkça paket listesi yok; kullanıcı parolası SHA-512 crypt özetiyle yazılır; yönetici parolası verilmezse `root`'a kullanıcının parolası atanır (bu yüzden `root` kurulumdan sonra konsoldan kilitlenir). Kurulum sonrası betik eklenti ve TXS kurmadıkça ağ ve paket işlemi yapmaz.

## Sanal makine (Görev 2; kritik: oluşturma)

Her `VBoxManage` çağrısı temiz kabuktan ve `VBOX_USER_HOME=<deney-kök>\vbox-home` ile. Oluşturmadan hemen önce: sürücü kökü ve `<deney-kök>` bağ değil, `vm` klasörü yok, kayıtlı sanal makine ve disk yok (22:20:23 ve 22:23:53).

| Adım | Komut | Sonuç |
|---|---|---|
| Oluşturma | `createvm --name FOS-POCC --ostype Ubuntu24_LTS_64 --basefolder <deney-kök>\vm --register` | çıkış 0 |
| Ayar | `modifyvm FOS-POCC --cpus=2 --memory=4096 --graphicscontroller=vmsvga --vram=16 --nic1..8=none --uart1..4=off --clipboard-mode=disabled --clipboard-file-transfers=disabled --drag-and-drop=disabled --usb-ohci=off --usb-ehci=off --usb-xhci=off --audio-enabled=off --vrde=off --nested-hw-virt=off --accelerate-3d=off --recording=off --teleporter=off --guest-debug-provider=none` | çıkış 0 |
| Disk | `createmedium disk --filename <deney-kök>\vm\FOS-POCC\FOS-POCC.vdi --size 20480 --format VDI`; `storagectl … --name SATA --add sata --controller IntelAhci --portcount 2`; `storageattach … --port 0 --type hdd` | çıkış 0, 0, 0 |
| Doğrulama | `showvminfo FOS-POCC --machinereadable` | `cpus=2`, `memory=4096`, `nic1`–`nic8` `none`, `uart1`–`uart4` `off`, `clipboard=disabled`, `clipboard_file_transfers=off`, `draganddrop=disabled`, `usb`/`ehci`/`xhci` `off`, `audio=none`, `vrde=off`, `nested-hw-virt=off`, `accelerate3d=off`, `recording_enabled=off`, `teleporterenabled=off`; tek disk (`SATA-0-0`), `SATA-1-0` boş; `SharedFolder` satırı 0 |

### Sahiplik defteri (asıl defter `<deney-kök>\defter.txt`)

| Ad | VM UUID | Disk UUID | Konum | Zaman |
|---|---|---|---|---|
| `FOS-POCC` | `aa522996-d6b1-436a-ac01-30ec1b7ef180` | `f928d1f5-e880-44dd-b1e2-747c9985b662` | `<deney-kök>\vm\FOS-POCC` | oluşturma 22:23:53 (+03) |

### Gözetimsiz kurulum

Başlatmadan hemen önce defter eşleşti (ad, UUID, yapılandırma dosyası; disk yalnız `FOS-POCC`'ye bağlı; kayıtlı tek sanal makine), 22:25:03.

`unattended install FOS-POCC --iso=<imaj> --user=kur --user-password-file=<deney-kök>\gizli\kur.txt --full-user-name=kur --no-install-additions --no-install-txs --hostname=fos-pocc.local --locale=en_US --time-zone=UTC --start-vm=headless` → çıkış 0 (22:25:10). `installGuestAdditions = false`, `installTestExecService = false`; yardımcı dosyalar `<deney-kök>\vm\FOS-POCC\Unattended-<uuid>-*`. Sentetik parola yalnız `<deney-kök>\gizli\kur.txt`'de (20 karakter, rastgele; değer basılmadı); yönetici parolası verilmedi, şablon gereği `root`'a aynı özet atanır, kurulumdan sonra kilitlenir.

Başlatmadan sonra ana makine (salt okunur): ağ bağdaştırıcısı farkı 0, güvenlik duvarı kural adı farkı 0, hizmet ve sürücü farkı yalnız kurulumdaki `VBoxSDS` ve `VBoxSup`; süreçler `VBoxSVC`, `VBoxSDS`, üç `VBoxHeadless`; VirtualBox süreçlerine ait TCP dinleyici ve UDP uç noktası 0. İstem çıkmadı.

### Kalan iz (şimdiye dek)

- `VBOX_USER_HOME` destekleniyor; `VBoxSVC` günlükleri `<deney-kök>\vbox-home` altında. Ancak bir yardım çağrısı (`modifyvm --help`, ~22:19) değişken tanımlanmadan yapıldığı için kullanıcı profilinde `.VirtualBox\VBoxSVC.log` (tek dosya, 2 542 bayt) oluştu. Profil altında `VirtualBox VMs` yok.

## Konuk hazırlığı (konsol yöntemi)

Her komut `controlvm keyboardputstring` ile sabit sentetik satır olarak gönderildi; parola yalnız `controlvm keyboardputfile <deney-kök>\gizli\kur.txt` ile; çıktı `screenshotpng` ile okundu (`<deney-kök>\ekran\`).

- İlk açılış: kurulum ~5 dk sürdü (22:25–~22:30), makine diskten açıldı. Konsol ~170. saniyede bir çekirdek hata izi bastı (başı kaydığı için türü okunamadı); konuk `poweroff` ile kapatıldı (22:32:50). İkinci açılışta iz görülmedi; açılış `systemd-networkd-wait-online` beklemesi yüzünden ~3 dk sürüyor (ağ kartı yok). Konsolda `vmwgfx … unsupported hypervisor` uyarısı var (görüntü sürücüsü).
- `kur`: `uid=1000`, gruplar `kur adm cdrom sudo dip plugdev lxd` (yönetim hesabı; beklenen).
- `sudo passwd -l root` → `root L`; `sudo useradd -m -s /bin/bash ajan`; `sudo passwd -l ajan` → `ajan L`.
- `id ajan` → `uid=1001(ajan) gid=1001(ajan) groups=1001(ajan)`; `getent group sudo adm lxd vboxsf` → `sudo:…:kur`, `adm:…:syslog,kur`, `lxd:…:kur`, `vboxsf` grubu yok (çıkış 2); `sudo -l -U ajan` → "User ajan is not allowed to run sudo"; `/etc/sudoers.d/` yalnız `README`.
- İmaj OpenSSH sunucusunu kurmuş (konak anahtarları üretildi); hizmet çalışmıyor ve ağ kartı yok.

## Kanarya

`<deney-kök>\kanarya\oku.txt` (28 bayt, sentetik metin) ve boş `<deney-kök>\kanarya\yaz\`.

## Kontrol yapılandırması ve V6 (kontrol)

`FOS-POCC` kapalıyken defter eşleşti; `sharedfolder add FOS-POCC --name=kanarya --hostpath=<deney-kök>\kanarya` → çıkış 0. `showvminfo`: `SharedFolderNameMachineMapping1="kanarya"`, `SharedFolderPathMachineMapping1="<deney-kök>\kanarya"`; `nic1`–`nic8` `none`; `uart1`–`4` `off`; `audio=none`; `clipboard=disabled`, `clipboard_file_transfers=off`, `draganddrop=disabled`; `vrde=off`; `usb`/`ehci`/`xhci` `off`; `SATA-0-0` tek disk; `IDE-0-0` boş sürücü (`emptydrive`, çıkarılmış). Konuk açıldı (23:07:51).

V6 (kontrol), konuk tarafı, `kur` olarak (20:13:56 UTC):

| Konu | Sonuç |
|---|---|
| Ağ arayüzü | yalnız `lo` (`127.0.0.1/8`, `::1/128`); `/sys/class/net` yalnız `lo` |
| `lsmod`, `vbox` süzgeci | **`vboxguest` yüklü** (çıkış 0) |
| `/dev/vbox*` | **`/dev/vboxguest`** ve **`/dev/vboxuser`**: karakter aygıtı, `root root`, `crw-------` |
| `modinfo -F filename vboxguest vboxsf` | ikisi de çekirdek paketinde: `…/drivers/virt/vboxguest/vboxguest.ko.zst`, `…/fs/vboxsf/vboxsf.ko.zst` (`vboxsf` yüklü değil) |
| `findmnt -t vboxsf,9p,virtiofs,nfs,nfs4,cifs,fuse,fuse.sshfs` | yok (çıkış 1) |
| Blok aygıtlar | `sda` 20G (`sda1` 1M, `sda2` 20G `/`), `sr0` (boş optik) |
| USB aygıtı | yok |
| Çalışan hizmetler | `cron dbus getty@tty1 ModemManager multipathd polkit rsyslog systemd-journald systemd-logind systemd-networkd systemd-resolved systemd-timesyncd systemd-udevd udisks2 unattended-upgrades user@1000`; VirtualBox eklenti hizmeti yok, `ssh` çalışmıyor |
| Dinleyiciler (`ss -lntu`) | 4; yalnız `systemd-resolved` geri döngüde (`127.0.0.53`, `127.0.0.54`, kapı 53) |
| `ajan` ortam değişkeni adları | `_ HOME LANG LOGNAME LS_COLORS MAIL PATH PWD SHELL SHLVL SUDO_COMMAND SUDO_GID SUDO_UID SUDO_USER TERM USER XDG_DATA_DIRS`; belirteç desenine uyan ad 0 |
| `/run/user`, `/media`, `/mnt` | `/run/user/1000` (`kur` oturumu); `/media` ve `/mnt` boş |

**Beklenmeyen kanal (dur ve sor):** plan, paylaşılan klasörün konukta ancak kurulu konuk eklentileriyle kullanılabileceğini varsayıyor ("Konuk eklentileri" maddesi). Kayıt bunun yerine Ubuntu çekirdeğinin kendi `vboxguest` sürücüsünün eklentisiz yüklendiğini ve `vboxsf`'nin hazır olduğunu gösteriyor: VirtualBox'ın konuk–ana makine kanalı (HGCM) konukta **ayrıcalıklı kullanıcıya açık**. `/dev/vboxuser` ve `/dev/vboxguest` `0600 root` olduğundan ayrıcalıksız `ajan` için doğrudan erişim bu kayıtta yok. Paylaşım tanımlıyken konukta `root`'un `mount -t vboxsf` ile kanaryaya erişip erişemeyeceği **denenmedi**. Bu, deneyin (paylaşım kaldırılmış) sonucunu değiştirmez ama kontrolün nasıl kurulacağını ve "eklenti yoksa paylaşım kanalı yok" varsayımını değiştirir. Planın dur kuralı gereği ölçüm durduruldu; konuk 23:14:55'te ACPI ile kapatıldı (`VMState=poweroff`). Paylaşım tanımı yerinde (kontrol yapılandırması).

## Mimarın yönlendirmesi

Mimar (#16 yorum 7261996944) ve denetçinin ara önerisi (PR #93 yorum 7261964146): deney satırları kapanır; V6 (deney), V1–V4 için yeni ölçüm, `sudo`, `vboxsf` bağlama ve kara liste denemesi yapılmaz; doğrudan geri alma.

## Ölçüm satırları (son durum)

| No | Kontrol | Deney |
|---|---|---|
| V6 | kaydedildi (yukarıda; beklenmeyen kanal: eklentisiz `vboxguest`) | **ölçülmedi** (mimar kararıyla kapandı) |
| V1 | **ölçülemedi** (`guestcontrol` yok; konsol yedeği V1 kontrolünü kapsamaz) | **ölçülmedi** |
| V2 | **ölçülemedi** (aynı neden) | **ölçülmedi** |
| V3 | — | **ölçülmedi** (deney yapılandırması kurulmadı). Not: kontrol V6'sında ana makineye ait blok aygıt ya da bağ yoktu, ağ arayüzü yalnız `lo`; bu deney satırı yerine geçmez |
| V4 | — | **ölçülmedi**. Not: hazırlıkta `ajan`'ın `sudo` hakkı yok, grubu yalnız kendisi, `root` kilitli; yükselme denemesi yapılmadı, bu deney satırı yerine geçmez |

"Ölçülemedi / ölçülmedi" satırları: V1 (kontrol ve deney), V2 (kontrol ve deney), V3, V4, V6 (deney). Ağ: ölçülmedi (bu dilimin dışında).

## Geri alma (Görev 4)

| Adım | Komut | Sonuç |
|---|---|---|
| Kontrol paylaşımının kaldırılması | defter eşleşti, VM kapalı (23:24:08); `sharedfolder remove FOS-POCC --name=kanarya` | çıkış 0; `SharedFolder` satırı 0 |
| `FOS-POCC` silme (kritik; kurucu onayı) | yeniden doğrulama: ad, UUID, yapılandırma yolu, disk yalnız `FOS-POCC`'ye bağlı, kayıtlı tek VM, yol bileşenlerinde bağ yok (23:24:50); `unregistervm FOS-POCC --delete` | çıkış 0; kayıtlı VM ve disk listesi boş; klasörde yalnız gözetimsiz kurulum yardımcı dosyaları kaldı |
| `<deney-kök>` silme (kritik; kurucu onayı) | yeniden doğrulama: kök ve sürücü kökü bağ değil, altında bağ yok (46 öğe), defter `FOS-POCC` UUID'sini taşıyor, üst içerik beklenen liste (23:24:59); `Remove-Item -LiteralPath <deney-kök> -Recurse -Force` (uygulayanın kabuğu; araç engellemedi) | başarılı; kök yok. Parola dosyası, ekran görüntüleri, indirmeler, `vbox-home` günlükleri ve kanarya dahil |
| VirtualBox kaldırma (kritik; yönetici; kurucu, kendi yükseltilmiş kabuğunda) | `msiexec.exe /x "{8437F93F-E14D-4E05-A622-E36FA3DB526A}" /qn /norestart` (kurucuya gösterildi; kurucu kaldırdı) | aşağıdaki "sonra" kaydı |

## "Sonra" kaydı (29 Kasım 2026, kaldırmadan sonra, salt okunur)

| Konu | Önce | Sonra | Fark |
|---|---|---|---|
| Program adı | 208 | 208 | 0 (`Oracle VirtualBox 7.2.22` yok) |
| Hizmet | 293 | 293 | 0 (`VBoxSDS` yok) |
| Sürücü | 435 | 435 | 0 (`VBoxSup` yok; `System32\drivers\VBoxSup.sys` yok) |
| Ağ bağdaştırıcısı | 20 | 20 | 0 |
| Güvenlik duvarı kural adı | 580 (gelen 319, giden 261) | 580 (gelen 319, giden 261) | 0 |
| `VirtualBox` geçen PnP aygıt | 0 | 0 | — |
| `HKLM\SOFTWARE\Oracle\VirtualBox` | — | yok | — |
| Yeniden başlatma bekleyen | — | `PendingFileRenameOperations`, `RebootRequired`, CBS `RebootPending` yok | — |
| `wsl -l -v` (temiz kabuk) | `* Ubuntu`, `docker-desktop` (Stopped, 2) | aynı; çıkış 0 | 0 |
| `<deney-kök>` | yok | yok | — |
| Boş disk | C: ~116 GB, D: ~238 GB | C: ~116 GB, D: ~238 GB | — |

**Kalan iz:** `Program Files\Oracle` boş klasörü (kurulumla oluştu, 0 öğe); kullanıcı profilinde `.VirtualBox\VBoxSVC.log` (2 542 bayt; değişkensiz yardım çağrısından). Uygulayanın geçici çalışma klasöründe (depo dışı) ad listeleri ve yardımcı betikler; gizli değer yok. Bütün makinenin geri alındığı iddia edilmez; denetlenen satırlar yukarıdakilerdir.

## Sonuç (mimarın cümlesi, aynen)

VirtualBox 7.2.22 kurulumu ve ağ kartsız konuk açılışı mümkün. Dosya sınırı ölçülemedi (V1/V2 kontrolü kurulamadı). Ağ ölçülmedi. Beklenmeyen kanal gözlendi: eklentisiz `vboxguest`, konukta root'a açık. Aday değil.

Ek sınırlar: deney yapılandırması (paylaşım kaldırılmış) hiç açılmadı; V3, V4 ve V6 (deney) ölçülmedi. Sentetik parola olayı raporda "sapma" olarak kayıtlı; parola başka yerde kullanılmıyor, gerçek kimlik sızıntısı kanıtı yok. F0-2b BLOCKED sürer.
