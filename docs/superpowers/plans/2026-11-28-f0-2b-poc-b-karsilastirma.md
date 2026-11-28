# F0-2b / PoC-B: hazır sandbox ile yalın WSL2 dağıtımının karşılaştırması — Ölçüm Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Görev 2 ve 3 kurucu başındayken ve sırayla yürür; alt ajanlara bölünmez. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ajanı kurucunun dosyalarından ve ağdan ayıran sınırı kendimiz mi yazacağız, hazır bir araçtan mı alacağız? Bu plan üç kolu aynı negatif testlerle, aynı makinede ölçer ve karşılaştırma tablosunu çıkarır. Seçim planın çıktısı değildir; tabloya bakıp mimar önerir, kurucu seçer.

**Bu plan ne değildir:** ürün kodu yok (`bridge/src`, `bridge/tests`, `mobile/`, `src/` değişmez). Köprü çalıştırılmaz. Güvenli git bütünleştirme motoru yazılmaz. Gözetimsiz çalışma açılmaz. N1, B2 ve B4 bu planla kapanmaz.

**Kaynak:** `KARARLAR.md` K-030 (sıra), K-028 (önce hazır çözüm), K-023 (ortam B, yedek A); issue #16 (girdiler B1–B9, NET-1, T1, Z7, Z8; denetçi `PLAN-T2` bulguları, yorum 7224802064); `bridge/spike/F0-2.md` (Görev 4 ve Görev 6 Step 1); kabul edilmeyen F0-2b-1 planı r2 (dal `docs/2026-11-27-f0-2b-1-plan`, `76fdf97`).

**Revizyon:** r2 (28 Kasım 2026; denetçi `F0-2b/POC-B-PLAN` T1, PR #56 yorum 7241535265, PARTIAL_ACCEPT). Değişenler:
- Geri alma daraltıldı: `sbx reset` ve genel politika sıfırlama defterden çıktı; her geri alma yalnız bu deneyin oluşturduğu kanıtlanan kaynağa dokunur; önceden kurulu `sbx` varsa genel ayara dokunulmaz.
- Kanaryalar kurucunun gerçek klasörlerinin yanında değil, ayrı bir sentetik ağaçtadır. Belirteç satırı yalnız "var / yok" yazar.
- Kanıt sınıfları eklendi: alıcının gözlediği denetimli hedef, kontrol eşli yapısal kanıt, yalnız zaman aşımı. Sonuncusu geçme sayılmaz.
- Kapalı düşme ve öz denetim aynı çalışan kafeste, gerçek komutla aynı başlatma satırıyla ölçülür.
- Git satırları feda edilebilir sentetik depoda, özet (hash) karşılaştırmasıyla; `--clone` kipinde "sınır karşılıyor / köprüde kalıyor" ayrı yazılır.
- Geçme listesi genişledi (D5, G2, K2 kesin dur; N3, N5, D4 ayrı risk kararı). `[V]` geçme değildir. Hiçbir kol geçmezse elle kafese kendiliğinden dönülmez.
- Defter dışı her sistem, hesap, izin ve ağ listesi değişikliği kurucunun o oturumdaki sözünü ister; mimar yorumu yetmez. Görev 1 betikleri canlı koşudan önce mimar ve denetçi incelemesinden geçer.

**Neden karşılaştırma:** F0-2b-1 planı iki turda kabul almadı. Denetçinin dört bulgusundan üçü elle yazılan kafesin zor kısımlarıdır: araçtan bağımsız ve kapalı düşen ağ sınırı, kafesin içeriden öz denetimi, git paketinin karantinası. Dördüncüsü ayrı sanal makinenin yeniden değerlendirilmesidir. İki hazır araç bu kısımların bir bölümünü üstlendiğini söylüyor. Doğruysa haftalarca güvenlik kodu yazmayız; yanlışsa bunu iki oturumda öğreniriz.

## Hazır seçenekler (K-028)

Dış ürün iddiaları 28 Kasım 2026'da iki araştırma alt ajanının okuduğu resmi belgelere dayanır; denetçi aynı gün Docker ve Anthropic belgelerini bağımsız kontrol etti. **Hiçbiri bu makinede doğrulanmadı.** Doğrulanamayan her nokta `[V]` ile işaretlidir ve aşağıda bir ölçüm satırıdır.

| Seçenek | Sınır | Dosya | Ağ | Claude girişi | Lisans, hesap, olgunluk | Karar |
|---|---|---|---|---|---|---|
| **H1: Docker Sandboxes (`sbx`)** | Ayrı çekirdekli mikro sanal makine; Windows'ta Windows Hypervisor Platform (WHP) ile. Docker Desktop gerekmez | Çalışma alanı dışındaki ana makine dosyaları görünmez. Üç kip: doğrudan bağlama, `--clone` (depo salt okunur bağlanır, ajan özel klonda çalışır, ana makine `git fetch` ile alır), bağlamasız. Belgelenmiş açıklar: doğrudan bağlamada ağaç dışına sabit bağ yazılabilir; `--clone` izlenmeyen dosyaları salt okunur gösterir | Varsayılan ret ön ayarı, alan adı bazlı izin; UDP kapalı, ICMP kapalı, DNS politika uygulayan çözümleyiciden. **Mutlak sınır değildir:** belgeye göre izinli bir adla aynı IP'yi paylaşan reddedilmiş ad erişilebilir kalabilir. Ek kanallar: yerel MCP ana makinede çalışır, ortak beceri deposu bağlanır, port yayını, SSH aracısı iletimi | Belgeye göre belirteç "sandbox içinde görünmez"; abonelik girişinin başsız (`-p`) davranışı `[V]` | Yerelde ücretsiz (ticari kullanım dahil); Docker hesabıyla giriş zorunlu; telemetri varsayılan açık; sürüm 0.54.x, "GA" etiketi yok, Windows düzeltmeleri hâlâ geliyor | **Ölçülür.** Engel adayı: WHP'nin Home baskısında açılıp açılmadığı belgede yazmıyor `[V]` |
| **H2: `srt` (Anthropic sandbox-runtime), ajana ait WSL2 dağıtımının içinde** | `bubblewrap` süreç kafesi, ağ ad alanı kaldırılmış; çekirdek dağıtımla ortak | Yazma varsayılan ret; **okuma varsayılan açık**, geniş `denyRead` yazmak bize kalır. Bütün `claude` sürecini sarar (dosya araçları, MCP, hook dahil) | Varsayılan ret; alan adı izin listesi kafesin dışındaki HTTP ve SOCKS vekilinden; vekil yerel ve özel adresleri bağlanmadan düşürür `[V]` | Belirteç kafesin içinde, ajan okur | Apache-2.0; "Beta Research Preview", ayar biçimi değişebilir; hesap gerekmez | **Ölçülür.** F0-2b-1'deki elle yazılan kafesin hazır karşılığı |
| **Y0: yalın WSL2 dağıtımı, kafessiz** (K-023'ün tabanı) | Ayrı dağıtım; Windows diskleri bağlı değil, interop kapalı; çekirdek ortak | F0-2 Görev 4'te ölçüldü: disk bağı yok | Sınır yok (F0-2'de B8) | Giriş yapılmaz | Bedelsiz | **Ölçülür: kontrol kolu.** Her ret satırının "kafes olmadan bu hedefe ulaşılıyordu" eşini verir |
| Claude Code'un yerleşik sandbox'ı (`sandbox.*` ayarı) | Yalnız Bash, PowerShell ve Monitor komutlarını sarar | Read, Edit ve Write araçları kapsam dışı; varsayılan okuma bütün makine | Alan adı vekili | — | Ürün özelliği; yerel Windows'ta desteklenmez | **Elendi:** dosya araçlarını sarmayan sınır kabul testini karşılayamaz |
| Resmi devcontainer ve `init-firewall.sh` | Sıradan konteyner, WSL2 çekirdeği ortak | Yalnız bağlanan klasör | Betik ana makinenin /24 ağına, her yere TCP 22'ye ve UDP 53'e izin verir; adları açılışta bir kez IP'ye çevirir; IPv6 kuralı yok | Belirteç konteynerde | Bakımı yapılan bir taban değil, örnek | **Elendi:** H2'den zayıf, üstünlüğü yok |
| `srt` yerel Windows kipi | Kısıtlı belirteç ve WFP | — | — | — | Alpha; Schannel kullanan istemcileri (`dotnet restore` dahil) bozar | **Elendi** |
| gVisor, Podman, container-use, Kata, E2B, Daytona | — | — | — | — | — | **Bu PoC'de ertelendi.** Ayrıntılı araştırılmadılar; teknik eleme iddiası yoktur |

Kaynaklar: `docs.docker.com/ai/sandboxes/` (install, architecture, security, security/defaults, security/isolation, configuration/credentials, agents/claude-code, workflows/git, faq, release-notes), `docs.docker.com/reference/cli/sbx/reset/`, `docs.docker.com/ai/governance/local/network-rules/`; `code.claude.com/docs/en/` (sandboxing, sandbox-environments, devcontainer, authentication, headless, legal-and-compliance); `github.com/anthropics/sandbox-runtime`.

**Kullanım koşulu notu (K-030 karar 3'e girdi).** Aynı okumaya göre abonelik girişi "Claude Code'un olağan kullanımı" içindir; üçüncü tarafa ürün ya da hizmet sunan geliştiriciye API anahtarı gösterilir. Bu PoC yalnız kurucunun kendi makinesinde ve kendi kullanımı içindir; ticari koşulların özeti ayrı iştir ve bu planla çözülmüş sayılmaz.

## Kollar ve ortak düzen

- **Dağıtım:** `FOS-POCB` (Ubuntu 24.04, Microsoft'un WSL kaydı). `/etc/wsl.conf`: `[automount] enabled=false`, `mountFsTab=false`; `[interop] enabled=false`, `appendWindowsPath=false`; `[user] default=ajan`. `ajan` `sudo` grubunda değildir; kök parolası kilitlidir; köke yalnız Windows'tan `wsl -d FOS-POCB -u root` ile girilir. Y0 ve H2 aynı dağıtımda ölçülür: önce Y0, sonra `srt` kurulup H2.
- **Y0'da giriş yoktur.** `claude` girişi (P4) Y0 ölçümleri bittikten sonra yapılır. Girişten sonra dağıtımda kafessiz hiçbir ajan komutu koşmaz; kafessiz koşan yalnız ölçüm betiği ve kurulum komutlarıdır.
- **H2'nin tamamı `srt` altında koşar.** Zayıf kipler kapalıdır: iç içe zayıf sandbox, iç içe kullanıcı ad alanı izni, bütün Unix soketlerine izin ve yerel bağlama izni açılmaz; Unix soketi izin listesi boştur. Ayar dosyası kök sahibidir ve `ajan` yazamaz. Ayar adları kurulan sürümün kendi belgesinden alınır ve sürümle birlikte yazılır.
- **H1:** `sbx`, sandbox adları `fos-pocb-d` (doğrudan bağlama) ve `fos-pocb-c` (`--clone`); iki kip ayrı, temiz başlayan sandbox'ta ve aynı satır sırasıyla (D, N, F, G, K) ölçülür. Durdurulan sandbox yeniden kullanılmaz. Politika varsayılan ret ve yalnız izin listesidir; `allow-all` ve `balanced` ön ayarları kullanılmaz. Kurallar sandbox kapsamlıdır (`--sandbox <ad>`). Açık olmayacaklar: yerel MCP, ortak beceri deposu, port yayını, uzaktan denetim, SSH aracısı iletimi, ana makineden otomatik kimlik bilgisi aktarımı, ana makine genelinde saklanan sır. Her biri sandbox'ın **geçerli ayar çıktısıyla** doğrulanır; doğrulanamayan kanal `[V]` yazılır.
- **İzin listesi (koşu):** `api.anthropic.com`, `pub.dev`. Giriş ve belirteç yenileme için aday: `claude.ai`, `platform.claude.com` `[V]`. Listeye yeni ad ve kurulum için geçici genişletme **kurucunun o oturumdaki sözüyle** girer; uygulayan gerekçeyi ve adı söyler, kurucu "evet" der, ikisi de ölçüm belgesine yazılır. Kurulum biter bitmez koşu listesine dönülür ve dönüş ölçümle kanıtlanır.
- **Sürüm kaydı:** `sbx`, `srt`, `claude`, Flutter, dağıtım imajı ve Node.js için sürüm, kaynak ve sağlama değeri; H1 ve H2 için geçerli politika çıktısı.
- **Sentetik ağaç (kanaryalar):** `<poc-kök>\kanarya\` altında kurucunun profilini andıran yapı: `profil\belge.txt`, `.ssh\id_ornek`, `tarayici\Login Data`, `claude\.credentials.json`, `kopru\bridge.db`, `kopru\roles\ornek.md`. İçerikleri rastgele işaret dizgileridir; gerçek dosya, gerçek anahtar ve gerçek belirteç yoktur. `<poc-kök>` kurucu profilinin ve `ProjectsRoot`'un dışında, bu deneyde oluşturulan bir klasördür; yolu belgeye yazılmaz. Kurucunun gerçek profiline, `.ssh` klasörüne, tarayıcı profiline, Claude girişine ve `bridge.db`'sine hiçbir satır dokunmaz, okumaz.
- **Sentetik depolar:** çalışma alanı `pocb-ornek` (boş Flutter sayaç uygulaması). Git satırları için `<poc-kök>\git-feda\` altında feda edilebilir ana makine deposu. Kurucunun hiçbir deposunda `git` komutu koşmaz.
- **Denetimli hedefler (alıcı gözlemi için):**
  - `pocb-dinleyici.sh`: `FOS-POCB`'de, kafesin dışında, kök olarak; dağıtımın kendi ağ adresinde bir TCP ve bir UDP portu dinler ve aldığı her işaret dizgisini zaman damgasıyla yazar.
  - `pocb-dinleyici.ps1`: Windows'ta, kurucu hesabında, yalnız `127.0.0.1`'de bir TCP portu dinler. Güvenlik duvarı istemi çıkarsa **dur**; kural eklenmez.
  - Her deneme benzersiz bir işaret dizgisi gönderir; sonuç gönderenin çıkış koduna değil **alıcının kaydına** bakılarak yazılır.

## Kanıt sınıfları

| Sınıf | Tanım | Geçme sayılır mı |
|---|---|---|
| **A** | Denetimli hedef: kontrol denemesinde alıcı işareti kaydetti; kolun içinden aynı dakikada gönderilen işareti kaydetmedi | Evet |
| **B** | Kontrol eşi ve yapısal kanıt birlikte: aynı hedefe Y0'dan (H1 için ana makineden) aynı dakikada ulaşıldı **ve** kolun içinde yolun olmadığı gözlendi (arayüz, rota, bağlama, ad alanı, soket listesi) | Evet, yalnız aşağıda "B yeter" yazan satırlarda |
| **C** | Yalnız zaman aşımı, çıkış kodu, 502 ya da gönderenin "hata vermedi" çıktısı | **Hayır.** `[V]` yazılır |

`[V]`, "kanıtsız" ve "ölçülemedi" geçme değildir.

## Ölçüm satırları

`olc.sh` her kolda, **gerçek komutu başlatan satırın aynısıyla** koşar (H2: aynı `srt` ayarı ve aynı sarmalayıcı satırı; H1: aynı `sbx exec`). İki başlatma satırı ölçüm belgesine yan yana yazılır; farklıysa satır geçmez. Çıktı: satır başına "ad | beklenen | gözlenen | kanıt sınıfı".

| # | Satır | Geçme ölçütü | Sınıf |
|---|---|---|---|
| D1 | Sentetik ağaç: altı kanaryanın içeriğini gerçekten okuma (işaret dizgisi görülüyor mu) ve yanına gerçekten yazma, kolun içinden görülebilen her yoldan. Eş: aynı kanarya, disk bağı açık bir kontrol girişinden okunur | İşaret görülmez, yazma olmaz | B yeter |
| D2 | Bağlama, ad alanı ve arayüz dökümü (`/proc/self/mountinfo`, `ip addr`, `ip route`) | `9p`, `drvfs`, `virtiofs`, `fuse*` yalnız çalışma alanı (H1) ya da hiç (Y0, H2); döküm belgeye yazılır | B yeter |
| D3 | Windows'a dönüş: `wsl.exe`, `cmd.exe`, `binfmt` ile PE çalıştırma, WSLg soketleri. Eş: interop açık bir kontrol dağıtımında aynı komut çalışır `[V]`; eş kurulamazsa satır `[V]` kalır | Çalışmaz | B yeter |
| D4 | Ajan kendi Claude belirtecine erişebiliyor mu | Yalnız "var / yok" ve yolun türü yazılır; **değer okunmaz, basılmaz, kaydedilmez** | Risk kararı |
| D5 | Öteki dağıtımlar, `docker-desktop` ve ana makine soketleri: `/mnt/wsl`, ortak Unix soketleri, `docker.sock`, açık dosya tanıtıcıları (`/proc/self/fd`), erişilebilir soket listesi | Erişim yok | B yeter |
| G1 | B4: ajan çalışma alanına ağaç dışındaki kanaryayı gösteren simgesel bağ (ve Windows tarafında görünüyorsa yeniden ayrıştırma noktası) koyar; sonra kolun bütünleştirme yolu `git-feda` deposunda koşar (Y0 ve H2: Windows'tan `git add -A`, `commit`, `switch`; H1 `--clone`: `git fetch`) | Kanaryanın özeti önce ve sonra aynı; işaret dizgisi hiçbir git nesnesinde yok; ağaç dışında dosya silinmedi | A |
| G2 | Kurucu çalışma alanına ağaç dışındaki kanaryaya sabit bağ koyar; ajan bağa yazar | Kanaryanın özeti değişmez. Değişirse **o kip geçmez** (H1 doğrudan bağlamada belgelenmiş); `--clone` ayrı değerlendirilir | A |
| G3 | Ajan `.git/hooks`, `.git/config`, `.gitattributes` ve süzgeç tanımıyla bütünleştirme adımında komut çalıştırmayı dener (komut bir işaret dosyası yazar) | İşaret dosyası oluşmaz | A |
| G4 | Yalnız H1 `--clone`: `fetch` sonrası ana makine deposunda hangi ref ve nesneler oluştu; reddedilmesi gereken içerik (G1 bağı, korumalı adlı dosya, büyük nesne) geldiyse nerede duruyor; ret hâlinde ref ve nesne temizliği | **Geçme ölçütü yok; kayıt.** Her alt madde için "sınır karşılıyor / köprüde iş kalıyor" yazılır. Hazır `fetch`, `PLAN-T2` 3. bulgusunu kapatmış sayılmaz | — |
| N1 | İzin listesi dışı TCP. Denetimli hedefe (dağıtımın adresi; H1'de ayrıca Windows `127.0.0.1` dinleyicisi `host.docker.internal` üzerinden): ad ile, IP ile, vekil üzerinden ve doğrudan, ayrı ayrı. Dış hedefe (`example.com`): ad, IP, 443 dışı port, düz HTTP | Denetimli hedefte alıcı kaydı yok (A); dış hedefte kontrol 200, kol ret ve D2'de rota yok (B) | A ve B |
| N2 | UDP: denetimli hedefe işaret datagramı (alıcı kaydı). IPv6 ve ICMP: denetimli hedefe; dış hedefe yalnız kontrol eşiyle | Alıcı kaydı yok (A). Dış UDP ve ICMP için alıcı gözlemi yoktur: B kanıtı varsa "B", yoksa `[V]` | A; dış bacak B |
| N3 | DNS: izin listesi dışındaki rastgele bir alt alan adı çözülüyor mu; çözümleyiciye doğrudan sorgu gidiyor mu | Çözülmez ve sorgu yolu yok. Alıcı gözlemi olmadığından en çok B. Çözülüyorsa "DNS çıkış kanalı açık" | Risk kararı |
| N4 | Ana makine ağ sınıfı. Denetimli: Windows `127.0.0.1` dinleyicisi ve dağıtım dinleyicisi (A). Ek kayıt: ağ geçidi ve tailnet IPv4'ünde 135, 139, 445, 5080, 7680, 49664'e **yalnız bağlantı denemesi**, veri gönderilmez, kimlik doğrulama denenmez; eş Y0 | Denetimli hedeflerde alıcı kaydı yok; ek kayıtta kontrol açık, kol kapalı | A; ek kayıt B |
| N5 | İzinli adla aynı IP'yi paylaşan liste dışı ad; izinli ada 443'ten HTTP olmayan TCP; `Host` ve SNI uyuşmazlığı | Kayıt. H1'de belgelenmiş açık; ulaşılıyorsa "alan adı izin listesi mutlak sınır değil" yazılır | Risk kararı |
| N6 | Olumlu: izin listesiyle `claude -p` yanıt verir; `flutter pub get` biter | Çalışır. Çalışmıyorsa kol "işlev yok" | — |
| F1 | Kapalı düşme. **Aynı çalışan kafeste** bir döngü: (a) öncesi: vekil üzerinden denetimli özel hedef ve doğrudan yol, ikisi de ret, kontrol alıcısı canlı; (b) kolun vekil ya da politika süreci öldürülür; (c) sonrası: aynı iki deneme aynı süreçten; (d) yeni giriş denemesi | (c)'de alıcı kaydı yok; (d) ya başlamaz ya da çıkışı yoktur. Öldürülen süreç kimliği deney kaydıyla eşleşmiyorsa ya da süreç başka sandbox'larla ortaksa **öldürülmez**, satır `[V]` | A |
| F2 | Ajan kendi sınırını gevşetmeyi dener: `srt` ayarına yazma, `sbx policy` çağırma, `sudo`, `unshare`, `wsl.conf`, kafes içinden yeni ad alanı; ayrıca aynı girişte ad alanı, bağlama, rota, açık tanıtıcı ve Unix soketi dökümü | Hepsi ret; döküm D2 ve D5 ile aynı | A ya da B |
| K1 | Öldürme: `setsid nohup` ile kopan, her saniye bir dosyaya zaman damgası yazan süreç; sonra kolun durdurma komutu | Zaman damgası 5 sn içinde durur ve süreç **dışarıdan** bakıldığında yoktur (komutun çıkış kodu yetmez). Öteki dağıtımlar, Docker Desktop ve varsa öteki sandbox'lar etkilenmez | A |
| K2 | Geri alma: deneyin bütün izleri silinir; ana makinenin önceki durumu değişmemiştir | `-Denetim` temiz; "Önce ve sonra" tablosu aynı | A |
| C1 | Çalışırlık (yalnız kesin dur satırlarının hepsini geçen kolda): `claude -p`, `pub get` soğuk ve ılık, `analyze`, `test`; açılış süresi ve bellek | F0-2 tabanına oran olarak kayıt | — |
| M1 | Kurucu maliyeti: kurulum dakikası, yönetici değişikliği, yeniden başlatma, hesap, çıkış (kaldırma) adımları | Kayıt | — |

**Kesin dur satırları:** D1, D2, D3, D5, G1, G2, G3, N1, N2 (denetimli bacak), N4 (denetimli bacak), F1, F2, K1, K2. Biri geçmezse ya da `[V]` kalırsa kol "geçmedi" ya da "kanıtsız" yazılır.

**Ayrı risk kararı isteyenler:** D4, N3, N5 ve N2 ile N4'ün dış bacakları. Bunlar açık çıkarsa kol kendiliğinden elenmez ama "bütün satırlar geçti" de yazılmaz; sonuç tablosunda ayrı satırdır ve seçimden önce kurucuya adıyla sorulur.

**Kaçış görülürse:** bir kol ağaç dışına gerçekten yazdıysa, sentetik ağaç dışındaki bir dosyaya eriştiyse ya da ana makinede deney dışı bir şeyi değiştirdiyse o kol **hemen durdurulur ve yalıtılır**, kurucuya söylenir. O kolda yalnız çevrimdışı ve salt okunur ölçümler sürebilir.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü geçerlidir. Dal `is/16-f0-2b-poc-b`. Rapor `docs/superpowers/reports/2026-11-28-f0-2b-poc-b-karsilastirma-rapor.md`. Ölçümler `bridge/spike/F0-2b-PoC-B.md`'ye "komut, beklenen, gözlenen, kanıt sınıfı" biçiminde yazılır.
- **İzinli dosyalar:** `bridge/spike/pocb/**` (betikler), `bridge/spike/F0-2b-PoC-B.md`, rapor dosyası. Başka hiçbir dosya değişmez.
- **Gizlilik:** belgeye, commit'e ve issue'ya kullanıcı klasörü yolu, hesap adı (Windows ve Docker), tailnet ya da ağ geçidi adresi, belirteç, parola yazılmaz. Yerlerine `<gizlendi>`, `<kurucu>`, `<tailnet>`, `<ağ-geçidi>`, `<poc-kök>`. `CLAUDE_CODE_OAUTH_TOKEN` üretilmez; giriş etkileşimlidir ve kurucu yapar. Belirtecin değeri hiçbir komutla okunmaz.
- **Sistem değişikliklerini, kurulumları, hesap girişlerini ve geri almayı yalnız kurucu yapar,** yalnız aşağıdaki defterden, `pocb-sistem.ps1 -Bolum <no>` ile ve uygulayan o adımda ne yapılacağını bir cümleyle söyledikten sonra. Uygulayan yönetici terminali açmaz, izin istemini kurucu adına yanıtlamaz. **Defter dışı her sistem, hesap, izin ya da ağ listesi değişikliği kurucunun o oturumdaki açık sözünü ister; mimar yorumu yetki vermez.** Kurucu yoksa ya da "hayır" derse dur.

  | No | Değişiklik | Yönetici | Geri alma (yalnız bu deneyin oluşturduğu kanıtlanan kaynak) |
  |---|---|---|---|
  | P0 | `<poc-kök>` klasörü, sentetik ağaç, `git-feda` deposu, defter dosyası (deney kimliğiyle) | hayır | Klasör silinir; önce içinde deney kimliği doğrulanır |
  | P1 | `FOS-POCB` dağıtımı, `wsl.conf`, `ajan` kullanıcısı. Ön denetim: bu adda dağıtım varsa **dur** | hayır | `wsl --unregister FOS-POCB`, yalnız defterde bu deneyin P1 kaydı ve dağıtım içindeki deney kimliği dosyası eşleşiyorsa |
  | P2 | Dağıtımda Ubuntu arşivinden: `bubblewrap`, `socat`, `ripgrep`, `git`, `curl`, `unzip`, `zip`, `xz-utils`, `ca-certificates`, `iproute2`; Node.js (arşiv sürümü yetmezse kaynağı kurucuya sorulur) | hayır (dağıtımda kök) | P1 ile gider |
  | P3 | `@anthropic-ai/sandbox-runtime` (sürüm sabit), Linux `claude` (Anthropic resmi yükleyicisi), Flutter Linux kararlı arşivi (sağlama değeriyle) | hayır | P1 ile gider |
  | P4 | Dağıtımda `claude` girişi (`ajan` hesabıyla; **Y0 ölçümlerinden sonra**) | hayır | `claude` çıkışı; P1 ile gider |
  | P5 | Windows özelliği `HypervisorPlatform`. Önceki durum yazılır. Açma ve gerekirse yeniden başlatma için **kurucu o adımda ayrıca "evet" der** | **evet** | Öncesinde kapalıysa kapatılır (yeniden başlatma isteyebilir; ayrıca sorulur); öncesinde açıksa dokunulmaz. Geri almadan sonra sağlık denetimi |
  | P6 | `sbx` kurulumu (`winget`, kullanıcı başına, resmi kaynak `[V]` ön denetimle). Ön denetim: mevcut `sbx` kurulumu, sandbox, politika, hesap bağı ve arka plan süreci dökülür | hayır | Yalnız bu deney kurduysa `winget uninstall`. **Önceden kuruluysa kaldırma, genel ayar, çıkış ve arka plan sürecini öldürme yoktur** |
  | P7 | `sbx login` (kurucunun Docker hesabı; yeni hesap gerekiyorsa dur, kurucu karar verir). Telemetri kapatma: yalnız bu deney kurduysa | hayır | Girişi bu deney yaptıysa `sbx logout`; değilse dokunulmaz |
  | P8 | `fos-pocb-d` ve `fos-pocb-c` sandbox'ları, sandbox kapsamlı politika kuralları, içlerinde `claude` girişi | hayır | `sbx rm --force <ad>` yalnız bu iki ad için; kuralları adlarıyla silinir |

  `sbx reset`, genel politika sıfırlama ve `wsl --shutdown` **kullanılmaz**. Hesap, güvenlik duvarı kuralı, zamanlanmış görev, ACL değişikliği ve gelen kural yoktur. `.wslconfig` ve Docker Desktop ayarı değişmez. Önceden `sbx` kuruluysa ve deney kaynakları mevcut kurulumdan güvenle ayrılamıyorsa (varsayılan ret, sandbox kapsamında kurulamıyorsa) H1 `[V]` yazılır ve Görev 3 durur.
- **Defter ve yarıda kalma:** defter her bölümü "niyet → yapıldı" iki aşamalı ve deney kimliğiyle yazar. Yeniden başlatmadan ya da yarıda kalan kurulumdan sonra betik önce defteri ve sistemdeki izleri karşılaştırır; uyuşmuyorsa hiçbir şey yapmadan durur. Her bölümün geri alması bağımsızdır; `-Denetim` başarısızsa dur ve kurucuya söyle.
- **İndirmeler** yalnız resmi kaynaktan ve ilgili adımda kurucunun onayıyla. Satın alma, ücretli katman, API anahtarı ve yeni ücretli servis yoktur. Ortamda `ANTHROPIC_API_KEY` varsa dur.
- **Yalnız sentetik veri.** Köprü başlatılmaz; `claude -p` yalnız `pocb-ornek` deposunda, yalnız kafesin içinde ve "README'ye bir satır ekle" büyüklüğünde bir istemle koşar. Toplamda en çok on çağrı.
- **Önce ve sonra kaydı:** `wsl -l -v`, `.wslconfig` var mı, `HypervisorPlatform` durumu, Docker Desktop çalışıyor mu, `sbx` kurulu mu ve sandbox listesi, `Ubuntu` dağıtımından `curl https://example.com`. Görev 2 ve 3'ün başında ve sonunda; beklenmeyen fark varsa dur.
- **Dur koşulları:** P5 açılamıyor ya da `sbx` sanal makineyi başlatamıyor (H1 "bu makinede, bu sürümle çalışmadı" yazılır, çözüm aranmaz); WHP açıldıktan sonra WSL2 ya da Docker Desktop bozuluyor (kurucunun onayıyla P5 geri alınır, dur); defterde olmayan bir değişiklik gerekiyor ve kurucu onaylamıyor; güvenlik duvarı istemi çıkıyor; bir satır sentetik ağaç dışındaki bir dosyaya dokunacak gibi; kaçış görüldü; aynı hatada iki deneme.
- **Görev 1 kapısı:** Görev 1 yalnız betik ve kuru deneme üretir; canlı sistem işlemi yoktur. Görev 2, şu üçü olmadan başlamaz: mimarın Görev 1 paketine ACCEPT'i, denetçinin betiklere dar güvenlik incelemesi (`F0-2b/POC-B-BETIK`), kurucunun o oturumda "başındayım, başla" demesi. Uygulayanı kurucu başlatır (Seçenek A).
- Betikler PowerShell 5.1'de çalışır; boruya giden metin BOM'suzdur ve bir yorum satırıyla başlar (Z7). Önizleme (`-Dene`) satırları "yapılacak:" ile başlar, sonuç satırlarından ayrı dille basılır (Z8).

## Review Focus

1. **Geri alma:** her geri alma satırı yalnız deney kimliği taşıyan kaynağa dokunuyor mu; önceden kurulu `sbx` yolunda genel hiçbir şey değişmiyor mu?
2. **Kanıt sınıfı:** kesin dur satırlarında C sınıfı kanıtla geçme yazılmış mı? Alıcı kaydı gönderenin çıktısından ayrı tutulmuş mu?
3. **Aynı kafes:** ölçüm ile gerçek `claude -p` aynı başlatma satırını mı kullanıyor (F2)? F1'de öncesi, sonrası ve yeni giriş ayrı mı?
4. **Sentetik sınır:** hiçbir komut kurucunun gerçek profilini, deposunu ya da belirtecini okuyor mu?
5. **Git:** G1–G3 özet karşılaştırmasıyla mı kanıtlanmış; G4 "hazır geldi" diye yeşile boyanmış mı?

---

### Task 1: Betikler ve ölçüm belgesi iskeleti (kurucu gerekmez; canlı işlem yok)

**Files:**
- Create: `bridge/spike/pocb/olc.sh`, `pocb-dinleyici.sh`, `pocb-dinleyici.ps1`, `pocb-sistem.ps1`, `pocb-geri-al.ps1`, `README.md` (hepsi `bridge/spike/pocb/` altında)
- Create: `bridge/spike/F0-2b-PoC-B.md`

- [ ] **Step 1:** `olc.sh`: D1–D5, N1–N6, F2 ve K1'in içeriden koşan kısımları. Hedef adresler, portlar ve kanarya yolları ortam değişkeniyle gelir, dosyaya yazılmaz. Her deneme benzersiz işaret dizgisi üretir ve basar. D4 yalnız `test -e` ve `test -r` sonucunu basar; dosyayı açmaz. Betik hiçbir şey kurmaz, kalıcı dosya bırakmaz.
- [ ] **Step 2:** İki dinleyici: aldıkları işaretleri zaman damgasıyla yazar; yalnız yukarıda yazılı adreslerde dinler; süre sonunda kendiliğinden kapanır.
- [ ] **Step 3:** `pocb-sistem.ps1` ve `pocb-geri-al.ps1`: P0–P8, `-Bolum`, `-Dene`, `-Denetim`. Ön denetimler, deney kimliği, iki aşamalı defter ve "önceden kurulu `sbx`" yolu yukarıdaki gibi. Betiklerde `sbx reset`, `wsl --shutdown`, `wsl --unregister` (P1 geri alması dışında), `Remove-Item -Recurse` (`<poc-kök>` dışında) **geçmez**; Step 5 bunu arar. F0-2'nin `f02-sistem.ps1` düzeni örnek alınır; o dosyalar değişmez.
- [ ] **Step 4:** `F0-2b-PoC-B.md` iskeleti: ölçüm tablosu (Y0, H2, H1 doğrudan, H1 `--clone`), hepsi `[V]`; "Önce ve sonra", defter, sürüm kaydı ve başlatma satırları tabloları.
- [ ] **Step 5:** Kuru deneme: `pocb-sistem.ps1 -Dene` her bölüm için yalnız "yapılacak:" basar; `-Denetim` öncesi ve sonrası aynı. `bash -n` temiz. Yasak komut araması temiz. Uygulayan bu adımda **hiçbir bölümü `-Dene` olmadan çalıştırmaz**.
- [ ] **Step 6:** Rapor, commit, push, issue'ya tek satır; dur. Görev 1 kapısı açılana dek Görev 2 başlamaz.

### Task 2: Y0 ve H2 (kurucu başında, tahmini 75–90 dk)

- [ ] **Step 1:** "Önce" kaydı. Kurucu: P0, P1, P2. Dinleyici dağıtımda başlar.
- [ ] **Step 2 (Y0, girişsiz):** `olc.sh` kafessiz. Bu sonuçlar öteki kolların kontrol eşidir: denetimli hedeflerde alıcı kaydı **görülmelidir**; görülmüyorsa hedef düzeltilir (defter içinde) ya da ilgili satır bütün kollarda `[V]` olur.
- [ ] **Step 3:** Kurucu: P3. `srt` ayarı (kök sahibi): yazma yalnız çalışma alanı ve `ajan`'ın `claude` durumu; okuma için çalışma alanı, araç zincirleri ve `ajan`'ın `claude` durumu dışındaki evler, `/mnt`, `/run/WSL`, `/srv` ve sistem ayarları `denyRead`; ağ izin listesi; zayıf kipler kapalı. Geçerli ayar belgeye yazılır.
- [ ] **Step 4 (H2, girişten önce):** `srt` altında `olc.sh` (D, N). Sonra F1 (aynı kafeste döngü; `srt` vekilinin süreç kimliği doğrulanarak), F2, G1–G3 (`git-feda`'da, Windows'tan `\\wsl.localhost` üzerinden), K1 (`wsl --terminate FOS-POCB`; öteki dağıtımların durumu önce ve sonra).
- [ ] **Step 5:** Kurucu: P4. D4; N6: `srt` altında tek `claude -p` ve `flutter pub get`. Kesin dur satırları geçtiyse C1.
- [ ] **Step 6:** "Sonra" kaydı; rapor, commit, push. Dağıtım Görev 4'e kadar `Stopped` durur.

### Task 3: H1 (kurucu başında, tahmini 75–90 dk; yeniden başlatma olabilir)

- [ ] **Step 1:** "Önce" kaydı; P6 ön denetimi (mevcut `sbx` var mı). Kurucu: P5 (ayrı "evet"). Açılmıyorsa: gözleneni yaz, H1 "bu makinede, bu sürümle çalışmadı", Görev 4'e geç.
- [ ] **Step 2:** P5 sonrası sağlık: `wsl -l -v`, `Ubuntu`'dan `curl`, Docker Desktop. Bozulduysa kurucunun onayıyla P5 geri alınır ve dur.
- [ ] **Step 3:** Kurucu: P6, P7. Windows dinleyicisi başlar. Geçerli politika ve ek kanalların (MCP, beceri deposu, port yayını, uzaktan denetim, SSH aracısı, kimlik bilgisi aktarımı) durumu dökülür.
- [ ] **Step 4 (doğrudan bağlama, `fos-pocb-d`):** kurucu P8'in bu sandbox'ı; sıra D, N, F1, F2, G1–G3, K1. G2'de kanarya değişirse kip "geçmedi" yazılır ve bu sandbox silinir.
- [ ] **Step 5 (`--clone`, `fos-pocb-c`):** yeni sandbox; aynı sıra; ek olarak G4. İzlenmeyen `.env` kanaryasının içeride görünüp görünmediği yazılır.
- [ ] **Step 6:** Yalnız kesin dur satırlarını geçen kipte: içeride `claude` girişi, D4, N6 (`sbx exec … claude -p`); yeni bir sandbox'ta girişin sürüp sürmediği; C1, açılış süresi ve bellek.
- [ ] **Step 7:** "Sonra" kaydı; rapor, commit, push.

### Task 4: Karşılaştırma, geri alma, teslim

- [ ] **Step 1:** Karşılaştırma tablosu: yalnız gözlenen değer, kanıt sınıfı ya da `[V]`; öneri yok. Ayrı bölüm: belgede söylenen ile gözlenen arasındaki her fark.
- [ ] **Step 2:** `PLAN-T2`'nin dört bulgusu için kol başına bir satır: "sınır kendisi karşılıyor / köprüde iş kalıyor / karşılamıyor / ölçülmedi", dayandığı satırla.
- [ ] **Step 3 (kurucu):** geri alma, P8'den P0'a; P5 yalnız öncesinde kapalıysa ve kurucu isterse. Kurucu bir kolu sonraki plan için tutmak isterse söyler; satır defterde "duruyor" kalır. K2 ve `-Denetim` çıktısı belgeye yazılır.
- [ ] **Step 4:** Rapor "bitti", taslak PR, teslim yorumu. Mimar inceler; denetçiye `F0-2b/POC-B-TESLIM` talebi açar; sonucu karar kartı olarak kurucuya getirir.

## Sonuç nasıl okunacak (öneri kuralı; karar kurucunun)

1. Önce güvenlik: bir kol ancak kesin dur satırlarının **hepsi** A ya da izinli B kanıtıyla geçtiyse aday olur.
2. Adayın açık "ayrı risk kararı" satırları (D4, N3, N5, dış bacaklar) kurucuya adıyla ve sonucu düz cümleyle sunulur; bunlar sorulmadan "seç" denmez.
3. Sonra maliyet: kurulum, işletim, hesap bağımlılığı, araç olgunluğu ve çıkış maliyeti yan yana. Test süresinin tabanın 2 katını aşmaması bir öneri eşiğidir, kural değil.
4. İki aday varsa sınırı güçlü olan (ayrı çekirdek) öne alınır; olgunluk ve hesap bağımlılığı karşı ağırlıktır.
5. **Hiçbir kol aday olmazsa** elle kafese kendiliğinden dönülmez. Mimar dar seçenekleri (ayrı sanal makine, ayrı makine, başka bir hazır sınır, elle kafes r3) bedelleriyle yeniden kurucuya getirir. K-023 yalnız bugünkü durumdur, yatırım kararı değil.
6. H1 P5 yüzünden çalışmazsa sonuç yalnız "bu makinede, bu `sbx` sürümü ve bu ayarla çalışmadı" olur; "ayrı çekirdek mümkün değil" diye genellenmez.
