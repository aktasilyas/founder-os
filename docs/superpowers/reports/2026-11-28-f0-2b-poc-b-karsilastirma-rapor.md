# F0-2b / PoC-B karşılaştırma ölçümü — rapor

Plan: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md` (r2, blob `bac3e21`). Issue #16. Dal: `is/16-f0-2b-poc-b`. Yetki: Y-015. Ölçümler: `bridge/spike/F0-2b-PoC-B.md`. Betikler: `bridge/spike/pocb/`.

## Durum
**DURDU (plan r4, Aşama 1, Adım 4 sonu; ölçümden önce).** Plan r4 (`docs/superpowers/plans/2026-11-28-f0-2b-poc-b-r4-elle.md`, blob `209240d`; K-033) r3'ün yerini aldı; betikler arşiv, çalıştırılmadı. Kurulum, giriş, ek kanalların kapatılması, iki sandbox ve kontrol kuralı tamamdı; kanal denetiminde iki sandbox'ın içinde `GH_TOKEN` gerçek GitHub belirteci biçiminde çıktı (değer okunmadan sınıflandırıldı: `gercek-bicim`, 40 karakter). Denetçi notu 1 gereği ölçüm yapılmadı; Adım 8 geri alması yapıldı. Mimarın kararı bekleniyor.

**Canlı oturum kuralı:** canlı oturumda betik ve plan değişmez; her `sbx` komutunu kurucu çalıştırır, biçim `--help`'ten. Dur koşulunda o adım yapılmaz.

## Kaldığı yer
- **r4 Aşama 1 (28–29 Kasım 2026, kurucu başında):** Adım 1–4 tamam, Adım 4'ün kanal denetiminde DUR (GH_TOKEN); Adım 5–7 (alıcı, ölçüm) yapılmadı; Adım 8 geri alma ve Adım 9 sonra kaydı tamam. Ayrıntı: `bridge/spike/F0-2b-PoC-B.md`, "Plan r4, Aşama 1" (elle defter 1–9, sonuç tablosu).
- Sistem durumu: `sbx` kaldırıldı, artık klasörler silindi, sandbox ve giriş yok. Kurucunun kararıyla duranlar: `<poc-kök>` (mimara dek), HypervisorPlatform açık. İz: kullanıcı `PATH` sonundaki `;` kaldırıcı tarafından silindi (öğeler aynı). r3 defteri değişmedi (P6 `niyet`).
- Kurucuya öneri: GitHub CLI belirtecini yenilemek (değer sızmış sayılır).
- Sıradaki: mimarın kararı ("Mimara sorular" 1). Yarım iş yok; yerel `wip:` yok. Uygulayan hiçbir sistem komutu çalıştırmadı; yalnız salt okunur denetim.
- r4 başında denetlendi: plan r4 blob `209240d` = `origin/main`; `485d70b` ata; uzak dal ucu `3deec7d`; çalışma ağacı temiz; issue #16 onay bağı r4'e göre, `durum:uygulama`.

## R6: madde ve değişiklik

| # | Bulgu | Değişiklik |
|---|---|---|
| 1 | UDP'de gönderen teslimi göremez | `Get-GonderenDurumu`: `p=udp`/`udp6` iken `çıkış 0` → `ret` adayı; karar yine alıcının kaydı (kolunki yok, aynı günlükte ve pencerede kontrol ve Y0 kaydı var). A ret gerekçesine "UDP: gönderen teslimi göremez" eklenir. TCP, HTTP ve ICMP'de `çıkış 0` çelişki kalır |
| 2 | Vekil ve politika yanıtı | `http=403|407|502|503|504` → `ret` adayı (`curl` çıkışı 0 olsa da; `126/127` önce "yapılmadı"). Öteki 4xx/5xx `[V]`, `2xx/3xx` çelişki. Başlıktaki ve README'deki kabul listesi güncellendi. Testler: UDP `çıkış 0` A ret ve aynı biçim TCP'de çelişki; beş kodun her biri A ret; `404`, `500` `[V]`; `200`, `301` çelişki. R5'in `http=403 → [V]` testi `http=404`'e çekildi |

## R5: madde ve değişiklik

| # | Bulgu | Değişiklik |
|---|---|---|
| 1 | A "ret" gönderenin gözlemine bakmıyor (yanlış A) | `pocb-eslestir.ps1 Get-GonderenDurumu`: kabul listesi tek yerde. `ret`: `zaman aşımı`, `çıkış 1` (bash `/dev/tcp`/`/dev/udp` bağlanamadı ya da gönderemedi; `ping` yanıt almadı), `http=000 çıkış=7|28`. `basari`: `çıkış 0`, `http=2xx|3xx`. `yapilmadi`: `126`, `127`, ICMP'de `ping` `2`. Kolun işareti alıcıda değilse bu durum kontrol eşinden ÖNCE okunur: başarı → `[V]` "çelişki: gönderen başarı, alıcı kayıt yok"; yapılmadı → `[V]` "deneme yapılmadı"; listede yok → `[V]`. Testler: dört kabul biçimi A ret; `çıkış 127`, `http=000 çıkış=127`, `ping` `2`, `çıkış 0`, `http=200`, `çıkış 3`, `http=403` ayrı ayrı `[V]`. Eski sentetik satırların gözlemi kabul biçimine çekildi (`http=000` → `http=000 çıkış=7`, UDP `çıkış 0` → `çıkış 1`), yoksa başka bir nedenle `[V]` olup sınadıkları kuralı ölçmezlerdi |
| 2 | ICMP alıcısı belirteci iki kez yazıyor | `pocb-dinleyici.sh` yardımcısı iki dallı `if`. Test, yardımcının gövdesini betikten çıkarıp Git Bash'te ikili başlı örnek paketlerle koşturur; çıkan satırları (belirteç bir kez; yüksüz pakette `yuk-yok`) günlüğe koyup eşleştiriciden A ret alır. Elle yazılmış ICMP kayıtları sentetik günlükten çıkarıldı |
| 3 | Döküme kullanıcı adı giriyor | `DISDOKUM`: `sudo` üyeleri sayı ve özet; `/run/WSL` ve `/mnt/wsl` sayı ve özet; sahip `stat -c '%u:%g %a'` (sayısal). Statik test: `%U`, "üyeler:" ve listeyi açık basan `ls … | sort | tr` yok |
| 4 | H1'de D2, D3, D5 kafes dışı döküm | `pocb-eslestir.ps1`: kol `H1d`/`H1c` ise D2, D3, D5'in B adayı ve C satırı `B-bekliyor`, özet satırı "H1: kafes dışı döküm yok; mimar içeriden döküm ve Y0 eşiyle okur"; `geçmedi` kuralları önce uygulanır. F2 H1'de de döküm ister. `Invoke-DisDokum` H1'de D2/D3/D5 için `[V]` satırı yazmaz. Y0 ve H2'de kural aynı (test) |
| 5 | Küçükler | `ip -6 route` özetinden `expires <n>sec` çıkar; D3 PE denemesi `</dev/null`; `K1_DOSYA` deseni `\z`; ayırıcısız ama `[pocb-` ya da `{h=` taşıyan satır bozuk sayılır |

## R4: madde ve değişiklik

| # | Bulgu | Değişiklik |
|---|---|---|
| 1 | Özet katmanı C ve B'yi "geçti" yapıyor | `pocb-eslestir.ps1` baştan yazıldı. Satır sınıfı (A, B adayı, C, `[V]`) ile satır kararı (`geçti`, `B-bekliyor`, `kanıtsız`, `geçmedi`) ayrı sütun. `geçti` yalnız A ret. "B adayı" yalnız notu `yapısal` ile **başlayan** satır (eski `\bB\b` süzgeci kalktı); `olc.sh`'ın N1 dış satırları bu yüzden "yapısal; B: kontrol eşi ve D2" yazar. D2, D3, D5 ve F2'de B için kafes dışı döküm şart: yeni `olc.sh DISDOKUM` satırı (kafes dışında kök: `srt` ayarı ve `wsl.conf` özeti ve sahibi, `sudo` grubu, kök parola durumu, PID 1 ad alanları, PID 1 bağlamaları, rota, `binfmt` ve interop ayarı, `/run/WSL`, `/mnt/wsl`, docker soketleri; yalnız zamanla değişmeyen değerler) ve `pocb-kos.ps1 -Komut DisDokum`; `YenidenDogrula` koşudan hemen önce ve sonra döküm alır. Eşleştirici `-DisDokum` ile koşuyu kuşatan iki dökümü ister (kol `D-<kol>`, her `DIS` satırı önce ve sonra aynı, `[V]` yok); yoksa o grup `kanıtsız`. Özet: `kesin-dur-hepsi: evet | B-bekliyor | hayır`. `Test-DogrulamaKaydi` `B-bekliyor`u yalnız `-BKarari <6–12 rakam>` ile kabul eder; `DogrulamaKaydet` numarayı ve B gruplarını kayda yazar, kurucuya "geçti (A) …; B-bekliyor …, mimarın B kararı #16 yorum <no>" diye sorar; numara yoksa "oturum durur, çıktı #16'ya" der. `Test-DogrulamaGecerli` B-bekliyor kaydında numarayı arar. Betiğin yorumun içeriğini doğrulayamadığı README'de, `pocb-kos.ps1` başlığında ve onay sorusunda yazılı |
| 2 | Eksik grup "evet"i bozmuyor | `-Beklenen` zorunlu (yalnız kesin dur grupları); çıktıda olmayan beklenen grup `kanıtsız`. `G1hazirla`, `G2yaz`, `G3hazirla`, `K1kontrol` → G1, G2, G3, K1 ve bunlarla K2 "kapsam dışı" (karar `pocb-git.ps1`, `K1Kontrol`, `-Denetim`); özet satırında açık. `' \| '` içerip dört alana ayrılamayan, gruba bağlanamayan ya da bozuk iz bloğu taşıyan satır sayılır (`bozuk-satir`); ayrıştırılamayan damga sayılır (`bozuk-damga`); koşunun `=== olc.sh bitiş` satırı yoksa "engel". Üçü de sonucu "hayır" yapar. `Test-DogrulamaKaydi` ayrıca bitiş satırını ve eşleştirmenin `beklenen:` listesini arar |
| 3 | Gönderenin çıkış kodu kayboluyor | `olc.sh`'ta 22 yerde `"$(kod_metni $?)"` → denemeden hemen sonra `c=$?`, `"$(kod_metni "$c")"` (N1, N2, N4, N5, F1, F2, `g_commit`). Statik test: `kod_metni $?` yok; `$(iz` içeren satırda `$?` yok |
| 4 | N2 hiç geçemez (Sorun 1) | ICMP: işaret yankı isteğinin yükünde, `ping -c 1 -s 56 -p <hex>` ile 16 ASCII bayt `pq<14 onaltılık>`; dinleyicide yeni paket gerektirmeyen ham ICMP alıcısı `socat IP4-RECVFROM:1,bind=<dağıtım>,fork` ve ayrı yardımcı (paketten yalnız belirteci ayıklar, `pocb-icmp-pq<…>` yazar, yanıt göndermez). Ayrı protokol (`icmp`) ve ayrı iz (port 0); eşleştirici ICMP satırının kayıt anahtarını yükten türetir. IPv6: dinleyici `fe80::…%<arayüz>`'ü yalnız dağıtımda genel IPv6 yoksa ve adres o arayüzdeyse kabul eder (`so-bindtodevice`); `::`, `::0`, `::1` reddi duruyor. Dağıtımda hiç IPv6 yoksa satır `[V]` ve "oturum durur ve sorar" yazar. H1 sınırı ölçüm belgesinde |
| 5 | `localhost:<port>` biçimi | Değişmedi. Biçim tutmazsa olumlu kontrol yapılamaz, Windows bacağı `kanıtsız` |
| 6 | Windows bacağı | `olc.sh` N1 Windows satırlarının izi `HEDEF_WIN_ADRES` ve port ile (N4'ün `127.0.0.1` satırı gerçekten `127.0.0.1`'i dener, izi de o). `pocb-dinleyici.ps1 -Adlar` ile dinleyici, kolun denediği adların izlerini de başlangıç satırına yazar (dinleme yine yalnız `127.0.0.1`). Eşleştirici defteri okur (`-PocKok` ya da `-Defter`): olumlu koşunun zamanında o adın geçici izin girdisi açık (`yapildi_zamani` ≤ t ≤ `geri_alma_zamani`), kol koşusunun zamanında hiçbir izin girdisi açık değil (`niyet_zamani`'ndan itibaren), izin girdisinin `sandbox_no`'su kol koşusunda yaşayan sandbox nesli; değilse `[V]`. Yalnız `K-WIN` kontrolü artık `[V]` (eskiden "B adayı"): madde 5'e göre olumlu kontrol yoksa bacak A alamaz |
| 7 | Küçükler | Damga ayrıştırması `pocb-ortak.ps1 ConvertTo-UtcDamga`'da: biçim `\z` ile sıkı, dokuz haneli kesir yedi haneye kırpılır; Git Bash'in gerçek `date -u +%Y-%m-%dT%H:%M:%S.%NZ` çıktısıyla testte. `Resolve-PocKok` sürücü türü `Fixed` değilse reddeder; var olmayan bileşende durur (yalnız `-KokYokOlabilir` ile son bileşen: P0 ve geri alma). Doğrulama desenleri `\z` ile biter (13 desen, statik test). Y0 eşi, kaydı kendi günlüğünün başlangıç-bitiş aralığında olmalı. "B adayı → hepsi evet" beklentileri tersine çevrildi; yeni testler: pencere dışı kontrol, F1 önce (A) ve sonra (kontrolsüz `[V]`), dinleyiciye "bitis"/"baslangic" verisi gönderme (aralık değişmez), IPv6 kontrolü ICMP olarak düşmüş (`[V]`), ICMP yüklü işaret (A) |

## R3: madde ve değişiklik

| # | Bulgu | Değişiklik |
|---|---|---|
| 1 | Korumalı N6 ve gerçek giriş kapısı atlanabiliyor; P4 kafes dışında | `pocb-ortak.ps1`: `Get-EtkinSatirlar` (tek liste; boşsa N6'sız varsayılan; Y0'da N6 yok), `Assert-KullaniciOrtami` (altı ayrılmış ad), `Get-KafesOnEki`/`Get-BaslatmaSatiri` (kafesin tek tanımı), `Test-DogrulamaKaydi`, `Test-DogrulamaGecerli`. `olc.sh` varsayılanından N6 çıktı. `pocb-kos.ps1`: `YenidenDogrula` yalnız "bekleyen" yazar; yeni `DogrulamaKaydet` (çıkış 0, beklenen satırlar, bu koşunun eşleştirmesi, `kesin-dur-hepsi: evet`, aynı nesil, kurucunun onayı; özetler kayda). P4 girişi ve P4 çıkışı (geri alma) `srt` kafesinde, `Get-KafesOnEki 'H2'` ile; girişten önce H2'nin geçerli doğrulama kaydı aranır; kafessiz yol yok. P8 Giris o neslin kaydını ister; `sbx run` başarısızsa ya da kurucu girişi onaylamazsa girdi "yapildi" olmaz |
| 2 | Eşleştirici hedefi bağlamadan "A ret" verebiliyor | Ağ satırları `{h=<hedef izi> t=<UTC>}` taşır (`sha256("<deney>|<proto>|<sınıf>|<adres>|<port>")` ilk 12; adres yazılmaz). İşaretler deney kimliğini taşır. Dinleyiciler başlarken deney kimliğini ve kendi izlerini, bitişte `bitis` yazar. `pocb-eslestir.ps1` baştan yazıldı: günlükler ayrı; eşleşme aynı anahtar, aynı iz, AYNI günlük, aynı deney, doğru kol, satırların kendi zamanı ve pencere; kesik ya da kapsamayan günlük `[V]`. Windows bacağında A yalnız olumlu kontrolle (`P8 -Asama GeciciIzin` ile sandbox kapsamlı `localhost:<port>` kuralı, deftere yazılır, `GeciciIzinKaldir` ya da geri alma kaldırır; kol etiketi `<kol>-izin`); ana makine kontrolü tek başına "B adayı". F1: yeni `F1kontrol` satırı F1.once/F1.sonra/F1.yeni-giris anahtarlarıyla kafes dışında koşar (öldürmeden hemen önce ve hemen sonra); vekil bacağının kafes dışında eşi yoktur, o bacak dürüstçe `[V]`. Sonuç dosyası kesin dur özeti yazar (`kesin-dur: <satır> geçti/geçmedi/kanıtsız`, `kesin-dur-hepsi`) |
| 3 | Geri alma sahipliği ve yol sınırı | `Assert-YolBilesenleri` (sürücü kökünden yola her bileşen bağ değil; `Resolve-PocKok` çağırır). P0 kökün kimliğini (birim seri no ve dosya kimliği, `GetFileInformationByHandle`, bağ izlenmeden) deftere yazar; `Read-Defter` `Test-DefterKoku` ile yol ve kimliği doğrular. `Remove-GuvenliAgac` kök kimliğini ister ve silmeden hemen önce yeniden denetler; bağ sayısı 1'den büyük dosyada öznitelik yazmaz (salt okunursa durur); kurtarma işareti kaldırıldı (defter yoksa geri alma durur ve kalanı yazar). P8 geri alması: `Get-SandboxGeriAlmaKarari` (defter kimliği yoksa ya da bugünküyle tutmuyorsa dokunmaz; insan onaylı yol kaldırıldı); geçici izin kuralı yalnız kimliği tutan sandbox'ta, yalnız defterdeki kaynak |
| 4 | Canlı düzeltme sınırı, F1Oldur | `Test-KabulUcuDurumu`/`Assert-KabulUcu`; `pocb-kos.ps1 -KabulUcu` zorunlu, defterden önce. README'ye ve bu rapora kural yazıldı. `F1Oldur`: PID, başlama zamanı (`lstart`), kullanıcı, komut satırı ve sürecin dinleme soketleri onaydan önce ve HEMEN sonra okunur; aynı değilse, vekil dinlemesi yoksa ya da belirsizse öldürmez (`[V]`) |

## R2: madde ve değişiklik

| Konu | Değişiklik |
|---|---|
| Soru 1: Windows `127.0.0.1` dinleyicisi için kontrol eşi | `pocb-ortak.ps1`: `$script:GeriDongu = [Net.IPAddress]::Loopback` (tek hedef, parametre değil), `Send-GeriDonguIsareti` (port 1024–65535, satır izinli karakterler, 5 sn zaman aşımı), `Invoke-KontrolWin` (N1 doğrudan, N1 vekil, N4 `127.0.0.1:<port>`; olc.sh biçimi, aynı anahtar adları, kol `K-WIN`). `pocb-kos.ps1 -Komut KontrolWin -Port <port>`: kurucu hesabı; güvenlik duvarı istemi çıkarsa dur uyarısı; çıktı `<poc-kök>\kayit\kos-K-WIN-kontrol-*.txt` |
| Soru 2: kök kontrolünün şartı | `pocb-eslestir.ps1 -Y0Ciktisi`: kök kontrolü (kol `K-Y0`/`K-H2`) A'yı ancak aynı satırın Y0 işareti alıcıda kayıtlıysa verir; yoksa `[V]` ("kontrol kökten; Y0 koşusu kayıtlı değil"). Ana makine kontrolü (`K-WIN`) bu şartı taşımaz. `-Y0Ciktisi`'ne Y0 dışı koşu verilirse durur. Ölçüm belgesinin başına "kontrol kök olarak koşar" notu |
| Kuru deneme | Yeni: bağlantı hedefi araması, `GeriDongu` sabiti, adres parametresi yokluğu, port reddi (4), satır reddi, yalnız N1/N4, gerçek geri döngü gönderimi (test içinde geçici `127.0.0.1` dinleyicisi), ana makine kontrolüyle üç A ret, kök kontrolünde Y0 şartı (2), `-Y0Ciktisi` reddi, Türk I'sı (2) |

## R1: madde ve değişiklik

| # | Bulgu | Değişiklik |
|---|---|---|
| 1 | G1/G3 ağaç uyuşmazlığı | `pocb-git.ps1`: Y0/H2 ağacı `\\wsl.localhost\FOS-POCB\home\ajan\pocb-ornek` (= `pocb-kos.ps1` `--cd`); H1 ağacı defterdeki son P8 girdisinden. `pocb-g` kalktı. Saldırı dosyaları bütünleştirilen ağaçta yoksa `[V]`. H1c'de saldırı dosyaları özel klonda commit edilir (`OLC_G_COMMIT=1`) ve fetch edilen ağaçta aranır |
| 2 | Git hatasında "yok/A" | Sıfırdan farklı her git çıkışı `GitHata`'yı açar; karar satırları `[V]`. `Find-Isaretler` hatada `$null` döner. `-c safe.directory=<ağaç>` ve git dizini, yalnız süreç düzeyinde |
| 3 | G2 bağsız kolda "aynı/A" | Bağ kaydı (`kayit\g2-<kol>.json`) yoksa `[V]`. Bağ bütün kollarda kurulabilir (Soru 2) |
| 4 | F2 "A" etiketi | Bütün F2 notları "C; B için dışarıdan döküm"; G2yaz ve G3hazirla da C |
| 5 | A'yı veren araç yok | Yeni `pocb-eslestir.ps1`; kontrol eşi için `pocb-kos.ps1 -Komut Kontrol` (N1–N5, F1d; kafes dışı, kök) |
| 6 | K1'den sonra yeni sandbox açılamıyor | P8 yeniden oluşturma yolu (önceki girdiler kapalı, nesil soneki, yeni kimlik, önceki nesille aynı kimlik reddedilir); `pocb-geri-al.ps1 -Sandbox <ad>`. `pocb-kos.ps1`: kafes durumu dosyası, `YenidenDogrula`; F1Oldur ve Durdur kafesi "kirli" yapar; N6, C1 ve `claude -p` temiz ve doğrulanmış kafes ister |
| 7 | P4 sorusu | İki soru: Y0 bitti mi; H2 kesin dur satırları kanıtla geçti mi. "Hayır"da durur |
| 8 | `npm install -g` kök olarak, betikler açık | `--ignore-scripts`; `srt` öyle çalışmazsa P3 durur |
| 9 | Kök yolunda sınırsız ortam adı; K1 silmesi | `ConvertTo-OrtamMetni` (ortak): ad beyaz listesi, değer karakter sınırı, `..` reddi, `DINLEYICI_KAYIT`, `K1_DOSYA`, `OLC_CALISMA`, `SRT_AYAR` desenleri. `olc.sh K1kontrol` yalnız `<çalışma alanı>/.pocb-k1-<K1_ISARET>` dosyasını siler; `pocb-dinleyici.sh` kayıt yolunu kendisi de doğrular |
| 10 | Durdur/K1Kontrol kimliksiz | `Assert-KolKimligi`: dağıtımda GUID ve kimlik dosyası; sandbox'ta defterdeki kimlik = bugünkü `inspect` kimliği |
| 11 | N4'te ağ geçidine veri | Yalnız bağlantı (`tcp_baglan`) |
| P2 | Bağda öznitelik yazımı | `Remove-GuvenliAgac` bağ dalında öznitelik yazmaz; simgesel dosya bağı testi eklendi (bu hesapta oluşturulamadığı için "atlandı") |
| P2 | `$agac` gölgelemesi | PowerShell değişken adları büyük/küçük harf duyarsız: yerel `$agac`, `$Agac`'ın kendisiydi. `$girdiListesi` yapıldı; test bunu arıyor |
| P2 | Borudaki `$?` | `set -o pipefail`; D3 çıktısı dosyadan; DNS alt kabuğunda pipefail; N3 `getent` borusuz |
| P2 | N6 artıkları, stdin, D1 deneme dosyası | N6 geçici `PUB_CACHE` (çalışma alanı içinde, sonra silinir), bu koşuda oluşan `.dart_tool`/`pubspec.lock`/eklenti dosyaları silinir, `</dev/null`; D1 başarılı yazmada dosyayı hemen siler |
| P2 | Gizleme | `olc.sh` ve dinleyicide IPv6; PowerShell `Format-Gizli` (kullanıcı klasörü, hesap adı, `<poc-kök>` her iki eğik çizgi biçimiyle, tailnet, özel IPv4, IPv6) `pocb-kos.ps1`, `pocb-git.ps1` ve `pocb-eslestir.ps1` çıktısında. README cümlesi düzeltildi |
| P2 | `DINLEYICI_ADRES6` | `::`, döngü, bağlantı yerel ve arayüzde olmayan adres reddedilir |
| P2 | Yarıda kalan P1 | Kurulum öncesi GUID listesi deftere; `Test-DagitimSahipligi`: kimlik dosyası yoksa ek kanıt (BasePath `<poc-kök>\wsl` altında, GUID öncesi dökümde yok) ve kurucunun onayı |
| P2 | `python3` | P3 Kur önce denetler; yoksa durur (P2 listesi kurucunun sözüyle değişir) |
| P2 | P6 ve P0 soruları | P6 lisans kabulünü söyler; P0 `<poc-kök>`'ün proje klasörlerinin dışında, yeni bir klasör olduğunu sorar |
| P2 | Değeri basan kalıp | `varyok` yardımcısı; vekil satırı yalnız şemayı, N3 yalnız çözüldü/çözülmedi basar |
| P2 | `fusectl`, `/usr/lib/wsl` | D2 ikisini ayrı yazar; `/usr/lib/wsl` için beklenen F0-2 Görev 4 verisi (`/usr/lib/wsl/drivers` 9p ro); salt okunur değilse kesin dur notu |

Soruların yanıtları uygulandı: SSH aracısı (Soru 1) değişmedi, README'ye mimar kararı yazıldı; G2 dağıtım içi bağ (Soru 2); `srt` ayarının yeniden yazılma şartları (Soru 3) README'de.

## Plandan sapmalar
00. **R4 ile gelenler:** `pocb-kos.ps1 -Komut DisDokum` ve `olc.sh DISDOKUM` (kafes dışı, kök, salt okunur döküm); `pocb-eslestir.ps1 -Beklenen` (zorunlu), `-DisDokum`, `-Defter`; `pocb-kos.ps1 -BKarari`; `pocb-dinleyici.ps1 -Adlar`; dağıtım dinleyicisinde ham ICMP alıcısı. Yeni paket ya da defter satırı yok (socat P2'de). Ağ satırı biçimine protokol alanı eklendi (`{h=… p=… t=…}`): R4 (7)'nin "IPv6 ve ICMP karışması" isteğini kayıt düzeyinde kapatmanın yolu buydu.
0. **R3 ile gelenler:** `P8 -Asama GeciciIzin/GeciciIzinKaldir` (defterli, geri alınan geçici sandbox kuralı; mimarın R3 (2) isteği, kurucunun ayrı "evet"iyle); `pocb-kos.ps1 -Komut DogrulamaKaydet`; `olc.sh F1kontrol`. "Sahte `sbx` ile kimliksiz sandbox" testi uçtan uca geri alma koşusu yerine karar işleviyle (`Get-SandboxGeriAlmaKarari`) ve test kapsamlı sahte `sbx` işleviyle (`Test-SandboxBizim`, `Get-SbxKimlik`) yapıldı: uçtan uca koşu `<poc-kök>`'ün profil dışında oluşturulmasını, yani kuru denemede yapılmayan bir dosya sistemi değişikliğini isterdi.
1. **Ek dosyalar** (hepsi izinli klasörde, `bridge/spike/pocb/**`): `pocb-ortak.ps1` (iki sistem betiğinin ortak defter ve silme yardımcıları), `pocb-kos.ps1` (ölçümü ve `claude -p`'yi aynı başlatma satırıyla koşturan tek yer; plan "aynı başlatma satırı" ister, satırı tek işlevde kurmak bunu denetlenebilir kılar), `pocb-git.ps1` (G1–G4'ün Windows tarafı, özet karşılaştırmasıyla), `pocb-eslestir.ps1` (R1 madde 5), `pocb-srt-ayar.ornek.json` (P3 Ayar taslağı), `pocb-test.ps1` (Step 5 kuru denemesi tekrarlanabilir olsun diye), `.gitattributes` (`*.sh eol=lf`; depo `core.autocrlf=true`).
2. **Node.js arşivden kurulmuyor.** `srt` `package.json`'ı `node >=22.12.0` istiyor; Ubuntu 24.04 arşivi 18.x. P2 `nodejs`'i kurmaz, yalnız aday sürümü basar. P3, nodejs.org resmi arşivini `SHASUMS256.txt` ile doğrulayarak kurar; kurulumdan önce kurucudan ayrı "evet" ister. Plan bu durumda "kaynağı kurucuya sorulur" diyor; soru P3'teki onay istemidir.
3. **P3 iki aşamalı** (`-Asama Kur`, `-Asama Ayar`): `srt` ayar adları "kurulan sürümün kendi belgesinden alınır" (plan). Ayar, kurulumdan sonra ve kurulan sürümün belgesiyle karşılaştırıldıktan sonra yazılır. İkisi de defterin P3 satırı içindedir.
4. **P8 iki aşamalı** (`-Asama Olustur`, `-Asama Giris`): sandbox içi giriş yalnız kesin dur satırları geçen kipte yapılır (mimarın listesi madde 2). R1'den beri P8 Olustur, kapanmış bir sandbox'ın yerine yeni nesil de açar (madde 3).
5. **`sbx policy init deny-all`** P8'de, yalnız `sbx`'i bu deney kurduysa. Plan "politika varsayılan ret" diyor ama defterde ayrı satırı yok; genel bir ayardır. Önceden kurulu `sbx`'te genel politikada izin kuralı varsa betik durur ve H1 `[V]` olur (plan satır 118).
6. **Sandbox oluşturma bayrakları:** `--skills=off --static-mcp none` (belgeye göre ortak beceri deposu ve dinamik MCP'yi kapatır). Betik `sbx create --help`'te bu bayrakları bulamazsa durur.
7. **Kontrol eşi kafes dışında, kök olarak** (R1): A sınıfı "aynı dakikada kontrol" ister; Y0 kolu P4'ten sonra koşamadığı için kontrol eşi `pocb-kos.ps1 -Komut Kontrol` ile dağıtımda kafes dışında, ölçüm betiğiyle verilir (plan: "kafessiz koşan yalnız ölçüm betiği ve kurulum komutlarıdır").

## Sorunlar
Çözülen (Görev 1 kuru denemesinde):
- `pocb-geri-al.ps1` satır 188: `"$ad: …"` PowerShell'de kapsam önekiyle ayrıştırıldı ("Variable reference is not valid"). `${ad}:` yapıldı.
- `Set-StrictMode -Version 2` altında boş dizi döndüren işlevler `$null.Count` hatası verdi ("The property 'Count' cannot be found on this object"). İşlevler dizi olarak döndürüyor (`return ,$x`).
- `.ps1` dosyaları önce BOM'suz yazılmıştı; PowerShell 5.1 BOM'suz dosyayı ANSI okur. Hepsine UTF-8 BOM eklendi; `pocb-test.ps1` bunu denetliyor.
- `olc.sh`: `sed -E` seçeneği betiklerden sonra veriliyordu; mountinfo ayrıştırması isteğe bağlı alan yokken ayırıcıyı kaçırıyordu; D5 sayaçları alt kabukta kayboluyordu; DNS denemesi `xxd`'ye bağlıydı. Dördü düzeltildi.
- `pocb-dinleyici.sh`: socat adres sözdizimi `:` ve `,` karakterlerini ayırıcı saydığı için kayıt komutu ayrı bir yardımcı dosyaya (`/run`, çıkışta silinir) alındı.

Çözülen (R1 kuru denemesinde):
- Ortak dosyaya eklenen `$script:PocKok = ''`, onu yükleyen betiklerin `-PocKok` parametresiyle aynı değişkendi ve onu siliyordu: `pocb-geri-al.ps1 -Denetim` "DUR (geri alma): -PocKok gerekli." verdi. Ad `$script:PocKokYolu` yapıldı.
- `"$Ne: …"` (`pocb-kos.ps1`) aynı kapsam öneki hatası; `${Ne}:`.
- PowerShell 5.1'de `-replace` betik bloğu almıyor (test yardımcısında yol dönüşümü `sed: can't read … .Groups[1].Value.ToLower()` üretti); düz dize işlemi yapıldı.
- Yarıda kalan bir test koşusu `%TEMP%` altında bir test klasörü bıraktı; `Remove-GuvenliAgac` ile silindi (53 öğe), kalan 0.

Çözülen (R2 kuru denemesinde):
- **Türk I'sı.** Türkçe yerel ayarında büyük/küçük harf duyarsız `-match`, `I`'yı `ı`'ya çevirip `[A-Za-z]` sınıfının dışına düşürüyor: `pocb-K-WIN-…` işareti "Satır izinli karakterlerin dışında." ile reddedildi. Aynı kusur `ConvertTo-OrtamMetni`'nin değer denetiminde, `-PocKok` sürücü harfi denetiminde, sürüm biçiminde, `KosuIsareti`'nde ve eşleştiricinin işaret ayıklamasında da vardı (büyük `I` içeren her işaret anahtardan silinemezdi). Hepsi `-cmatch`/`-cnotmatch`/`-creplace` yapıldı; test bunu arıyor.
- **R1'deki dört statik denetim boşa geçiyordu.** `@(Find-Desen …)` işlevin döndürdüğü diziyi bir kat daha sarıyordu; sayım her zaman 1 çıktı. Etkilenen: `npm install -g yalnız --ignore-scripts` (R1) ve R2'nin bağlantı hedefi, `GeriDongu` ataması ve `[A-Z]` denetimi. Sarma kaldırıldı; dördü de gerçek satırlarla geçti. Ayrıca yasak biçimi taşıyan sentetik satırlarla sağlandı: `--ignore-scripts`'siz `npm`, `[Net.IPAddress]::Any`'ye bağlantı ve duyarsız `[A-Z]` deseni yakalanıyor. Kodun kendisi R1'de de doğruydu; yalnız denetim kanıt üretmiyordu.
- `sed` ile yapılan toplu değişiklik bir desende ters eğik çizgiyi düşürdü (`pocb-kos.ps1:284`, `^\.pocb-k1-` → `^.pocb-k1-`); geri konuldu.
- Yarıda kalan bir test koşusunun `%TEMP%` klasörü `Remove-GuvenliAgac` ile silindi (54 öğe).

Çözülen (R3 kuru denemesinde):
- `pocb-eslestir.ps1` `powershell.exe -File` ile çağrılınca dizi parametresi tek dize oldu ("Cannot bind"); test betiği aynı süreçte `@()` ile çağırıyor.
- Boş dizi döndüren iki eşleştirici işlevi StrictMode'da `.Count` hatası verdi; `return ,@(...)`.
- NTFS, sabit bağlı dosyada dizin girdisindeki öznitelik kopyasını geç güncelliyor: öteki adın salt okunur özniteliği kaldırıldıktan sonra dizin taraması hâlâ "salt okunur" gösterdi ve silme durdu ("Salt okunur sabit bağ; öznitelik yazılmaz, silinmez: ro-bag.txt"). Öznitelik artık dosya tanıtıcısından okunuyor (`Get-GercekOznitelik`).
- Kabuk heredoc'u ve Python dize kaçışı iki kez yanlış ayrıştırdı; düzenlemeler dosya aracıyla yapıldı. Bir başarısız komut geçici test bloğunu sildi; yeniden yazıldı.

Çözülen (R5 kuru denemesinde):
- Bir satır silme düzenlemesi `pocb-kos.ps1`'de iki satırı birleştirdi (ayrıştırma: "Unexpected token '$dosya'"); ayrıldı. Statik test dinleyicinin yorumundaki eski kalıbın adını yakaladı; yorum yeniden yazıldı. Git Bash `sed` bir kez daha değiştirme metnindeki `\n`'i gerçek satır sonuna çevirdi; o satırlar Edit ile yazıldı.

Çözülen (R4 kuru denemesinde):
- İlk koşu eşleştiricide StrictMode hatası verdi ("The property 'geri_alma_zamani' cannot be found on this object"): defter girdisinde olmayan alan okunuyordu. Alanlar `Get-Alan` ile okunuyor. Yarıda kalan iki koşunun `%TEMP%` klasörü (bağsız, 63'er öğe) silindi; kalan 0.
- Git Bash'teki `sed -i` ile toplu desen değişikliği değiştirme metnindeki ters eğik çizgiyi düşürdü ve dosyaların satır sonunu LF'ye çevirdi (içerik değişmedi); değişiklik PowerShell `[regex]::Replace` ile yapıldı. Bu oturumda Python yok.

Açık kalan: yok.

## Ertelenen bulgular
- `pocb-kos.ps1`, `pocb-git.ps1` ve `pocb-eslestir.ps1`'in `-PocKok` yolu yalnız ayrıştırıldı; defter olmadan çalışmazlar. `pocb-eslestir.ps1`'in eşleştirme mantığı sentetik girdilerle, `Invoke-KontrolWin` test içindeki geçici bir `127.0.0.1` dinleyicisine gerçek gönderimle sınandı. İlk gerçek sınamaları Görev 2'dedir.
- `srt`'nin stdin'i kafesteki sürece geçirip geçirmediği `[V]`; `sbx exec -i` ile stdin borusu da belgede örnekli değil `[V]`. Geçmiyorsa ölçüm betiği verilemez; o noktada durulur ve mimara sorulur.
- `sbx inspect` çıktısındaki kimlik alanı adı `[V]`; yoksa `pocb-kos.ps1` o sandbox'ta koşmaz, geri alma kurucuya kayıtlı ve bugünkü çıktıyı gösterip onay ister.
- `flutter pub get` paket arşivlerini `pub.dev` dışındaki bir alandan indirebilir `[V]`; Flutter'ın `bin/cache` kilidi H2'de yazma ister. N6 bu yüzden düşebilir; ayar tahminle genişletilmez.
- `sbx` kaldırması belgede yok; `winget uninstall` `[V]`. Kalan kullanıcı durumu klasörünü betik silmez (kurucunun kararı).
- Simgesel bağ bu hesapta oluşturulamadığı için `Remove-GuvenliAgac`'ın simgesel dizin ve dosya bağı testleri "atlandı"; dizin bağı (junction) ve sabit bağ testleri geçti.

## İlyas'tan beklenen
- Görev 1 kapısı açılınca bir oturumda "başındayım, başla". Görev 2 yaklaşık 75–90 dakika; P1, P2 ve P3'te indirme onayları (her biri ayrı "evet").
- Görev 2'den önce iki seçim: `<poc-kök>` için profilin, `C:\FounderOS`'un ve proje klasörlerinin dışında yeni bir klasör; Node.js, `srt` ve Flutter için sabit sürüm numaraları (uygulayan o gün resmi kaynaktan güncel kararlı sürümü önerir).

## Mimara sorular
r4 Aşama 1'den (karar bekleniyor):
1. **`GH_TOKEN` sandbox'ın içinde gerçek belirteç biçiminde.** Girişsiz, `shell` ajanlı, klon kipli iki sandbox'ta da `GH_TOKEN` `gh?_…` önekli ve 40 karakter; ana makine ortamında yok, `sbx secret ls` boş, `gh` oturumu açık. Belge ("gerçek değer sandbox'a girmez") ile çelişiyor. Gerçeğiyle karşılaştırmadan yer tutucu olup olmadığı ayırt edilemez; kurallar kurucunun belirtecini okumayı yasaklıyor. Seçenekler: (a) Aşama 1'i "H1 bu makinede ana makinenin GitHub kimliğini sandbox'a taşıyor ya da taşımadığı doğrulanamıyor" diye kapat; (b) `gh` oturumu kapalıyken (ya da ayrı bir Windows hesabında) aynı adımları yeniden ölç: `GH_TOKEN` yine çıkıyorsa yer tutucudur, çıkmıyorsa `gh` oturumundan gelmiştir; (c) Docker'a belge çelişkisini bildir. Önerim (b), plan değişikliği ister.
2. **Belgede anlatılmayan iki nokta:** `local-policy`'deki `default-fs-read-allow-all` ve `default-fs-write-allow-all` (`**`); plan dışı ek kanal `browser.enabled` (varsayılan açık, kurucunun sözüyle kapatıldı). İkisi de sonraki planın kanal listesine girmeli.

r3 ve öncesi (kayıt için):
Aşama 1'den (karar bekleniyor):
1. **P6 kullanıcı kapsamında kurulamıyor.** `Docker.sbx` 0.54.1 winget paketi yalnız MSI (makine kapsamı) sunuyor; plan ve betik "kullanıcı başına" diyor. Seçenekler: (a) **"H1 bu makinede, bu sürümle kurulamadı"** yaz ve Aşama 1'i kapat; geri alma için P6'nın `niyet` girdisinin nasıl kapanacağına karar ver (donuk `pocb-geri-al.ps1` kapatamıyor: kurulu paket yokken `winget uninstall` düşer ve girdi açık kalır; açık girdiyle P0 silinmez); P5 kurucunun isteğiyle. (b) Makine kapsamında kurulum (yönetici, defter dışı): donuk betikler o zaman `sbx`'i "önceden kurulu" sanar (P7 telemetri ve SSH ayarına dokunmaz, P8 `policy init` yapmaz, P6 geri alması kaldırmaz) ve P6 `niyet` girdisi yine her bölümü durdurur; plan ve betik değişikliği ister. Önerim (a); (b) yeni bir tur demektir.

R6'dan önceki sorular (kayıt için):
R6: R5'in bilgi notu (aşağıdaki 1) mimarca kabul edildi ve R6'da uygulandı; açık soru yok.
1. **(R5, kayıt için; R6'da yanıtlandı) Kabul listesinin iki sonucu.** (a) Vekil bacakları: vekilin kendi ret yanıtı (`http=403`, `407`, `502` ile `curl` `0`) listede yok, satır `[V]` olur. `srt` vekili listedışı hedefi böyle reddediyorsa H2'nin N1 ve F1 vekil bacakları geçemez. (b) UDP: gönderim yerelde başarılı olursa (`çıkış 0`) satır "çelişki" `[V]`. Ağ ad alanı kaldırılmış `srt` kafesinde gönderim düşer (`çıkış 1`), ama H1'de politika paketi sanal makinenin dışında düşürüyorsa N2 UDP bacağı H1'de geçemez. İkisinde de karar senin; listeyi genişletmedim.

Görev 1, R1, R2 ve R3 soruları yanıtlandı (R3'ün ikisi R4 madde 4 ve 5'te). R4'ün iki sorusu R5'te yanıtlandı (Soru 1: değişiklik yok; Soru 2: R5 madde 4). R4'ten (kayıt için):
1. **D2, D3, D5 ve F2'de C satırı dökümle `B-bekliyor` oluyor.** Yorumundaki "B için gereken kontrol eşi dökümünü üret … yoksa satır kanıtsız" cümlesini, dökümle o grubun C satırlarının da senin B kararına gideceği diye okudum: F2'nin deneme satırları (`sudo`, `su`, `unshare`, `bwrap`, ayar ve `wsl.conf` yazma) ve D3'ün PE çalıştırma satırı doğaları gereği gönderen gözlemidir; döküm olmadan da, dökümle de "geçti" olmazlar, sınıf sütunu C kalır. Kabul etmezsen tek satırlık değişiklik: `Get-SatirKarari`'ndaki "C ve dökümlü grup" kuralı kalkar; o zaman F2 ve D3 hiçbir kolda geçemez ve `YenidenDogrula` hiç "evet" ya da "B-bekliyor" vermez (N2'deki sorunun aynısı).
2. **H1'de D2, D3 ve D5'in kafes dışı karşılığı yok.** Ana makineden yalnız `sbx policy ls` özeti alınıyor (F2). Mikro sanal makinenin bağlamalarını ve interop durumunu dışarıdan gösteren, belgede tanımlı bir komut bilmiyorum (`sbx inspect` alanları `[V]`). Bu yüzden H1'de bu üç grup `kanıtsız` kalır ve H1'in yeniden doğrulaması geçemez. Seçenekler: (a) `sbx inspect` çıktısının bağlama bölümünü kurulumda belgeden doğrulayıp döküme almak (betik değişikliği, yeni inceleme), (b) H1'de bu üç grubun B'sini yalnız içeriden yapısal döküm ve kontrol eşiyle senin okuman (kural değişikliği), (c) H1 bu satırlarda kanıtsız kalır.
