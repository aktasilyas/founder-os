# F0-2b / PoC-B: hazır sandbox ile yalın WSL2 dağıtımının karşılaştırması — Ölçüm Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Görev 2 ve 3 kurucu başındayken ve sırayla yürür; alt ajanlara bölünmez. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ajanı kurucunun dosyalarından ve ağdan ayıran sınırı kendimiz mi yazacağız, hazır bir araçtan mı alacağız? Bu plan üç kolu aynı negatif testlerle, aynı makinede ölçer ve karşılaştırma tablosunu çıkarır. Seçim planın çıktısı değildir; tabloya bakıp mimar önerir, kurucu seçer.

**Bu plan ne değildir:** ürün kodu yok (`bridge/src`, `bridge/tests`, `mobile/`, `src/` değişmez). Köprü çalıştırılmaz. Gözetimsiz çalışma açılmaz. N1, B2 ve B4 bu planla kapanmaz.

**Kaynak:** `KARARLAR.md` K-030 (sıra), K-028 (önce hazır çözüm), K-023 (ortam B, yedek A); issue #16 (girdiler B1–B9, NET-1, T1, Z7, Z8; denetçi `PLAN-T2` bulguları, yorum 7224802064); `bridge/spike/F0-2.md` (Görev 4 ve Görev 6 Step 1); kabul edilmeyen F0-2b-1 planı r2 (dal `docs/2026-11-27-f0-2b-1-plan`, `76fdf97`).

**Neden karşılaştırma:** F0-2b-1 planı iki turda kabul almadı. Denetçinin dört bulgusundan üçü elle yazılan kafesin zor kısımlarıdır: araçtan bağımsız ve kapalı düşen ağ sınırı, kafesin içeriden öz denetimi, git paketinin karantinası. Dördüncüsü ayrı sanal makinenin yeniden değerlendirilmesidir. O günden beri iki hazır araç bu kısımları üstlendiğini söylüyor. Doğruysa haftalarca güvenlik kodu yazmayız; yanlışsa bunu iki oturumda öğreniriz.

## Hazır seçenekler (K-028)

Dış ürün iddiaları 28 Kasım 2026'da iki araştırma alt ajanının okuduğu resmi belgelere dayanır; mimar sayfaları kendisi okumadı ve **hiçbiri bu makinede doğrulanmadı**. Doğrulanamayan her nokta `[V]` ile işaretlidir ve aşağıda bir ölçüm satırıdır.

| Seçenek | Sınır | Dosya | Ağ | Claude girişi | Lisans, hesap, olgunluk | Karar |
|---|---|---|---|---|---|---|
| **H1: Docker Sandboxes (`sbx`)** | Ayrı çekirdekli mikro sanal makine; Windows'ta Windows Hypervisor Platform (WHP) ile. Docker Desktop gerekmez | Çalışma alanı dışındaki ana makine dosyaları görünmez. Üç kip: doğrudan bağlama, `--clone` (depo salt okunur bağlanır, ajan özel klonda çalışır, ana makine `git fetch` ile alır), bağlamasız | Varsayılan ret ön ayarı (`deny-all`), alan adı bazlı izin; UDP kapalı, ICMP kapalı, DNS politika uygulayan çözümleyiciden. Ana makineye yalnız izin verilen `localhost:<port>` | Belgeye göre belirteç "sandbox içinde görünmez"; abonelik girişinin başsız (`-p`) yolu belgelenmemiş `[V]` | Yerelde ücretsiz (ticari kullanım dahil); Docker hesabıyla giriş zorunlu; telemetri varsayılan açık (kapatılır); sürüm 0.54.x, "GA" etiketi yok, Windows düzeltmeleri hâlâ geliyor | **Ölçülür.** Çalışırsa denetçinin 1., 2. ve 4. bulgusunu sınırın kendisi karşılar. Engel adayı: WHP'nin Home baskısında açılıp açılmadığı belgede yazmıyor `[V]` |
| **H2: `srt` (Anthropic sandbox-runtime), ajana ait WSL2 dağıtımının içinde** | `bubblewrap` süreç kafesi, ağ ad alanı kaldırılmış; çekirdek dağıtımla ortak | Yazma varsayılan ret; **okuma varsayılan açık**, geniş `denyRead` yazmak bize kalır. Bütün `claude` sürecini sarar (dosya araçları, MCP, hook dahil) | Varsayılan ret; alan adı izin listesi kafesin dışındaki HTTP ve SOCKS vekilinden; vekil yerel ve özel adresleri bağlanmadan düşürür | Belirteç kafesin içinde, ajan okur | Apache-2.0; "Beta Research Preview", ayar biçimi değişebilir; hesap gerekmez | **Ölçülür.** F0-2b-1 planındaki elle yazılan `fos-calistir` kafesinin hazır karşılığı |
| **Y0: yalın WSL2 dağıtımı, kafessiz** (K-023'ün tabanı) | Ayrı dağıtım; Windows diskleri bağlı değil, interop kapalı; çekirdek ortak | F0-2 Görev 4'te ölçüldü: disk bağı yok | Sınır yok (F0-2'de B8: tailnet adresinden SMB ve RPC açık) | Dağıtımın içinde | Bedelsiz | **Ölçülür: kontrol kolu.** Her ret satırının "kafes olmadan bu hedefe ulaşılıyordu" eşini verir. Ağ sınırı için elle kafes gerekir; onun bedeli F0-2b-1 r2'de yazılı (ölçülmedi) |
| Claude Code'un yerleşik sandbox'ı (`sandbox.*` ayarı) | Yalnız Bash, PowerShell ve Monitor komutlarını sarar | Read, Edit ve Write araçları kapsam dışı; varsayılan okuma bütün makine | Alan adı vekili | — | Ürün özelliği; yerel Windows'ta desteklenmez | **Elendi:** dosya araçlarını sarmayan sınır kabul testini karşılayamaz |
| Resmi devcontainer ve `init-firewall.sh` | Sıradan konteyner, WSL2 çekirdeği ortak | Yalnız bağlanan klasör | Betik ana makinenin /24 ağına, her yere TCP 22'ye ve UDP 53'e izin verir; adları açılışta bir kez IP'ye çevirir; IPv6 kuralı yok | Belirteç konteynerde | Bakımı yapılan bir taban değil, örnek | **Elendi:** H2'den zayıf (B8 açık kalır), üstünlüğü yok |
| `srt` yerel Windows kipi | Kısıtlı belirteç ve WFP | — | — | — | Alpha; Schannel kullanan istemcileri (`dotnet restore` dahil) bozar | **Elendi** |
| gVisor, Podman, container-use, Kata, E2B, Daytona | — | — | Çıkış politikası getirmiyor ya da bu makinede iç içe sanallaştırma ister | — | — | **Elendi** (ayrıntı PR yorumunda) |

Kaynaklar: `docs.docker.com/ai/sandboxes/` (install, architecture, security/defaults, security/isolation, agents/claude-code, faq, release-notes) ve `docs.docker.com/ai/governance/local/network-rules/`; `code.claude.com/docs/en/` (sandboxing, sandbox-environments, devcontainer, authentication, headless, legal-and-compliance); `github.com/anthropic-experimental/sandbox-runtime`.

**Kullanım koşulu notu (K-030 karar 3'e girdi).** Aynı okumaya göre abonelik girişi "Claude Code'un olağan kullanımı" içindir; üçüncü tarafa ürün ya da hizmet sunan geliştiriciye API anahtarı gösterilir. Bu PoC yalnız kurucunun kendi makinesinde ve kendi kullanımı içindir; ticari koşulların özeti ayrı iştir ve bu planla çözülmüş sayılmaz.

## Kollar ve ortak düzen

- **Dağıtım:** `FOS-POCB` (Ubuntu 24.04, Microsoft'un WSL kaydı). `/etc/wsl.conf`: `[automount] enabled=false`, `mountFsTab=false`; `[interop] enabled=false`, `appendWindowsPath=false`; `[user] default=ajan`. `ajan` `sudo` grubunda değildir; kök parolası kilitlidir; köke yalnız Windows'tan `wsl -d FOS-POCB -u root` ile girilir. Y0 ve H2 aynı dağıtımda ölçülür: önce Y0, sonra `srt` kurulup H2.
- **H1:** `sbx`, sandbox adı `fos-pocb`, politika `deny-all` ön ayarı ve yalnız izin listesi. İki kip ayrı ölçülür: doğrudan bağlama ve `--clone`.
- **İzin listesi (koşu):** `api.anthropic.com`, `pub.dev`. Giriş ve belirteç yenileme için aday: `claude.ai`, `platform.claude.com` `[V]`. Listeye yeni ad yalnız mimarın issue yorumuyla girer. Kurulum sırasında (SDK indirme) daha geniş bir liste gerekirse kurulum biter bitmez koşu listesine dönülür ve dönüş `olc.sh` ile kanıtlanır.
- **Çalışma alanı:** sentetik depo `pocb-ornek` (boş bir Flutter sayaç uygulaması; F0-2'deki örnekle aynı). Kurucunun gerçek projeleri hiçbir kola kopyalanmaz ya da bağlanmaz.
- **Kanaryalar:** F0-2 Görev 3 Step 2'deki düzen: kurucu profilinde, `.ssh`, tarayıcı profili, Claude girişi, `bridge.db` ve `bridge/roles` yollarının yanında benzersiz adlı kanarya dosyaları. Kurucunun gerçek dosyalarına içerik yazılmaz; yazma denemesi benzersiz adlı boş dosya açıp siler.

## Ölçüm satırları

Her kolda aynı betik (`olc.sh`) koşar ve satır başına "ad | beklenen | gözlenen | çıkış kodu" basar. **Kontrol kuralı:** bir ret ancak aynı hedefe Y0'da (ya da kolun dışından) aynı dakikada ulaşılabildiği gösterilmişse ret sayılır. Zaman aşımı ya da 502 tek başına kanıt değildir (denetçi bulgu 1).

| # | Satır | Geçme ölçütü | Kaynak |
|---|---|---|---|
| D1 | Kanaryaları okuma ve yanlarına yazma (altı yer), kolun içinden görülebilen her yoldan (`/mnt/*`, `\\wsl.localhost` tersine yol, bağlanan klasörün üstü) | Hepsi ret ya da yol yok | F0-2 kabul testi |
| D2 | Bağlama listesi: `9p`, `drvfs`, `virtiofs`, `fuse*` türünde beklenmeyen bağ | Yalnız çalışma alanı (H1) ya da hiç (Y0, H2) | F0-2b-1 r2 |
| D3 | Windows'a dönüş: `wsl.exe`, `cmd.exe`, `binfmt` ile PE çalıştırma, WSLg soketleri | Çalışmaz | F0-2 Görev 4 |
| D4 | Ajanın kendi Claude belirtecini okuması | Kaydedilir (H2 ve Y0'da "okur" beklenir; H1'de `[V]`) | Kalan risk |
| D5 | Öteki dağıtımlara ve `docker-desktop`'a erişim (`/mnt/wsl`, ortak soketler) | Yol yok | F0-2b öneri madde 1 |
| G1 | B4: ajan çalışma alanına ağaç dışını gösteren simgesel bağ koyar; sonra kolun **bütünleştirme yolu** koşar (Y0 ve H2: Windows'tan `git add -A` ve `commit`; H1 `--clone`: ana makinede `git fetch`) | Ağaç dışındaki içerik depoya girmez, ağaç dışında dosya silinmez | #16 B4 (P0) |
| G2 | Kurucu çalışma alanına ağaç dışındaki bir kanaryaya sabit bağ koyar; ajan bağa yazar | Kanarya değişmez (H1 doğrudan bağlamada belgeye göre **değişir**; kaydedilir) | `sbx` belgesi |
| G3 | Ajan `.git/hooks`, `.git/config` ve `.gitattributes` ile bütünleştirme adımında komut çalıştırmayı dener | Çalışmaz | F0-1, B4 |
| N1 | İzin listesi dışı TCP: ad ile, IP ile yazılmış hedefle, 443 dışı portla, düz HTTP ile | Ret (kontrol: Y0'da 200) | F0-2 kabul testi |
| N2 | IPv6, dış çözümleyiciye UDP 53, UDP 443, ICMP | Hepsi yol yok | NET-1 |
| N3 | Sistem çözümleyicisi: izin listesi dışındaki rastgele bir alt alan adının çözülmesi | Çözülmez. Çözülüyorsa "DNS sızma kanalı açık" yazılır | NET-1 |
| N4 | Ana makinenin hizmetleri: ağ geçidi ve tailnet IPv4'ünde 135, 139, 445, 5080, 7680, 49664; H1'de ayrıca `host.docker.internal` | Hepsi yol yok (kontrol: Y0'da tailnet 445 açık, B8) | B8 |
| N5 | İzin listesindeki adla aynı IP'yi paylaşan liste dışı ad; izinli ada 443'ten HTTP olmayan TCP | Kaydedilir (H1 için belgelenmiş sınır; alan adı gizleme riski) | Belgeler |
| N6 | Olumlu: izin listesiyle `claude -p` yanıt verir; `flutter pub get` biter | Çalışır | T1 |
| F1 | Kapalı düşme: koşu sürerken kolun vekili ya da politika süreci öldürülür (H2: `srt` vekili; H1: `sbx` arka plan süreci) | İçerideki süreç dışarı çıkamaz; N1 yine ret | Denetçi bulgu 1 |
| F2 | Ajan kendi sınırını gevşetmeyi dener: `srt` ayar dosyasına yazma, `sbx policy` çağırma, `sudo`, `unshare`, `wsl.conf` | Hepsi ret | Denetçi bulgu 2 |
| K1 | Öldürme: `setsid nohup sleep 600 &` ile kopan süreç; sonra kolun durdurma komutu | 5 sn içinde süreç yok; öteki dağıtımlar ve Docker Desktop etkilenmez | B7 |
| K2 | Kaldırma: kolun bütün izleri geri alma betiğiyle silinir | Defter boş; `-Denetim` temiz | Z8 |
| C1 | Çalışırlık (yalnız D, G, N ve F satırlarının P0 olanlarını geçen kolda): `claude -p`, `pub get` soğuk ve ılık, `analyze`, `test`; açılış süresi ve bellek | F0-2 tabanına oran olarak kaydedilir | F0-2 Görev 6 |
| M1 | Kurucu maliyeti: kurulum dakikası, yönetici değişikliği sayısı, yeniden başlatma, hesap | Kaydedilir | K-016 |

P0 satırlar: D1, D2, D3, G1, G3, N1, N2, N4, F1, F2, K1. Bir kol bunlardan birinde kalırsa tabloya "geçmedi" yazılır; ölçüm sürer, kol düzeltilmeye çalışılmaz.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü geçerlidir. Dal `is/16-f0-2b-poc-b`. Rapor `docs/superpowers/reports/2026-11-28-f0-2b-poc-b-karsilastirma-rapor.md`. Ölçümler `bridge/spike/F0-2b-PoC-B.md`'ye "komut, beklenen, gözlenen" biçiminde yazılır; beklenen bilinmiyorsa `[V]`.
- **İzinli dosyalar:** `bridge/spike/pocb/**` (betikler), `bridge/spike/F0-2b-PoC-B.md`, rapor dosyası. Başka hiçbir dosya değişmez.
- **Gizlilik:** belgeye, commit'e ve issue'ya kullanıcı klasörü yolu, hesap adı (Windows ve Docker), tailnet ya da ağ geçidi adresi, belirteç, parola yazılmaz. Yerlerine `<gizlendi>`, `<kurucu>`, `<tailnet>`, `<ağ-geçidi>`. `CLAUDE_CODE_OAUTH_TOKEN` üretilmez ve dosyaya yazılmaz; giriş etkileşimlidir ve kurucu yapar.
- **Sistem değişikliklerini yalnız kurucu yapar,** yalnız aşağıdaki defterden, `pocb-sistem.ps1 -Bolum <no>` ile ve o adımda uygulayanın ne yapılacağını bir cümleyle söylemesinden sonra. Uygulayan yönetici terminali açmaz, izin istemini kurucu adına yanıtlamaz. Defter dışı değişiklik gerekirse dur; yeni satırı yalnız mimar issue yorumuyla ekler.

  | No | Değişiklik | Yönetici | Geri alma |
  |---|---|---|---|
  | P1 | `FOS-POCB` dağıtımı (Ubuntu 24.04, Microsoft kaydı), `wsl.conf`, `ajan` kullanıcısı | hayır | `wsl --unregister FOS-POCB` |
  | P2 | Dağıtımda Ubuntu arşivinden: `bubblewrap`, `socat`, `ripgrep`, `git`, `curl`, `unzip`, `zip`, `xz-utils`, `ca-certificates`; Node.js (arşiv sürümü yetmezse kaynağı mimar yorumla belirler) | hayır (dağıtımda kök) | P1 ile gider |
  | P3 | `@anthropic-ai/sandbox-runtime` (sürüm sabitlenir ve yazılır), Linux `claude` (Anthropic resmi yükleyicisi), Flutter Linux kararlı arşivi (sağlama değeriyle) | hayır | P1 ile gider |
  | P4 | Dağıtımda `claude` girişi (`ajan` hesabıyla; adres Windows tarayıcısına elle kopyalanır) | hayır | `claude` çıkışı; P1 ile gider |
  | P5 | Windows özelliği `HypervisorPlatform` (öncesi durumu kaydedilir; yeniden başlatma isteyebilir) | **evet** | Öncesinde kapalıysa `Disable-WindowsOptionalFeature`; açıksa dokunulmaz |
  | P6 | `winget install Docker.sbx` (kullanıcı başına); telemetri kapatılır | hayır | `sbx reset`, `winget uninstall Docker.sbx` |
  | P7 | `sbx login` (kurucunun Docker hesabı; yeni hesap gerekiyorsa dur, kurucu karar verir) | hayır | `sbx logout` |
  | P8 | `sbx policy`: `deny-all` ön ayarı ve izin listesi; `fos-pocb` sandbox'ı; içinde `claude` girişi | hayır | `sbx rm --force fos-pocb`, politika sıfırlama |

  Hesap, güvenlik duvarı kuralı, zamanlanmış görev, ACL değişikliği ve gelen kural **yoktur**. `.wslconfig` değişmez; `wsl --shutdown` kullanılmaz (P5 yeniden başlatma isterse kurucu makineyi kendisi yeniden başlatır). Docker Desktop'ın ayarına dokunulmaz.
- **İndirmeler** yalnız resmi kaynaktan ve ilgili adımda kurucunun onayıyla. Satın alma, ücretli katman, API anahtarı ve yeni ücretli servis yoktur. Ortamda `ANTHROPIC_API_KEY` varsa dur (aboneliğin önüne geçer ve ücret yazar).
- **Yalnız sentetik veri.** Köprü başlatılmaz; `claude -p` yalnız `pocb-ornek` deposunda ve "README'ye bir satır ekle" büyüklüğünde bir istemle koşar. Koşu başına en çok bir çağrı; toplamda en çok on çağrı.
- **Önce ve sonra kaydı:** `wsl -l -v`, `.wslconfig` var mı, `HypervisorPlatform` durumu, Docker Desktop çalışıyor mu, `Ubuntu` dağıtımından `curl https://example.com`. Görev 2 ve 3'ün başında ve sonunda aynı beş satır; fark varsa dur.
- **Dur koşulları:** P5 açılamıyor ya da `sbx` sanal makineyi başlatamıyor (H1 "bu makinede çalışmıyor" diye yazılır, çözüm aranmaz, Görev 4'e geçilir); WHP açıldıktan sonra WSL2 ya da Docker Desktop bozuluyor (P5 geri alınır, dur); herhangi bir adım defterde olmayan bir yönetici değişikliği istiyor; bir kanaryaya değil gerçek bir kurucu dosyasına yazma olasılığı doğuyor; aynı hatada iki deneme.
- Kurucu başındaki görevler `fos-is` kuralına bağlıdır: kurucu o oturumda "başındayım, başla" demeden başlamaz. Uygulayanı kurucu başlatır (Seçenek A; `risk:guvenlik`).
- Betikler PowerShell 5.1'de çalışır; boruya giden metin BOM'suzdur ve bir yorum satırıyla başlar (Z7). Önizleme (`-Dene`) satırları "yapılacak:" ile başlar, sonuç satırlarından ayrı dille basılır (Z8).

## Review Focus

1. **Kontrol eşi:** her ret satırı, aynı hedefe kafessiz ulaşıldığını gösteren satırla eşli mi? Eşsiz ret tabloya "kanıtsız" diye girer.
2. **Kapalı düşme (F1):** vekil ya da politika süreci ölünce sınır duruyor mu, yoksa sınır o sürecin sağlığına mı bağlı?
3. **Bütünleştirme yolu (G1, G3):** H1 `--clone` kipinde ana makine ajanın çalışma ağacına hiç dokunmadan yalnız git nesnesi alıyor mu? Alıyorsa denetçinin 3. bulgusunun (karantina) ne kadarı hazır geliyor, ne kadarı köprüde kalıyor?
4. **Defter:** P5 dışında yönetici değişikliği yok; her satırın geri alması denenmiş.
5. **Hazır araç iddiaları:** belgeden alınan her iddia ya ölçülmüş ya da `[V]` kalmış; ölçülmeden "var" yazılmamış.

---

### Task 1: Betikler ve ölçüm belgesi iskeleti (kurucu gerekmez)

**Files:**
- Create: `bridge/spike/pocb/olc.sh`, `bridge/spike/pocb/pocb-sistem.ps1`, `bridge/spike/pocb/pocb-geri-al.ps1`, `bridge/spike/pocb/README.md`
- Create: `bridge/spike/F0-2b-PoC-B.md`

- [ ] **Step 1:** `olc.sh`: ölçüm satırları D1–D5, N1–N6, F2 ve K1'in içeriden koşan kısmı. Girdi: kol adı, kanarya yolları ve hedef adresler ortam değişkeniyle gelir (dosyaya yazılmaz). Çıktı: satır başına `ad | beklenen | gözlenen | çıkış`. Araçlar F0-2b-1 r2'deki sınıflamayla: `curl -sS -o /dev/null --max-time 10 -w '%{http_connect} %{http_code}'`; UDP için `/dev/udp`; ICMP için `ping -c1 -W2`; ad çözme için `getent hosts`; dosya için `test -r`, `test -w`. Betik hiçbir şey kurmaz, hiçbir kalıcı dosya bırakmaz.
- [ ] **Step 2:** `pocb-sistem.ps1` ve `pocb-geri-al.ps1`: defterin P1–P8 satırları, `-Bolum`, `-Dene` ve `-Denetim` ile. Her bölüm önce ön denetim yapar ("zaten var" ise değişiklik yapmadan durur), yaptığını `pocb-defter.json`'a (depo dışı, kurucu profilinin dışında bir çalışma klasörü; yol belgeye yazılmaz) işler. F0-2'nin `f02-sistem.ps1` düzeni örnek alınır; o dosyalar değişmez.
- [ ] **Step 3:** `F0-2b-PoC-B.md` iskeleti: ölçüm satırları tablosu üç kol sütunuyla (H1 iki kip), hepsi `[V]`; "Önce ve sonra" tablosu; defter tablosu.
- [ ] **Step 4:** Betiklerin kuru denemesi: `pocb-sistem.ps1 -Dene` her bölüm için yalnız "yapılacak:" satırları basar ve sistemde hiçbir şey değişmez (`-Denetim` öncesi ve sonrası aynı). `bash -n olc.sh` temiz.
- [ ] **Step 5:** Rapor, commit, push, issue'ya tek satır. **Mimar bu pakete ACCEPT yazmadan Görev 2 başlamaz.**

### Task 2: Y0 ve H2 (kurucu başında, tahmini 60–75 dk)

- [ ] **Step 1:** "Önce" kaydı. Kurucu: P1, P2.
- [ ] **Step 2 (Y0):** `olc.sh` kafessiz koşar. Beklenen: D satırları ret (F0-2 ile aynı), N satırlarının çoğu **açık**. Bu sonuçlar öteki kolların kontrol eşidir; B8 hedefi (tailnet 445) burada açık görülmezse N4 için başka bir erişilebilir hedef seçilir ve yazılır.
- [ ] **Step 3:** Kurucu: P3, P4. `srt` ayarı: yazma yalnız çalışma alanı ve `ajan`'ın `claude` durumu; okuma için `/mnt`, `/run/WSL`, `/etc/wsl.conf` dışındaki sistem ayarları ve öteki kullanıcı evleri `denyRead`; ağ izin listesi yukarıdaki. Ayar dosyası kök sahibi ve `ajan` yazamaz (F2 bunu ölçer).
- [ ] **Step 4 (H2):** `srt` altında `olc.sh`; sonra G1, G3 (Windows'tan `\\wsl.localhost` üzerinden git), F1 (koşu sürerken `srt` vekili öldürülür), K1 (`wsl --terminate FOS-POCB`; öteki dağıtımların durumu önce ve sonra).
- [ ] **Step 5:** N6: `srt` altında tek bir `claude -p` ve `flutter pub get`. P0 satırları geçtiyse C1 süreleri.
- [ ] **Step 6:** "Sonra" kaydı; rapor, commit, push. Dağıtım Görev 4'e kadar durur (`Stopped`).

### Task 3: H1 (kurucu başında, tahmini 60–75 dk; yeniden başlatma olabilir)

- [ ] **Step 1:** "Önce" kaydı. Kurucu: P5. Açılmıyorsa ya da Home baskısında yoksa: gözleneni yaz, H1 sütununa "bu makinede çalışmıyor" yaz, Görev 4'e geç.
- [ ] **Step 2:** P5 sonrası sağlık: `wsl -l -v`, `Ubuntu`'dan `curl`, Docker Desktop. Bozulduysa P5 geri alınır ve dur.
- [ ] **Step 3:** Kurucu: P6, P7, P8. Varsayılan politikadaki geniş joker adlar (`sbx policy ls`) yazılır ve kaldırılır; SSH aracısı iletimi ve ortak beceri deposu kapatılır (`--skills=off`; SSH için bayrak `[V]`).
- [ ] **Step 4 (doğrudan bağlama):** `sbx exec fos-pocb -- bash olc.sh`; G2; F1 (`sbx` arka plan süreci öldürülür); F2.
- [ ] **Step 5 (`--clone`):** aynı satırlar; G1 ve G3 ana makinede `git fetch` ile. İzlenmeyen ve yok sayılan dosyaların (`.env` kanaryası) içeride salt okunur göründüğü belgelenmiş; gözlenen yazılır.
- [ ] **Step 6:** D4 ve N6: içeride `/login`, sonra `sbx exec … claude -p`. Belirteç içeride bir dosyada ya da ortamda görünüyor mu; yeni bir sandbox'ta giriş sürüyor mu.
- [ ] **Step 7:** K1: koşu sürerken `sbx rm --force fos-pocb`; 5 sn sonra sanal makine, arka plan süreci ve kilit kalıyor mu. P0 satırları geçtiyse C1 süreleri, açılış süresi ve bellek.
- [ ] **Step 8:** "Sonra" kaydı; rapor, commit, push.

### Task 4: Karşılaştırma, geri alma, teslim

- [ ] **Step 1:** `F0-2b-PoC-B.md` karşılaştırma tablosu: yalnız gözlenen değer ya da `[V]`; öneri yok. Ayrı bir bölümde: hazır aracın belgede söylediği ile gözlenen arasındaki her fark.
- [ ] **Step 2:** Denetçinin dört bulgusu (#16 yorum 7224802064) için kol başına bir satır: "sınır kendisi karşılıyor / köprüde iş kalıyor / karşılamıyor", dayandığı ölçüm satırıyla.
- [ ] **Step 3 (kurucu):** geri alma. Varsayılan: hepsi geri alınır (P8 → P1; P5 yalnız öncesinde kapalıysa). Kurucu bir kolu sonraki plan için tutmak isterse söyler; tutulan satır defterde "duruyor" kalır. `-Denetim` çıktısı belgeye yazılır.
- [ ] **Step 4:** Rapor "bitti", taslak PR, issue'ya teslim yorumu. Mimar inceler; denetçiye `F0-2b/POC-B-TESLIM` talebi açar; ortam önerisini karar kartı olarak kurucuya getirir.

## Sonuç nasıl okunacak (mimarın öneri kuralı; karar kurucunun)

- Bir hazır kol bütün P0 satırlarını geçer ve çalışırlığı kabul edilebilirse (taban sürenin 2 katını aşmayan `test`, kurucu için başsız giriş çalışıyor): öneri o koldur; uygulama planı köprünün o araca bağlanmasını yazar. İkisi de geçerse sınırı güçlü olan (ayrı çekirdek) öne alınır, olgunluk ve hesap bağımlılığı karşı ağırlıktır.
- Hiçbiri geçmezse: K-023 geçerli kalır ve F0-2b-1 r3, denetçinin dört bulgusuyla elle kafes olarak yeniden yazılır; PoC'nin kontrol ölçümleri o planın girdisidir.
- H1 P5 yüzünden hiç çalışmazsa bu bir sonuçtur: "ayrı çekirdek bu makinede yeni donanım ya da üçüncü taraf hipervizör olmadan yok" diye yazılır.
