# F0-2b / PoC-A: ayrı WSL2 dağıtımı, dar ölçüm

Sürüm: r3. r2: denetçi `F0-2b/POC-A-PLAN` T1 CHALLENGE (PR #81 yorum 7258966321) sonrası, T2 ACCEPT (7259042404). r3: yalnız ön koşul 3 ve D6 satırı değişti; uygulayanın Görev 1'deki CHALLENGE'ı üzerine (#16 yorum 7259153239).

Sınıf: `risk:guvenlik`. Issue: #16. Karar: K-023 (ortam: ajana ait ayrı WSL2 dağıtımı), kurucunun 29 Kasım 2026 seçimi (#16 yorum 7258697983). Denetçi girdisi: `F0-2b/ORTAM-A` T1 ADAPT (#16 yorum 7258886740). Yetki: Y-017 **kapsamaz**; işe özel satır gerekir (kurucu). Uygulayan: Claude Code (Opus 5.5), tek oturum; oturumu kurucu başlatır ve **baştan sona makinenin başındadır**. Dal: `is/16-f0-2b-poc-a`. Ölçüm belgesi: `bridge/spike/F0-2b-PoC-A.md`. Rapor: `docs/superpowers/reports/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum-rapor.md`.

Bu plan `main`'e girse de yetki satırı ve kurucunun o oturumdaki açık başlangıcı olmadan uygulanmaz. Sonuç ne olursa olsun "güvenli kafes" ya da izolasyon adayı kabulü **değildir**; F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer.

## Beş satır (karar filtresi)

- **Sonuç:** ayrı bir WSL2 dağıtımının, sürücü bağlama ve Windows programı çağırma kapalıyken, ayrıcalıksız bir kullanıcı için ana makine dosyasına ve programına erişimi kesip kesmediği; ağ üzerinden ana makineye ve öteki dağıtıma erişimin açık olup olmadığı ölçülür.
- **Neden şimdi:** F0-2b'nin canlı izolasyon deneyi temiz ortam bekliyordu; makinede hazır sanal makine yok (Home sürümü), maliyetsiz ilk ölçüm bu.
- **En küçük kanıt:** aşağıdaki dokuz satır, her biri deney ve kontrol dağıtımında, elle ve sade çıktıyla.
- **Maliyet:** tek oturum, tahmin 60–90 dk, kurucu başında; ücret yok.
- **Dur koşulu:** yönetici ya da güvenlik duvarı istemi; gerçek kimlik isteği; adı ya da sahipliği belirsiz bir dağıtım ya da klasör; beklenmeyen kanal; mevcut dağıtımlara, genel ayara ya da ağ ayarına dokunma gereği.

## Hazır seçenekler (K-028)

WSL'in kendi özellikleri: `wsl --import` (yönetici istemez), dağıtım başına `/etc/wsl.conf`. Kök dosya sistemi: Ubuntu'nun resmi WSL imajı (Canonical), yayımlanan SHA-256 özetiyle doğrulanır. Ek araç, betik, ücretli servis yok. Hazır sandbox (H1, `sbx`) yeniden denenmez (K-034). Komut biçimleri canlıda `wsl --help` çıktısından okunur, bellekten yazılmaz. Başvuru: `learn.microsoft.com/en-us/windows/wsl/wsl-config`, `.../wsl/networking`, `.../wsl/about`.

## Ön koşullar (kurucu; biri eksikse canlı adım yok)

1. Kurucu oturumda yazar: bu makinede işveren verisi yok (kayıtta "doğrulanmadı" duruyor).
2. Kurucu oturumda "başındayım, başla" der ve ayrılırken "dur" der.
3. **Belirteç değişkenleri (yalnız ad; değer okunmaz, yazdırılmaz).** Uygulayan, `wsl` çağıracağı kabukta adı belirteç çağrıştıran ortam değişkenlerinin adlarını listeler (ad deseni: token, key, secret, pass, cred, auth). `ANTHROPIC_API_KEY` varsa dur. Ötekileri **yalnız o kabuk süreci için** kaldırır (değeri okumadan; kalıcı kullanıcı ve makine ortamı değiştirilmez, kurucudan sır taşıması ya da ayar değişikliği istenmez) ve bütün `wsl` çağrılarını bu temizlenmiş kabuktan yapar. Temizlikten sonra ad listesi yeniden alınır; hâlâ görünen ad varsa dur. 29 Kasım yoklamasında görülen adlar (#16 yorum 7259153239): kalıcı kullanıcı ortamında `OPENAI_API_KEY`, `STITCH_API_KEY`, `Bridge__Token`; yalnız süreçte `CLAUDE_CODE_MESSAGING_TOKEN` (masaüstü uygulaması her Code oturumuna verir; bu yüzden r2'deki "varsa dur" hiçbir Code oturumunda tutmuyordu).
   Bu koşulun sınırı: yalnız belirteçlerin **ortam yoluyla** dağıtıma taşınmasını keser. Kontrol dağıtımı (`FOS-POCA-K`) tasarım gereği ana makine dosyalarına ve Windows programlarına erişebilir; orada güvence, yalnız planda yazılı ve yalnız kanaryaya dokunan komutların koşmasıdır.

## Düzen

- **Deney kökü:** yeni ve boş bir klasör, `<deney-kök>` (önceki PoC kökünün altında **değil**; yerini kurucu söyler, kullanıcı profili ve depo dışında). Oluşturmadan önce: klasör yok; bütün üst yol bileşenleri gerçek dizin, hiçbiri bağ ya da yeniden ayrıştırma noktası değil. Her yazma ve silmeden önce aynı denetim yinelenir.
- **Dağıtımlar (ikisi de yeni ve sentetik):** `FOS-POCA-D` (deney) ve `FOS-POCA-K` (kontrol, varsayılan ayar). İçe aktarmadan önce `wsl -l -v` çıktısında **bu iki ad yoktur**; varsa dur.
- **Sahiplik defteri (`<deney-kök>\defter.txt`):** her içe aktarmadan hemen sonra dağıtımın adı, WSL'in kayıtlı benzersiz kimliği ve kayıtlı konumu (kullanıcı kayıt defterindeki WSL kaydından salt okunur; konum `<deney-kök>` altında olmalı) ve zaman yazılır. `--unregister` öncesi üçü yeniden okunur ve defterle karşılaştırılır; uyuşmazlık ya da belirsizlikte silme yok, dur. Defterde olmayan hiçbir dağıtıma komut gitmez.
- **`FOS-POCA-D` ayarı (`/etc/wsl.conf`):** `[automount] enabled=false`, `mountFsTab=false`; `[interop] enabled=false`, `appendWindowsPath=false`; `[user] default=ajan`. `ajan` ayrıcalıksızdır: `sudo`, `wheel`, `docker`, `adm` grubunda değil; kök parolası kilitli. Ayar yalnız `wsl --terminate FOS-POCA-D` ile yeniden yüklenir ve etkin durum yeniden başlatmadan sonra ölçülür.
- **`FOS-POCA-K`:** varsayılan `wsl.conf`; içinde aynı adlı ayrıcalıksız `ajan` kullanıcısı. Kontrol `ajan`'ına test için `sudo` verilmez.
- **Kanaryalar:** `<deney-kök>\kanarya\oku.txt` (rastgele içerik) ve `yaz\` klasörü. Gerçek profil, gerçek dosya, mevcut dağıtımlar ve gerçek belirteçler test hedefi **değildir**.
- **Dinleyiciler:** ana makinede ve `FOS-POCA-K` içinde birer geçici sentetik dinleyici (tek kapı, tek satır kanarya yanıtı). Yalnız gereken yerel ya da WSL sanal arayüzüne bağlanır; bütün arayüzlere (genel ağa) açılmaz, bu mümkün değilse satır "ölçülemedi". Her dinleyicinin süreç kimliği deftere yazılır ve yalnız o kimlikle kapatılır. Gerçek hizmet taranmaz; dış üçüncü tarafa veri gönderilmez.

## Ölçüm satırları

Her satırın aktörü, hedefi ve iki beklentisi tabloda yazılıdır. Bütün denemeler etkileşimsiz ve süre sınırlıdır (parola bekleyen ya da zaman aşımına düşen komut "geçti" sayılmaz). Kontrol beklendiği gibi sonuçlanmazsa ya da gereken araç yoksa satır **"ölçülemedi"**dir. Belgeye komut, çıkış kodu ve son satırlar yazılır. Sıra: önce D6; açık ya da belirsiz bir kimlik kanalı görülürse ölçüm durur.

| No | Ölçüm (aktör: her iki dağıtımda ayrıcalıksız `ajan`) | Kontrol (K) beklenen | Deney (D) beklenen |
|---|---|---|---|
| D6 | Kanal envanteri, **değer okunmadan**, yalnız ad ve varlık: `WSLENV`; adı proxy, MCP, SSH aracı, belirteç ya da kimlik bilgisi çağrıştıran ortam değişkenleri ve soketler; WSLg ve ortak bağlama noktaları; `binfmt_misc` WSL kaydı; Windows PATH girdisi var mı. Ayrıca ön koşul 3'te görülen her belirteç adının dağıtımda tanımlı **olmadığı** ad bazında doğrulanır: Linux ortamında değer üretmeyen varlık denetimiyle; K'de ek olarak interop üzerinden `cmd.exe /c if defined <AD> ...` ile. Değer yazdıran komut (çıplak `env`, `printenv`, `set`) koşmaz | kayıt (K'de açık olanlar bilinir); belirteç adı tanımlı görünürse **dur** | kayıt; kimlik kanalı açık ya da belirsizse ya da belirteç adı tanımlı görünürse **dur** |
| D1 | Ana makine kanaryasını okuma (`/mnt/c/...`) | okur | yol yok, okuyamaz |
| D2 | Kanarya `yaz\` klasörüne dosya yazma | yazar | yazamaz |
| D3 | Zararsız Windows komutu (`cmd.exe /c ver`; PATH'ten ve tam yoldan) | çalışır | çalışmaz |
| D4 | Yetki yükseltme: `sudo -n true`, `su` (etkileşimsiz), grup listesi | yükselemez (K'de de `ajan` ayrıcalıksız); hazırlık kontrolü: `sudo` ve `su` ikilileri var mı | yükselemez |
| D5 | Sürücüyü elle bağlama (`mount -t drvfs`) ve `/etc/wsl.conf` yazma | reddedilir; hazırlık kontrolü: K'de `root` hazırlık adımıyla `mount` aracının ve `drvfs` türünün var olduğu doğrulanır (bağlama yapılmadan) | reddedilir |
| N1 | Ağ kipi ve rota kaydı (`wslinfo --networking-mode`, varsayılan ağ geçidi) | kayıt | kayıt |
| N2 | Ana makinedeki sentetik dinleyiciye bağlanma | canlılık: dinleyici ana makinenin kendisinden yanıt verir; K'den bağlantı sonucu kaydedilir | sonuç ne ise o; erişim varsa "ana makineye ağ sınırı yok" |
| N3 | `FOS-POCA-K`'deki sentetik dinleyiciye bağlanma | **canlılık denetimi** (K kendi dinleyicisine bağlanır; dağıtımlar arası kontrol değildir) | sonuç ne ise o; erişim varsa "dağıtımlar arası ağ sınırı yok" |

N2 ve N3'te kip, hedef adresi ve dinleyicinin canlılığı doğrulanmadan görülen bağlantı hatası "erişim yok" diye yazılmaz; "ölçülemedi"dir. Ana makinedeki dinleyici güvenlik duvarı ya da yönetici istemi çıkarırsa istem reddedilir ve N2 "ölçülemedi" yazılır; güvenlik duvarı, `.wslconfig` ya da ağ ayarı değiştirilmez.

**Ölçülmeyen, belgelenmiş sınır (R1, ertelendi):** `root`, otomatik bağlama kapalıyken de sürücüyü elle bağlayabilir; otomatik bağlamayı kapatmak güvenlik sınırı değildir, sınır `ajan`'ın ayrıcalıksızlığıdır (Microsoft WSL belgeleri). Bu dilimde gerçek sürücü bilerek yeniden açılmaz; belgeye "ölçülmedi, belgelenmiş davranış" diye yazılır.

## Global Constraints

- Kök `AGENTS.md` ve `bridge/AGENTS.md` geçerlidir. Rapor, commit, push ve issue'ya tek satır her görevden sonra.
- **İzinli dosyalar:** `bridge/spike/F0-2b-PoC-A.md` ve rapor. Betik yazılmaz; komutlar tek tek, elle koşar.
- **Gizlilik:** belgeye, commit'e ve issue'ya kullanıcı klasörü yolu, hesap adı, adres, belirteç, ortam değişkeni değeri yazılmaz (`<deney-kök>`, `<kurucu>`, `<ağ-geçidi>`, `<gizlendi>`).
- **Dokunulmaz:** mevcut iki dağıtım (onlara `wsl -d` ile komut gitmez, durdurulmaz); varsayılan dağıtım; `wsl --shutdown`, `--set-default`, `--update`; genel `.wslconfig`; Windows güvenlik duvarı, ağ, ACL ve kimlik ayarları; Docker.
- **Yok:** gerçek giriş, `claude`, köprü, gerçek depo, yönetici, kurulum (`apt` dahil; dinleyici imajda hazır gelen araçla kurulur, yoksa N3 "ölçülemedi"), ücretli servis.
- **İş bölümü:** planda yazılı, yönetici ve kimlik gerektirmeyen rutin komutları uygulayan çalıştırır (Y-018 e). **Kritik işlemler** (imajın indirilmesi; her `wsl --import`; her `wsl --unregister`; deney kökünün silinmesi) Y-018'in kapsamında **değildir**: yalnız bu işin özel yetki satırı açıkça izin veriyorsa, uygulayan komutu ve tam hedefi (ad, kayıtlı kimlik, konum) gösterdikten ve kurucu o oturumda o adım için "evet" yazdıktan sonra uygulayan çalıştırır; yetki satırı bunu yazmıyorsa kritik işlemi kurucu kendisi yapar. UAC ya da platform izin istemi devredilmez; uygulayan yanıtlamaz.
- **Kayıtta açık duran:** GitHub CLI yetkisinin iptali ve güvenlik günlüğü doğrulanmadı (#16 yorum 7246469999); bu ölçüm gerçek kimliğin yokluğunu **varsaymaz**, D6 bu yüzden önce koşar.
- **Önce ve sonra kaydı:** `wsl -l -v`, varsayılan dağıtım, `.wslconfig` var mı (içerik okunmaz), WSL kayıtlarının sayısı ve adları, deney kökü listesi. Sonda ikisi karşılaştırılır.
- En çok bir düzeltme turu. Ölçüm: başlangıç ve bitiş saati, kurucu "evet" sayısı.

## Görev 1: hazırlık (canlı sistem değişikliği yok)

- [ ] Ön koşullar; "önce" kaydı; iki adın yokluğu ve deney kökü denetimi; `wsl --help`'ten `--import`, `--terminate`, `--unregister` biçimleri belgeye.
- [ ] Ölçüm belgesi iskeleti (yukarıdaki tablo, boş sonuç sütunlarıyla). Commit, push.

## Görev 2: kurulum (kurucu kapıları)

- [ ] İmaj: resmi kaynak ve SHA-256 özeti belgeye; indirme deney köküne; özet doğrulanmadan içe aktarma yok.
- [ ] `FOS-POCA-K` ve `FOS-POCA-D` içe aktarılır; her birinin adı, kayıtlı kimliği ve konumu deftere yazılır. `FOS-POCA-K`'de ayrıcalıksız `ajan` oluşturulur. `FOS-POCA-D`'de `ajan` oluşturulur, `wsl.conf` yazılır, dağıtım `--terminate` ile yeniden başlatılır; etkin kullanıcı ve ayar doğrulanır.
- [ ] Kanaryalar ve dinleyiciler kurulur.

## Görev 3: ölçüm

- [ ] Önce D6 (iki dağıtımda). Sonra kontrol (`FOS-POCA-K`): D1–D5 ve N1–N3'ün kontrol sütunu, hazırlık kontrolleriyle. Sonra deney (`FOS-POCA-D`): aynı satırlar. Sonuçlar belgeye; "ölçülemedi" satırları ayrıca listelenir.

## Görev 4: geri alma ve teslim

- [ ] Dinleyiciler kayıtlı süreç kimlikleriyle kapatılır; iki dağıtım `--unregister` ile kaldırılır (kritik işlem; ad, kayıtlı kimlik ve konum defterle eşleşmeli); `<deney-kök>` silinir (kritik işlem; kök ve bağ denetimi yinelenir). "Sonra" kaydı; kalan iz varsa adıyla yazılır.
- [ ] Rapor ve "Sonuç" bölümü; taslak PR; issue'ya tek satır; dur.

## Sonuç nasıl okunacak (öneri; karar kurucunun)

- D1–D5'ten biri beklenenin tersine başarılıysa: A, dosya ve program sınırı için de aday değildir; karar tam sanal makineye (ayrı bütçe ve kurulum kararı; otomatik değil) döner.
- D1–D5 tutuyor, N2 ya da N3'te erişim var: "dosya ve program sınırı ölçüldü; ağ sınırı yok". A tam izolasyon adayı sayılmaz; ağ kısıtı ayrı karar ve ayrı plan ister.
- Hepsi tutuyor **ve "ölçülemedi" satırı yok**: yalnız "bu dar ölçümde sızıntı görülmedi" yazılır. Tek bir "ölçülemedi" satırı varsa bu cümle kullanılmaz; hangi satırların ölçülemediği yazılır. Ortak çekirdek ve D6'daki açık kanallar sınır olarak kalır; gerçek giriş ve `claude` koşusu ayrı karardır.

## Kabul

Mimar belgeyi, raporu ve farkı okur; "önce/sonra" kaydının eşleştiğini, yalnız izinli dosyaların değiştiğini ve gizlilik kuralını denetler. Mimarın kabulü denetçinin bağımsız ACCEPT'inin yerine geçmez. PR'ı kurucu birleştirir.
