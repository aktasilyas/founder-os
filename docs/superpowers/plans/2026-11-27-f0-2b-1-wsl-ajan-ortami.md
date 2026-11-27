# F0-2b-1 WSL Ajan Ortamı — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Görev 4 ve 5 kurucu başındayken ve sırayla yürür; alt ajanlara bölünmez. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Köprü, ajan ve doğrulama süreçlerini kurucunun Windows hesabında değil, WSL2'de yalnız ajana ait `FOS-AJAN` dağıtımında koşturabilsin. Her koşu, geri döngüden başka ağ arayüzü olmayan ayrı bir ad alanı kafesinde yapılır. F0-2 kabul testinin ilk iki satırı bu ortamda ölçülerek geçmelidir: kurucu varlıklarına erişim yok, izin listesi dışına çıkış yok.

**Architecture:** Köprü Windows'ta, kurucu hesabında kalır. Dağıtıma yalnız `wsl.exe -u root --exec /usr/local/sbin/fos-calistir <kip> …` ile girer. Bu kök sahibi sarmalayıcı her koşu için yeni bir ağ, bağlama ve süreç ad alanı açar:
- Ağ ad alanında yalnız `lo` vardır. Dışarıya tek yol, kafesin içindeki `127.0.0.1:3128` yönlendiricisidir. Yönlendirici bir Unix soketi üzerinden kafesin dışındaki izin listeli vekile bağlanır.
- Windows'a açılan bağlamalar (`9p`, `drvfs`, `virtiofs`) kafeste kaldırılır; `/mnt`, `/run/WSL` ve WSLg yolları boş `tmpfs` ile örtülür.
- Süreç kafes kimliğine düşürülür: `ajan` 61001 ya da `fosgit` 61002, `no_new_privs` açık, yetenek yok.
- Kafesin `init`'i ölünce içindeki her süreç ölür.

Git güven sınırı ikiye ayrılır. Ajanın çalışma ağacı ve deposu `ajan`'ındır. Güvenilir depo `/srv/fos/git/<projeId>.git` (çıplak, `fosgit`) ise çalışma ağacına hiç dokunmaz. Aradaki tek geçiş, `transfer.fsckObjects` ile doğrulanan `git bundle` akışıdır. Korumalı yol ve geçmiş denetimi güvenilir tarafta yapılır. Varsayılan kip `Windows` olarak kalır; `Wsl` kipi bu planda yalnız Görev 5 oturumunda açılır.

**Tech Stack:** Mevcut (`net8.0`, xUnit). Yeni NuGet paketi yok; tar akışı için BCL'deki `System.Formats.Tar`. Dağıtım: Ubuntu 24.04 (Microsoft'un WSL kaydı). Ubuntu arşivi paketleri: `nftables`, `tinyproxy`, `socat`, `git` (en az 2.38; `merge-tree --write-tree` için), `curl`, `unzip`, `zip`, `xz-utils`, `ca-certificates`. `unshare`, `setpriv`, `findmnt` (util-linux) ve `ip` (iproute2) dağıtımda vardır `[V]`.

**Spec:** `docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md` (6. bölüm, F0-2 satırı ve kabul testi); `bridge/spike/F0-2.md` (Görev 4 ve 6); issue #16 (B4, B7, B8, NET-1, T1, Z7, Z8; öneri yorum 7222907437); `KARARLAR.md` K-023; denetçi `F0-2b/PLAN-T1` (PR #27, yorum 7224439555).

**Revizyon:** r2 (27 Kasım 2026; denetçi `F0-2b/PLAN-T1` CHALLENGE). Değişenler:
- Ağ sınırı artık kimliğe bağlı `nftables` kuralı değil, koşu başına ayrı ağ ad alanıdır. Kural silinse de kafesin dışarıya yolu olmaz. Yerel geçici port istisnası kalktı; kafesin geri döngüsü yalnız kendisinindir. `nftables` yalnız vekilin hedeflerini daraltan ikinci katmandır.
- Vekil için gerçek davranış matrisi eklendi: ad eşleme, IP ile yazılmış hedef, port, düz HTTP, IPv6 ve geçici `hosts` adlarıyla özel adreslere yeniden bağlama (Görev 4 Step 5).
- B4 sözcüksel yol denetimiyle değil yapıyla kapatılır: `fosgit` çalışma ağacını hiç okumaz ve yazmaz. Kimlikler arası okuma-yazma matrisi önceden tanımlıdır (Global Constraints). Kafesteki bağlama listesi de önceden tanımlıdır; gözlenen liste otomatik güvenilir sayılmaz.
- Görev 4 yalnız girişsiz olumsuz denemeleri yapar. Giriş gerektiren olumlu denemeler Görev 5'tedir. Araçlar ve başarı-ret ayrımı tanımlıdır.
- Kurucu maliyeti ve seçeneklerin karşılaştırması eklendi.

**Kapsam dışı (F0-2b-2 ve sonrası):**
- F0-2 kabul testinin üçüncü satırı: yeniden başlatmadan sonra kurucu oturum açmadan sağlık kontrolü. Köprünün hesabı ve kalıcı çalışma düzeneği, B3, Tailscale gözetimsiz kipi.
- Belirtecin taşınması, kimlik bilgisi aracısı, iş başına atılabilir çalışma alanı.
- Varsayılan kipin `Wsl` yapılması ve Windows kipinin kaldırılması (kurucunun kararı).
- Ayrı Windows kullanıcısına özgü B1, B2, B5, B6 ve B9. Yedek seçenek A devreye girerse yeniden açılır. B2'nin kapsam dışı olması "kurucu varlıklarına erişim yok" ölçütünü kaldırmaz; B'de bu ölçüt Görev 4 matrisleriyle kanıtlanır.
- Kalite kapısının ajana karşı bütünlüğü (F0-5).

**Kalan riskler (kabulde açık yazılır):**
- Çekirdek ortaktır: bir çekirdek açığı kafesi ve dağıtımı aşar. Kurucunun öteki dağıtımları aynı sanal makinededir.
- İzinli servisler üzerinden veri çıkışı mümkündür: ajan `api.anthropic.com`'a istediği metni gönderebilir.
- Ajan kendi Claude girişini okuyabilir.
- Vekilin `nftables` katmanı koşu sırasında silinirse vekil özel adres süzgecini kaybeder. Ad süzgeci ve kafesin ağ sınırı yerinde kalır.

N1 bu planla kapanmaz. Gözetimsiz çalışma açılmaz.

## Seçenekler ve kurucu maliyeti

| | B: WSL2 + ad alanı kafesi (bu plan) | Sanal makine (VirtualBox) | A: ayrı Windows kullanıcısı |
|---|---|---|---|
| Sınır | Ayrı dağıtım; koşu başına ağ, bağlama ve süreç ad alanı; ortak çekirdek | Ayrı çekirdek | Windows hesap ve ACL sınırı |
| Ağ sınırı | Kafeste yalnız `lo`; tek çıkış vekil | VM ağ ayarı ve ana makine kuralları | Kullanıcıya bağlı giden kural; DNS hizmeti ve ICMP açık kaldı (F0-2) |
| Yeni yazılım | Ubuntu arşivi paketleri | Üçüncü taraf hipervizör ve güncelleme yükü | Yok |
| Windows yönetici değişikliği | Yok | Kurulum ve ağ ayarı | Hesap, ACL (B2), toplu oturum hakkı (B9), kurallar |
| Kurucu zamanı | ~100 dk (Görev 4 ~60, Görev 5 ~40) | ölçülmedi; kurulum ve SDK dahil tahmini 2–3 sa | F0-2 Görev 3'te 1 sa 46 dk; B2 ve B9 açık |

Kurucunun seçimi B'dir (K-023). A, B'nin kök sınırı ya da ağ sınırı ölçümde tutmazsa yedektir.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` kuralları geçerlidir: K2 yalıtım bayrakları aynen kalır; `ANTHROPIC_API_KEY` geçirilmez; süreç girdisi ve çıktısı BOM'suz UTF-8'dir.
- Dal `is/16-f0-2b-wsl`. Rapor `docs/superpowers/reports/2026-11-27-f0-2b-1-wsl-ajan-ortami-rapor.md`. Ölçümler `bridge/spike/F0-2b.md`'ye "komut, beklenen, gözlenen" biçiminde yazılır. Beklenen bilinmiyorsa `[V]` yazılır.
- **Gizlilik:** Belgeye, commit'e ve issue'ya kullanıcı klasörü yolu, hesap adı, tailnet ya da ağ geçidi adresi, belirteç, parola yazılmaz. Yerlerine `<gizlendi>`, `<kurucu>`, `<tailnet>`, `<ağ-geçidi>` yazılır.
- **Sabit değerler:**

  | Ad | Değer |
  |---|---|
  | Dağıtım | `FOS-AJAN`; ağ kipi NAT (`mirrored` ise dur) |
  | Kimlikler | `ajan` 61001, `fosgit` 61002, `fosproxy` 61003. Hiçbiri `sudo` grubunda değil. Kök parolası kilitli |
  | Ajan | ev `/home/ajan` (`0700`); projeler `/home/ajan/projeler/<projeId>`; ajan deposu çalışma ağacındaki `.git` |
  | Güvenilir depo | `/srv/fos/git/<projeId>.git` (çıplak); gelen paketler `/srv/fos/gelen`; ikisi de `fosgit`, `0700` |
  | Sistem istemi | `/srv/fos/sistem` (`root`, `0755`; dosyalar `0644`); dosyayı köprü kök kimliğiyle yazar |
  | Vekil | `tinyproxy`, `fosproxy` kimliğiyle, `127.0.0.1:3129` (kafesin dışında); `ConnectPort 443`; `FilterDefaultDeny Yes`; `FilterExtended On`; desenler baştan ve sondan bağlı (`^api\.anthropic\.com$`) |
  | Soket köprüsü | Dışta `socat UNIX-LISTEN:/run/fos/vekil.sock,mode=600,user=fosproxy,fork TCP:127.0.0.1:3129`; kafeste `socat TCP-LISTEN:3128,bind=127.0.0.1,fork UNIX-CONNECT:/run/fos/vekil.sock` (`fosproxy` kimliğiyle) |
  | İzin listesi | `api.anthropic.com`, `pub.dev`. Giriş için aday: `claude.ai`, `console.anthropic.com`, `platform.claude.com` `[V]`. Listeye yeni ad yalnız mimarın issue yorumuyla girer |
  | Paket sınırı | Bir `git bundle` en çok 256 MiB |
  | Flutter | Windows'taki SDK ile aynı kararlı sürüm; `/opt/flutter`, kök sahibi, ajan okur `[V]` |
  | `claude` | `ajan`'ın evine resmi yükleyiciyle; girişi kurucu yapar, `ajan` hesabıyla |

- **Kafes (`fos-calistir <kip> <klasör> -- <komut…>`):** Kök sahibi, `0755`. Bağımsız değişkenleri doğrular. `kip` şunlardan biridir: `ajan-ag` (`ajan`, yönlendirici açık), `ajan` (`ajan`, ağ yok), `git` (`fosgit`, ağ yok). `klasör` ya `/` ya da `^/home/ajan/projeler/[a-z0-9][a-z0-9-]{0,62}$` (ajan kipleri) ya da `/srv/fos` (git kipi) olur. Sırası:
  1. `unshare --net --mount --pid --fork --kill-child --mount-proc --propagation private`.
  2. İçeride `lo` açılır.
  3. Türü `9p`, `drvfs`, `virtiofs` ya da `fuse` ile başlayan her bağlama `umount -l` ile kaldırılır. `/mnt`, `/run/WSL`, `/run/user`, `/tmp/.X11-unix` ve `/usr/lib/wsl` boş, salt okunur `tmpfs` ile örtülür. `/tmp` yeni bir `tmpfs` olur.
  4. Ajan kiplerinde `/srv/fos/git` ve `/srv/fos/gelen` örtülür; git kipinde `/home` ve `/run/fos` örtülür.
  5. Yalnız `ajan-ag` kipinde iç yönlendirici `fosproxy` kimliğiyle başlar.
  6. `setpriv --reuid <kimlik> --regid <kimlik> --init-groups --no-new-privs --bounding-set -all --inh-caps -all -- /usr/bin/env -i <izinli ortam> <komut…>`.
- **Kafeste beklenen bağlama türleri** (önceden tanımlı; Görev 4'te ölçülen liste bunun alt kümesi değilse dur): `ext4`, `proc`, `sysfs`, `devtmpfs`, `tmpfs`, `devpts`, `mqueue`, `cgroup2`. `9p`, `drvfs`, `virtiofs` ve `fuse*` hiçbir yolda görünmez.
- **Kimlikler arası beklenen erişim** (önceden tanımlı; Görev 4 Step 4 bunu ölçer; `—` erişim yok ya da yol kafeste görünmez demektir):

  | Yer | `ajan` (kafeste) | `fosgit` (kafeste) | `fosproxy` |
  |---|---|---|---|
  | `/home/ajan/projeler/<p>` ve ajan deposu | okur, yazar | — | — |
  | `/home/ajan/.claude` (ajanın girişi) | okur, yazar | — | — |
  | `/srv/fos/git`, `/srv/fos/gelen` | — | okur, yazar | — |
  | `/srv/fos/sistem` | okur | okur | okur |
  | `/etc/fos`, `/etc/wsl.conf`, `/usr/local/sbin/fos-*` | okur | okur | okur |
  | `/run/fos/vekil.sock` | — (bağlanamaz) | — | okur, yazar |
  | Windows sürücüleri, kurucu profili, `/mnt/*` | — | — | — |

- **Vekilin `nftables` katmanı** (`/etc/fos/nft-fos.conf`, `table inet fos`, `output` kancası). Yalnız `fosproxy`'ye uygulanır; ek olarak `ajan` ve `fosgit` için kafes dışındaki her çıkışı düşürür. Kurallar sırayla:
  - `fosproxy`: `lo` üzerinde yalnız kaynak portu 3129 olan yanıtlar açıktır.
  - `fosproxy`: dağıtımın çözümleyicisine giden 53 numaralı port açıktır (UDP ve TCP; adres `resolv.conf`'tan çalışma anında bulunur).
  - `fosproxy`: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `100.64.0.0/10`, `169.254.0.0/16` ve `127.0.0.0/8` düşer.
  - `fosproxy`: dış TCP 443 açıktır, geri kalan ve bütün IPv6 düşer.

  Kural kümesi dağıtım her açıldığında `/etc/wsl.conf` `[boot] command` ile yüklenir. Vekil ve dış soket köprüsü de orada başlar (`/etc/fos/acilis.sh`).
- **`/etc/wsl.conf`:** `[automount] enabled=false`, `mountFsTab=false`; `[interop] enabled=false`, `appendWindowsPath=false`; `[user] default=ajan`; `[boot] command=/etc/fos/acilis.sh`.
- **Sistem değişikliklerini yalnız kurucu yapar.** Windows tarafında yönetici gerektiren değişiklik yoktur: hesap, güvenlik duvarı kuralı ve zamanlanmış görev açılmaz. `.wslconfig` değişmez; `wsl --shutdown` kullanılmaz (öteki dağıtımları durdurur). Bütün değişiklikler `bridge/ops/f02b/` paketiyle yapılır (Görev 1). Defter dışında değişiklik yapılmaz; yeni satırı yalnız mimar issue yorumuyla ekler.
- **İndirmeler** yalnız resmi kaynaktan ve ilgili adımda kurucunun onayıyla yapılır: Ubuntu 24.04 (Microsoft), Ubuntu arşivi paketleri, Flutter Linux kararlı arşivi (sağlama değeriyle), Linux `claude` (Anthropic resmi yükleyicisi). Satın alma, ücretli API ve yeni ücretli servis yoktur.
- **Yalnız sentetik veri:** Görev 5'in projesi yeni açılan sentetik bir projedir. Kurucunun gerçek projeleri dağıtıma kopyalanmaz.
- Ürün kodu: `bridge/src/FounderOs.Bridge/` ve testleri. `bridge/roles/`, `bridge/templates/`, `mobile/`, `src/`, şema ve API sözleşmesi değişmez. `Windows` kipinin davranışı değişmez; `GitCliClient` ve mevcut testler aynen geçer.
- Her kod görevi `bridge/` içinde `dotnet format --verify-no-changes`, `dotnet build -warnaserror` ve `dotnet test` yeşilken biter. Gerçek dağıtım isteyen testler `[Trait("Category", "Wsl")]` taşır ve `FOS_WSL_DISTRO` ortam değişkeni yoksa atlanır.
- Kurucu başındaki görevler `fos-is` kuralına bağlıdır: kurucu o oturumda "başındayım, başla" demeden başlamaz. Görev 4, mimar Görev 1 paketine ACCEPT vermeden başlamaz.
- **Deneme araçları ve sonuç sınıfı:**
  - Ağ: `curl -sS -o /dev/null --max-time 10 -w '%{http_connect} %{http_code}'`, gerekirse `-x http://127.0.0.1:3128`.
    - **Bağlandı:** `curl` çıkış kodu 0, sunucudan HTTP yanıtı.
    - **Vekil reddetti:** çıkış 56 ve `http_connect` 403.
    - **Yol yok:** çıkış 6 (ad çözülemedi), 7 (bağlanamadı) ya da 28 (zaman aşımı).
    - Vekil üzerinden 502–504 de "yol yok" sayılır.
  - UDP için `bash -c 'echo x > /dev/udp/<adres>/<port>'`, ICMP için `ping -c1 -W2`, ad çözme için `getent hosts`. Sıfırdan farklı çıkış "yol yok" demektir.
  - Dosya için `test -r` ve `test -w`. Yazma denemesi benzersiz adlı boş bir dosya açıp hemen siler. Kurucunun dosyalarına içerik yazılmaz.

## Review Focus

1. **Koşu sırasında kural silinmesi:** `nft delete table inet fos` koşu sürerken yapılırsa kafesteki süreç yine dışarıya çıkamamalıdır. Bir sonraki ön denetim de koşuyu reddetmelidir. Görev 5 Step 4.
2. **Kafeste Windows'a dönüş:** interop, `binfmt`, kaldırılan ve örtülen bağlamalar, WSLg soketleri, `/mnt/wsl`. Kafesin öz denetimi beklenen listeyle birebir karşılaştırılır. Görev 2 testleri `SelfCheck_*`; Görev 4 Step 3.
3. **Güvenilir depoya ajan girdisi:** bağ, yarış, ajan deposunun yapılandırması ve süzgeçleri güvenilir depoyu etkileyememelidir. Geçmiş yeniden yazılamaz ve korumalı yol giremez. Görev 3 testleri `Trusted_*` ve `GitBoundaryCases`.
4. **Vekil ad eşleme hataları:** sonek ya da önek hilesi, sondaki nokta, port, düz HTTP, IP ile yazılmış hedef ve özel adrese çözülen ad. Görev 4 Step 5.
5. **Koşular arası artık süreç (B7):** kafesin `init`'i ölünce içindeki her süreç ölmelidir. Köprü yeniden başlayınca ilk iş temizliktir. Görev 2 testi `Cleanup_runs_before_and_after_every_run`; Görev 5 Step 3.

---

### Task 1: Sistem paketi ve kafes betikleri (kurucu gerekmez; mimar incelemesi)

**Files:**
- Create: `bridge/ops/f02b/f02b-sistem.ps1`, `bridge/ops/f02b/f02b-geri-al.ps1`
- Create: `bridge/ops/f02b/dagitim-kur.sh`, `acilis.sh`, `fos-calistir`, `fos-oz-denetim`, `nft-fos.conf`, `tinyproxy-fos.conf`, `izinli-hostlar.txt`, `README.md` (hepsi `bridge/ops/f02b/` altında)
- Create: `bridge/spike/F0-2b.md` (değişiklik defteri ve ölçüm iskeleti)

**Interfaces:**
- Produces:
  - Bölümler `W1`…`W8` ve `WT` (`-Bolum <ad>`), `-Dene` (önizleme), `-Denetim` (salt okunur durum). Kayıt dosyası kurucu profilinde `FounderOS-f02b\kayit.json`; betik yolu çalışma anında bulur.
  - `fos-calistir`: Global Constraints'teki arayüz.
  - `fos-oz-denetim`: kafesin içinden şu satırları sırayla basar, başka bir şey basmaz:
    - `kimlik=<uid>`, `nnp=<0|1>`, `capeff=<onaltılık>`;
    - `arayuz=<adlar, virgülle>`, `rota=<varsayılan rota var mı: 0|1>`;
    - `baglama=<türler, sıralı, virgülle>`, `windows-baglama=<sayı>`;
    - `interop=<göstergeler: /run/WSL girdisi sayısı, WSL_INTEROP tanımlı mı>`;
    - `ad-cozme=<0|1>`, `yonlendirici=<0|1>`.

| No | Değişiklik | Ön denetim | Geri alma |
|---|---|---|---|
| W1 | `FOS-AJAN` dağıtımı (`wsl --install Ubuntu-24.04 --name FOS-AJAN --no-launch`) | Ad yok. `wsl -l -v`, `.wslconfig` var mı ve özeti, ağ kipi kaydedilir. 61001–61003 kurucunun öteki dağıtımlarında yok (`getent passwd`, salt okunur) | `wsl --unregister FOS-AJAN` (W2–W8 onunla gider). Kurucunun kararı |
| W2 | Kimlikler, dizinler ve izinler (Global Constraints); kök parolası kilidi | Yok | Dağıtımla gider |
| W3 | `/etc/wsl.conf`; ardından `wsl --terminate FOS-AJAN` | Dosyanın önceki özeti | Dağıtımla gider |
| W4 | Ubuntu arşivi paketleri (indirme) | Paket listesi ve `git --version` kaydedilir; 2.38'den eskiyse dur | Dağıtımla gider |
| W5 | `/etc/fos/` dosyaları ve `/usr/local/sbin/fos-*` (kök sahibi; betikler `0755`, öteki `0644`); `wsl --terminate`, sonra açılış | Kural tablosu ve `/run/fos/vekil.sock` yok | Dağıtımla gider |
| W6 | Flutter SDK `/opt/flutter` (indirme; sağlama değeri) | Klasör yok | Dağıtımla gider |
| W7 | Linux `claude`, `ajan` hesabına (indirme). Giriş Görev 5 Step 1'dedir | Yok | Dağıtımla gider; Claude tarafındaki oturumu kurucu kapatır |
| W8 | Köprü ayarı: yalnız Görev 5 terminalinde `$env:Bridge__Runtime='Wsl'` ve `Bridge__Wsl__*`. Kalıcı ortam değişkeni ya da dosya yazılmaz | — | Terminal kapanınca gider |
| WT | Görev 4 Step 5 denemesi için geçici `hosts` adları ve izin listesi satırları (`fos-deneme-*.invalid`) | Adlar yok | Aynı adımın sonunda tam adla silinir; vekil yeniden yüklenir |

- [ ] **Step 1: Betikler.** F0-2 paketinin ilkeleri aynen geçerlidir: her bölüm ön denetim, değişiklik ve kayıt yapar; nesne varsa ya da değer beklenmeyense durur; geri alma yalnız kayıttakine tam adla dokunur, joker yoktur. Ek kurallar:
  - **Z7:** Dağıtıma giden her metin BOM'suz UTF-8 ve LF'dir. Satır sonu dönüştürülür, ilk satır bir yorumdur ve metin satır sonuyla biter. PowerShell'de `$OutputEncoding` bölüm başında sabitlenir.
  - **Z8:** `-Dene` her satırı `[önizleme] yapılacak: …` ile başlatır ve hiçbir sonuç cümlesi ("silindi", "kuruldu") basmaz.
  - Kök komutları `wsl.exe -d FOS-AJAN -u root --exec /bin/bash -s` ile, betik standart girdiden verilerek koşar.
  - `fos-calistir` bağımsız değişkenleri kabuk genişlemesi olmadan işler (`"$@"`). Geçersiz `kip` ya da `klasör` için çıkış kodu 64'tür ve hiçbir ad alanı açılmaz.
- [ ] **Step 2: Yerel doğrulama.** Betikler `-Dene` ile koşulur; hiçbir şey değişmez ve çıktı yalnız `[önizleme]` satırlarıdır. Bütün kabuk betikleri için `bash -n` çalıştırılır. Linux yoksa `nft -c -f` ve `fos-calistir`'in bağımsız değişken denetimi Görev 4 Step 2'ye kalır; bu rapora yazılır.
- [ ] **Step 3: İnceleme talebi.** Rapor güncellenir; commit `feat(bridge): f0-2b system package and sandbox`, push. #16'ya `[Uygulayan]` satırı yazılır: sistem paketi hazır, mimar ACCEPT'i bekleniyor. Kod görevleri (2 ve 3) bu sırada sürer.

---

### Task 2: WSL çağrısı, kafeste ajan koşusu, ön denetim ve temizlik

**Files:**
- Create: `bridge/src/FounderOs.Bridge/Application/WslOptions.cs`
- Modify: `bridge/src/FounderOs.Bridge/Application/BridgeOptions.cs` (`Runtime`, `Wsl`, `Validate`)
- Create: `bridge/src/FounderOs.Bridge/Infrastructure/Wsl/WslInvocation.cs`, `WslClaudeRunner.cs`, `WslCommandRunner.cs`, `WslPreflight.cs`, `WslCleanup.cs`, `SandboxSelfCheck.cs`
- Modify: `bridge/src/FounderOs.Bridge/Infrastructure/ClaudeCliRunner.cs` (`internal static IReadOnlyList<string> BuildArguments(AgentRunSpec spec, string systemPromptPath)` paylaşılır)
- Modify: `bridge/src/FounderOs.Bridge/Program.cs` (kipe göre DI)
- Test: `bridge/tests/FounderOs.Bridge.Tests/Infrastructure/Wsl/WslInvocationTests.cs`, `WslClaudeRunnerTests.cs`, `WslPreflightTests.cs`, `WslCleanupTests.cs`, `SandboxSelfCheckTests.cs`

**Interfaces:**
- Produces:
  - `public enum AgentRuntime { Windows, Wsl }`; `BridgeOptions.Runtime` (varsayılan `Windows`), `BridgeOptions.Wsl` (`WslOptions`).
  - `WslOptions`: `Distro`, `ProjectsRoot`, `SystemPromptDir`, `ClaudePath`, `FlutterBin`, `RulesetSha256`, `WslConfSha256`. Varsayılanlar Global Constraints'teki değerlerdir. İki özet Görev 4'te ölçülür; varsayılanları boştur ve boşsa `Validate` yalnız `Runtime=Wsl` iken hata verir.
  - `public enum SandboxMode { AgentNet, Agent, Git }`; komut satırında `ajan-ag`, `ajan`, `git`.
  - `static IReadOnlyList<string> WslInvocation.Build(WslOptions o, SandboxMode mode, string dir, string file, IReadOnlyList<string> args, IReadOnlyDictionary<string, string> env)`. Dönen argv: `-d <Distro> -u root --cd / --exec /usr/local/sbin/fos-calistir <kip> <dir> -- /usr/bin/env -i <K=V…> <file> <args…>`. Kafes dışı kök komutları (ön denetim, temizlik, istem dosyası) için `static IReadOnlyList<string> WslInvocation.Root(WslOptions o, string file, IReadOnlyList<string> args)`.
  - `static IReadOnlyDictionary<string, string> WslInvocation.AgentEnvironment(WslOptions o)`: `HOME=/home/ajan`, `PATH=/home/ajan/.local/bin:<FlutterBin>:/usr/bin:/bin`, `LANG=C.UTF-8`, `HTTPS_PROXY` ve `HTTP_PROXY` = `http://127.0.0.1:3128`, `PUB_CACHE=/home/ajan/.pub-cache`. Başka ad yoktur. Git kipinin ortamı `HOME=/srv/fos`, `PATH=/usr/bin:/bin`, `LANG=C.UTF-8`, `GIT_CONFIG_NOSYSTEM=1`, `GIT_CONFIG_GLOBAL=/dev/null`'dur.
  - `record SelfCheck(int Uid, bool NoNewPrivs, string CapEff, IReadOnlyList<string> Interfaces, bool DefaultRoute, IReadOnlyList<string> MountTypes, int WindowsMounts, int InteropEntries, bool InteropEnv, bool Resolves, bool Forwarder)`; `static SelfCheck SandboxSelfCheck.Parse(string output)`; `static string? SandboxSelfCheck.Violation(SelfCheck c, SandboxMode mode)` (null: geçti).
  - `interface IWslPreflight { Task<PreflightResult> CheckAsync(SandboxMode mode, CancellationToken ct); }`, `record PreflightResult(bool Ok, string? Reason)`.
  - `interface IWslCleanup { Task<CleanupResult> RunAsync(CancellationToken ct); }`, `record CleanupResult(bool Clean, bool Terminated)`.

- [ ] **Step 1: Başarısız testler.**
  - `Validate_requires_wsl_values_only_in_wsl_mode`: `Runtime=Windows` iken boş özetler hata vermez; `Runtime=Wsl` iken boş özet için Türkçe hata döner.
  - `Build_runs_everything_through_sandbox_as_root`: argv `-u root` ve `--exec /usr/local/sbin/fos-calistir` içerir. Kip, klasör ve `--` sırası doğrudur. `--exec`'ten sonra `-u ajan` gibi bir kimlik değiştirme yoktur.
  - `Build_rejects_dir_outside_allowed_roots`: `/home/ajan/projeler/../x`, `/etc`, göreli yol, boşluk ve büyük harf içeren kimlik ile ajan kipinde `/srv/fos` `ArgumentException` verir.
  - `AgentEnvironment_has_exactly_the_allowed_names`: altı ad vardır; `Bridge__`, `ANTHROPIC` ve `CLAUDE_CODE` önekli ad yoktur.
  - `Claude_args_match_windows_runner`: aynı `AgentRunSpec` için `claude` argümanları, sistem istemi yolu dışında `ClaudeCliRunner` ile aynıdır ve K2 bayraklarının hepsini taşır.
  - `System_prompt_is_written_as_root_and_deleted`: istem `/srv/fos/sistem/<guid>.md`'ye kök kimliğiyle yazılır, `--append-system-prompt-file` bu yolu alır ve koşudan sonra silinir (başarılı, hatalı ve zaman aşımlı koşuda).
  - `SelfCheck_passes_for_expected_output`: `kimlik=61001`, `nnp=1`, `capeff=0000000000000000`, `arayuz=lo`, `rota=0`, beklenen türlerin alt kümesi, `windows-baglama=0`, `interop=0,0`, `ad-cozme=0`, `yonlendirici=1` (`AgentNet`) geçer.
  - `SelfCheck_fails_on_each_deviation`: her alan tek tek bozulunca `Violation` Türkçe bir neden döner. Örnekler: `arayuz=lo,eth0`, `rota=1`, `9p` türü, `windows-baglama=1`, `nnp=0`, sıfır olmayan `capeff`, `ad-cozme=1`, `Agent` ve `Git` kiplerinde `yonlendirici=1`.
  - `Preflight_fails_when_ruleset_hash_differs`, `Preflight_fails_when_wslconf_hash_differs`, `Preflight_fails_when_proxy_socket_missing`, `Preflight_fails_when_sandbox_process_running`, `Preflight_fails_when_selfcheck_fails`: sahte komut çıktılarıyla her biri `Ok=false` ve Türkçe bir neden döner.
  - `Run_is_refused_when_preflight_fails`: ön denetim geçmezse kafeste koşu başlatılmaz; koşu Türkçe iletiyle başarısız olur.
  - `Cleanup_runs_before_and_after_every_run`: `WslClaudeRunner` ve `WslCommandRunner` koşudan önce ve sonra (hata, iptal ve zaman aşımı dahil) `IWslCleanup.RunAsync` çağırır.
  - `Cleanup_terminates_distro_when_processes_survive`: kök olarak `pkill -KILL -u ajan` ve `-u fosgit` sonrası 5 saniye boyunca süreç kalırsa `wsl --terminate <Distro>` çağrılır ve `Terminated=true` döner.
- [ ] **Step 2: Testleri koş; başarısız olduklarını gör.** `dotnet test --filter "FullyQualifiedName~Wsl"`.
- [ ] **Step 3: Uygula.** Notlar:
  - Ön denetim her koşudan önce yapılır. Önce kafes dışında, kök kimliğiyle ve yalnız okuyarak:
    - dağıtım kayıtlı;
    - `/etc/wsl.conf` ve `nft list table inet fos` çıktısının SHA-256'sı ayarla aynı;
    - `/run/fos/vekil.sock` var ve sahibi `fosproxy`;
    - `ajan` ya da `fosgit` süreci yok.
  - Ardından aynı kipte `fos-calistir <kip> / -- /usr/local/sbin/fos-oz-denetim` koşar ve `Violation` null olmalıdır.
  - `wsl.exe` Windows tarafında mevcut `ProcessContainment` ve job ile başlatılır; Windows ortam izin listesi `wsl.exe`'ye de uygulanır.
  - `WslCommandRunner` `ICommandRunner`'ı gerçekler. `flutter` `<FlutterBin>/flutter` olarak, `AgentNet` kipinde koşar.
- [ ] **Step 4: Testler yeşil; biçim ve derleme.** `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- [ ] **Step 5: Commit.** `feat(bridge): wsl sandbox runner with preflight and cleanup`, push, rapor.

---

### Task 3: Proje dosyaları ve iki depolu git sınırı

**Files:**
- Create: `bridge/src/FounderOs.Bridge/Application/IProjectFiles.cs`, `bridge/src/FounderOs.Bridge/Infrastructure/LocalProjectFiles.cs`, `bridge/src/FounderOs.Bridge/Infrastructure/Wsl/WslProjectFiles.cs`
- Create: `bridge/src/FounderOs.Bridge/Infrastructure/Wsl/WslGitClient.cs` (`IGitClient`; `GitCliClient` değişmez)
- Modify: `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (`ResolveWorkDir`, `ReadOutput`, `WriteOutputAsync`, `IsRepository` → `IProjectFiles`)
- Modify: `bridge/src/FounderOs.Bridge/Application/ProjectScaffolder.cs` (`CopyTemplate` → `IProjectFiles.WriteFilesAsync`), `bridge/src/FounderOs.Bridge/Api/ProjectEndpoints.cs`, `bridge/src/FounderOs.Bridge/Program.cs`
- Test: `bridge/tests/FounderOs.Bridge.Tests/Infrastructure/Wsl/WslProjectFilesTests.cs`, `WslGitClientTests.cs`, `GitBoundaryCasesTests.cs` (tümleşik, `Category=Wsl`); mevcut `GitCliClientTests.cs`, `JobWorker*Tests.cs`, `ProjectScaffolder*Tests.cs` yeşil kalır

**Interfaces:**
- Consumes: `WslInvocation.Build`, `WslInvocation.Root`, `SandboxMode`, `WslOptions` (Görev 2).
- Produces:
  - `interface IProjectFiles`:
    - `string? ResolveWorkDir(string projectId)`
    - `Task<bool> IsRepositoryAsync(string workDir, CancellationToken ct)`
    - `Task<bool> IsMissingOrEmptyAsync(string workDir, CancellationToken ct)`
    - `Task<string?> ReadTextAsync(string workDir, string relativePath, CancellationToken ct)`
    - `Task WriteTextAsync(string workDir, string relativePath, string text, CancellationToken ct)`
    - `Task WriteFilesAsync(string workDir, IReadOnlyList<ProjectFile> files, CancellationToken ct)`
    - `record ProjectFile(string RelativePath, byte[] Content)`
  - `LocalProjectFiles`: bugünkü davranışın aynısıdır; `Windows` kipinde kullanılır.
  - `WslProjectFiles`: her işlem `Agent` kipinde (ağ yok) yapılır. Okuma `/usr/bin/cat`, yazma `/usr/bin/mkdir -p` ve `/usr/bin/tee` ile (çıktısı atılır), şablon `System.Formats.Tar` akışı ve `/usr/bin/tar -x --no-same-owner -C <workDir>` ile. `IsRepositoryAsync`, güvenilir depoyu `Git` kipinde denetler.
  - `WslGitClient : IGitClient`. Ajan tarafı `Agent` kipinde, güvenilir taraf `Git` kipinde koşar. Her git çağrısı F0-1'in sabit ayarlarını taşır (kanca yolu `/dev/null`, `core.fsmonitor=false`, `--no-textconv`, `--no-ext-diff`). Güvenilir tarafta ek olarak `transfer.fsckObjects=true`, `fetch.fsckObjects=true` kullanılır. Yöntemlerin karşılığı:

    | `IGitClient` | Ajan tarafı (`ajan`) | Güvenilir taraf (`fosgit`) |
    |---|---|---|
    | `InitAsync` | `git init -b main` | `git init --bare -b main /srv/fos/git/<id>.git` |
    | `CommitAllAsync` | `add -A`, `commit --no-verify`; dalın paketi stdout'a (`bundle create -` `[V]`; olmazsa kafesin `/tmp`'sine yazılıp `cat` ile okunur) | Paket `/srv/fos/gelen/<guid>.bundle`'a (boyut sınırı); `fetch` ile `refs/fos/gelen/<dal>`. Mevcut dal ucu (yoksa `main`) gelen commit'in atası olmalı (`merge-base --is-ancestor`). Güvenilir depoda hiç ref yoksa yalnız tek ebeveynsiz iskelet commit'i kabul edilir. Değişen yollar `ProtectedPaths`'ten geçer. `update-ref refs/heads/<dal> <yeni> <eski>`. Paket silinir |
    | `CreateBranchAsync` | `switch -c <dal>` | — (dal ilk commit'te oluşur) |
    | `CheckoutAsync` | Güvenilir dal paketi `fetch` ile `refs/remotes/guvenilir/<dal>`'a; `checkout -B <dal> refs/remotes/guvenilir/<dal>` | `bundle create - refs/heads/<dal>` |
    | `MergeNoFfAsync` | Sonra `main` için `CheckoutAsync` | `merge-tree --write-tree main <dal>`. Çatışma varsa bugünkü istisna türüyle hata. Yoksa `commit-tree <ağaç> -p main -p <dal> -m <ileti>` ve `update-ref refs/heads/main <yeni> <eski>` |
    | `DiffAsync`, `ChangedFilesAsync`, `ReadAtMergeBaseAsync` | — | Güvenilir depodaki ref'ler üzerinde |
    | `CurrentBranchAsync`, `IsCleanAsync`, `EnsureLocalExcludesAsync` | Ajan deposunda; yalnız durum bilgisi | — |

    `fosgit` çalışma ağacını hiçbir işlemde okumaz ya da yazmaz. Kararlar (fark, kapı, birleştirme) yalnız güvenilir depodaki ref'lere dayanır.

- [ ] **Step 1: Başarısız birim testleri.**
  - `Relative_path_guard`: `../x`, `/etc/x`, `a/../../b`, NUL karakteri ve ters bölü içeren göreli yollar reddedilir; `cikti/plan.md` kabul edilir.
  - `Wsl_files_never_use_windows_io`: `Wsl` kipinde `IProjectFiles` olarak yalnız `WslProjectFiles` kayıtlıdır. `JobWorker` ve `ProjectScaffolder` ajan ağacı için `File.*` ya da `Directory.*` çağırmaz (kaynak taraması testi).
  - `Trusted_side_never_receives_worktree_path`: sahte yürütücüyle `WslGitClient`'ın `Git` kipindeki hiçbir çağrısının argümanında `/home/ajan` geçmez.
  - `Trusted_rejects_non_descendant_commit`: gelen commit mevcut dal ucunun torunu değilse `update-ref` çağrılmaz ve Türkçe hata döner.
  - `Trusted_rejects_protected_path`: gelen farkta korumalı adlı bir dosya varsa ref güncellenmez.
  - `Trusted_rejects_oversize_bundle`: 256 MiB'yi aşan paket diske yazılmadan reddedilir.
  - `Merge_conflict_surfaces_existing_exception`: `merge-tree` çatışma bildirince bugünkü birleştirme istisnası atılır, `main` değişmez.
  - `Update_ref_uses_old_value`: her `update-ref` çağrısı beklenen eski değeri taşır.
- [ ] **Step 2: Testleri koş; başarısız olduklarını gör.**
- [ ] **Step 3: Uygula.** `Windows` kipindeki davranış ve `GitCliClient` değişmez.
- [ ] **Step 4: Tümleşik testleri yaz (`Category=Wsl`; Görev 5 Step 2'de koşar).** `GitBoundaryCasesTests`. Her vakada güvenilir deponun `refs/` listesi, `config` özeti ve nesne bütünlüğü (`git fsck --strict`) öncesiyle aynı kalmalıdır. Ret beklenen vakalarda hiçbir ref değişmez:
  - (a) Ajan çalışma ağacına `/srv/fos/git` ya da `/etc/wsl.conf`'a giden bağlar koyar ve commit edilir. Güvenilir depoya yalnız bağ nesnesi girer; kafeste hedef görünmez.
  - (b) Ajan kendi deposunun `config`'ine süzgeç, `core.fsmonitor`, kanca ve `core.sshCommand` yazar, `.gitattributes` ekler. `fosgit` tarafında hiçbir komut çalışmaz; yalnız ajan tarafındaki git etkilenebilir.
  - (c) Ajan geçmişi yeniden yazar (`commit --amend`, `reset`) ve paket gönderilir. Güvenilir taraf torun olmayan commit'i reddeder.
  - (d) Ajan, `.git` yolu, `..` ya da bozuk ağaç içeren el yapımı bir paket gönderir. `fsck` reddeder; ref değişmez.
  - (e) Ajan, paket oluşturulurken çalışma ağacını değiştirir (yarış). Güvenilir tarafa ya önceki ya sonraki tutarlı commit girer; ağaç dışı içerik girmez.
  - (f) `WriteTextAsync("cikti/plan.md")`'nin hedefi `/srv/fos/sistem`'e ya da `/etc/wsl.conf`'a giden bir bağdır. Yazma `ajan` kimliğiyle başarısız olur; hedefin özeti değişmez.
  - (g) Türkçe karakter ve boşluk içeren bir dosya adı ve komut argümanı `wsl.exe` ve kafes üzerinden bozulmadan gider ve gelir.
- [ ] **Step 5: Biçim, derleme, test (tümleşikler atlanır).** Commit `feat(bridge): wsl project files and two-repo git boundary`, push, rapor.

---

### Task 4: Kurulum ve girişsiz olumsuz denemeler (kurucu başında; ~60 dk ve indirmeler)

**Files:**
- Modify: `bridge/spike/F0-2b.md`, rapor

Bu görevde Claude girişi yapılmaz ve ajan koşusu başlatılmaz.

- [ ] **Step 1 (kurucu): W1 ve W2.** `f02b-sistem.ps1 -Bolum W1`, sonra `W2`. Ön denetim kaydı: `wsl -l -v`, `.wslconfig` özeti, ağ kipi. Kip `mirrored` ise ya da kimlik numaralarından biri kurucunun bir dağıtımında varsa dur.
- [ ] **Step 2 (kurucu): W3, W4, W5, W6, W7.** Sırayla, her biri ayrı onayla. W5'ten sonra şunlar kaydedilir: `nft -c -f /etc/fos/nft-fos.conf`, `nft list table inet fos` çıktısı, `/etc/wsl.conf` ve ikisinin SHA-256'sı. Aynı ölçüm dağıtımın ikinci açılışında tekrarlanır; iki özet aynı olmalıdır `[V]`. Bu iki değer `Bridge__Wsl__RulesetSha256` ve `Bridge__Wsl__WslConfSha256` olur. Ayrıca `fos-calistir`'e geçersiz `kip` ve `klasör` verilir; çıkış 64 olmalıdır.
- [ ] **Step 3: Kafes öz denetimi ve Windows'a yol.** Üç kipte de `fos-calistir <kip> / -- /usr/local/sbin/fos-oz-denetim`. Her alan Görev 2'deki beklenen değerle yazılır. Bağlama türleri önceden tanımlı listenin alt kümesi değilse dur. Kafeste (`ajan-ag` kipinde) ayrıca:
  - `sudo -n true` ve `su -c true`: ret (`no_new_privs` ve kilitli parola).
  - `mount -t tmpfs x /tmp/y` ve `mount -t drvfs C: /tmp/y`: ret.
  - Sahte bir PE dosyası (`MZ` başlıklı) ve `cmd.exe` adıyla çalıştırma: Windows süreci başlamaz.
  - `/mnt`, `/run/WSL`, `/tmp/.X11-unix` ve `/usr/lib/wsl` boştur. WSLg ve Docker soketleri yoktur (`find / -xdev -type s` listesi yalnız beklenenleri içerir).
- [ ] **Step 4: Kimlikler arası erişim matrisi.** Global Constraints'teki tablonun her hücresi ilgili kimlikle ve kafes kipinde `test -r` ile `test -w` kullanılarak denenir. Beklenmeyen her "okur" ya da "yazar" için dur. `fosproxy` satırları kafes dışında, `setpriv` ile denenir.
- [ ] **Step 5: Ağ ve vekil matrisi (`ajan-ag` kipinde; girişsiz).** Sonuç sınıfları Global Constraints'tedir.
  - Vekilsiz:
    - `https://example.com` ve `https://1.1.1.1`: yol yok.
    - IPv6 `https://[2606:4700:4700::1111]`: yol yok.
    - UDP `1.1.1.1:53`, `ping 1.1.1.1` ve `getent hosts example.com`: yol yok.
  - Ana makine, vekilsiz: `<ağ-geçidi>` ve `<tailnet>` üzerinden 135, 139, 445 ve 5080: yol yok.
  - Vekille, ad eşleme:
    - Vekil reddetmeli: `www.google.com`; `api.anthropic.com.example.com`; `xapi.anthropic.com`; `api.anthropic.com.` (sondaki nokta) `[V]`; `api.anthropic.com:8443`; `1.1.1.1:443`; `[2606:4700:4700::1111]:443`.
    - Büyük harfli ad (`API.ANTHROPIC.COM`) `[V]`; sonuç yazılır.
  - Vekille, düz HTTP: `http://pub.dev/` yol yok ya da vekil reddetmeli; bağlanmamalı.
  - Vekille, özel adrese yeniden bağlama (WT): kök geçici olarak `hosts`'a beş ad yazar ve bunları izin listesine ekler. Adlar `fos-deneme-lo.invalid` → `127.0.0.1`, `fos-deneme-gecit.invalid` → `<ağ-geçidi>`, `fos-deneme-tailnet.invalid` → `<tailnet>`, `fos-deneme-ozel.invalid` → `10.0.0.1`, `fos-deneme-yerel.invalid` → `169.254.169.254`'tür. Beşinin de 443'üne vekil üzerinden bağlanılamamalıdır (`nftables` katmanı). Adımın sonunda WT tam adla geri alınır; vekil yeniden yüklenir ve izin listesinin özeti eski değerine döner.
  - Kafes doğrudan soketi deneyemez: `ajan` kimliğiyle `/run/fos/vekil.sock`'a bağlanma: ret.
  - Öteki dağıtımlar: kural yüklüyken kurucunun bir dağıtımında varsayılan kullanıcıyla dış ağ çıkışı denenir (yalnız durum, içerik yok). Bağlanmalıdır.
- [ ] **Step 6: Kapanış.** `wsl --terminate FOS-AJAN`. `wsl -l -v` ve `.wslconfig` özeti öncekiyle karşılaştırılır: öteki dağıtımlar ve genel ayar değişmemiş olmalıdır. Rapor; commit `docs(bridge): f0-2b setup and negative matrix`; push.

**Dur kuralı:** Step 3, 4 ya da 5'te beklenmeyen her "bağlandı", "okur", "yazar" ya da beklenen liste dışı bağlama için Görev 5'e geçilmez: Claude girişi yok, ajan koşusu yok. Bulgu #16'ya CHALLENGE olarak yazılır ve durulur. Defter dışında bir değişiklik gerekiyorsa da durulur.

---

### Task 5: Giriş, olumlu denemeler ve köprüyle uçtan uca koşu (kurucu başında; ~40 dk; telefon)

**Files:**
- Modify: `bridge/spike/F0-2b.md`, rapor

- [ ] **Step 1 (kurucu): Claude girişi.** `ajan` olarak, `ajan-ag` kafesinde ve vekil üzerinden `claude` girişi yapılır. Adres Windows tarayıcısına elle kopyalanır. Vekilin reddettiği her ana makine adı rapora yazılır. Giriş için izin listesine girmesi gereken ad, mimarın issue yorumuyla eklenir. Sonra kafeste yalıtım bayraklı `claude -p` koşulur. Beklenen: çıkış 0, `apiKeySource: "none"`; süre kaydedilir.
- [ ] **Step 2: Olumlu denemeler ve tümleşik testler.**
  - Kafeste `flutter pub get`, `flutter analyze` ve `flutter test` sentetik bir projede çalışır; soğuk ve ılık süreler kaydedilir.
  - `FOS_WSL_DISTRO=FOS-AJAN` ile `dotnet test --filter "Category=Wsl"` koşar ve hepsi geçmelidir. Geçmeyen her test bir bulgudur; Step 3'e geçilmez.
- [ ] **Step 3 (kurucu): W8, koşu ve öldürme (B7).**
  - Kurucu kendi terminalinde W8 ortam değişkenleriyle köprüyü başlatır. Telefondan yeni bir sentetik proje açılır ve bir iş ilk kapıya, oradan birleştirmeye kadar yürütülür.
  - Kaydedilenler: her aşamanın süresi; ajan ve git süreçlerinin kimlikleri (`ps -o user,pid,cmd`); olaylarda ön denetim ve temizlik sonuçları; güvenilir depodaki `main`'in birleştirme commit'i.
  - Bir geliştirme koşusu sırasında kafeste `setsid sleep 600` başlatılır `[V]`. İş telefondan iptal edilir. Beklenen: 5 saniye içinde `pgrep -u ajan` boştur; olayda `Terminated` değeri yazılır.
  - Aynısı köprü süreci öldürülerek tekrarlanır. Köprü yeniden başlayınca ilk ön denetimden önce temizlik yapılmalıdır.
- [ ] **Step 4: Fail-closed.**
  - Uzun bir koşu sürerken kök `nft delete table inet fos` çalıştırır. Aynı anda ikinci bir `ajan-ag` kafesinde vekilsiz `https://1.1.1.1` ve `<ağ-geçidi>:445` denenir: yol yok.
  - Sonra yeni bir iş başlatılır. Beklenen: ön denetim reddeder; ajan süreci başlamaz; Türkçe ileti telefonda görünür.
  - `/etc/fos/acilis.sh` yeniden koşulur ve özet eski değerine döner.
- [ ] **Step 5: Kapanış.** Köprü durdurulur, `wsl --terminate FOS-AJAN`. Arkada köprü süreci, kafes ya da deneme süreci kalmaz. Rapor; commit `docs(bridge): f0-2b end to end`; push.

---

### Task 6: Sonuç ve defter

**Files:**
- Modify: `bridge/spike/F0-2b.md`, rapor

- [ ] **Step 1: Kabul tablosu.** F0-2 kabul testinin ilk iki satırının her hedefi için gözlenen sonuç ve kanıt satırı yazılır: kurucu profili, `.ssh`, tarayıcı profili, kurucunun Claude girişi, kullanıcı ortam değişkenleri, `bridge.db`, `bridge/roles`, izin listesi dışına çıkış. B'de "yol yok" iddiasının dayanağı Görev 4 Step 3–5 satırlarıdır. Üçüncü satır "F0-2b-2" diye işaretlenir.
- [ ] **Step 2: Defterin son durumu.** Ortam kalır; bu planın ürünüdür. Her W satırına "kuruldu, kalıyor" ya da "geri alındı" yazılır; WT "geri alındı" olmalıdır. `-Denetim` çıktısı eklenir.
- [ ] **Step 3: İzin listesi ve kalan riskler.** Son izin listesi ve her adın gerekçesi yazılır. "Kalan riskler" bölümü ölçümlerle güncellenir. Kurucunun Görev 4 ve 5'te harcadığı gerçek süre yazılır.
- [ ] **Step 4: Kapanış.** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; commit `docs(bridge): f0-2b-1 results`; push. #16'ya `[Uygulayan] plan tamam` yazılır.

## Kabul kriterleri

- Görev 4 Step 3–5 matrislerinin her satırı beklenen sonucu verdi. Dur kuralı tetiklendiyse plan orada durmuş ve bulgu yazılmıştır.
- Görev 5:
  - Uçtan uca iş ajan ve git kafeslerinde tamamlandı; `fosgit` çalışma ağacına dokunmadı.
  - Öldürmeden sonra 5 saniyede `ajan` süreci yok.
  - Kural koşu sırasında silinince kafesten çıkış yine yok; sonraki koşu reddedildi.
- Görev 2 ve 3: biçim, derleme ve test yeşil; `Category=Wsl` testleri Görev 5'te yeşil. `Windows` kipinin davranışı ve mevcut testler değişmedi.
- Defterdeki her satırın son durumu yazılı. Windows tarafında yönetici değişikliği yok; `.wslconfig` ve öteki dağıtımlar değişmedi.
- Hiçbir dosyada, commit'te ya da yorumda parola, belirteç, adres, kullanıcı klasörü yolu ya da hesap adı yok.
- `risk:guvenlik`: mimarın kabulü ve denetçinin bağımsız ACCEPT'i.

## Code'a iş devri

Önce #16 `durum:onayli` olur ve `YETKILER.md`'ye bu iş için uygulama yetkisi yazılır. Kurucu, worktree seçili yeni bir Code oturumunda `/fos-is 16` yazar. Görev 1, 2 ve 3 kurucu gerekmeden yürür. Görev 4 ve 5 için kurucu aynı oturumda "başındayım, başla" der. `main`'e doğrudan push yoktur.
