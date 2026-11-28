# F0-2b / PoC-B karşılaştırma ölçümü — rapor

Plan: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md` (r2, blob `bac3e21`). Issue #16. Dal: `is/16-f0-2b-poc-b`. Yetki: Y-015. Ölçümler: `bridge/spike/F0-2b-PoC-B.md`. Betikler: `bridge/spike/pocb/`.

## Durum
**Takılmadı.** Görev 1 ve düzeltme turları R1, R2, R3 bitti; Görev 1 kapısında duruyor. Görev 2 şu üçü olmadan başlamaz: mimarın Görev 1 paketine ACCEPT'i, denetçinin `F0-2b/POC-B-BETIK` ACCEPT'i (T1 CHALLENGE'dan sonra T2), kurucunun o oturumda "başındayım, başla" sözü.

**Canlı oturum kuralı (R3 (4)):** canlı oturumda betik değişmez. `pocb-kos.ps1 -KabulUcu <SHA>` betik klasörü temiz ve `HEAD` kabul edilen uç değilse durur. Hata çıkarsa oturum durur, raporlanır; kurulmuş ortam dondurulmuş `pocb-geri-al.ps1` ile geri alınır. Düzeltme yeni uç, mimar ve denetçi kabulü ve yeniden ölçüm demektir.

## Kaldığı yer
- **Oturum devri (28 Kasım 2026): bağlam doldu; R4 BAŞLAMADI.** Mimarın R4'ü (issue #16 yorum 7243398638, incelenen uç `e2626fc`) okundu, hiçbir maddesi uygulanmadı. Yeni oturum `/fos-is 16` ile açılır; sırayla bu dosya, kök `AGENTS.md`, R4 yorumu okunur ve R4 madde 1'den başlanır (eşleştirici özeti: `geçti` yalnız A, `B-bekliyor`, `kanıtsız`/`geçmedi`; C yükselmez; `DogrulamaKaydet -BKarari <yorum no>`). Ardından madde 2 (`-Beklenen`, eksik grup `kanıtsız`, G/K grup eşlemesi, ayrıştırılamayan satır sayımı), 3 (`$(iz …)` sonrası `$?`: her denemeden hemen sonra `c=$?`; statik test), 4 (ham ICMP alıcısı `socat` ya da `python3`, `ping -p` yükü, ayrı sınıf ve iz; IPv6 için `fe80::…%eth0` bağlantı yerel hedef, `::`/`::1` reddi kalır), 5 (değişiklik yok), 6 (Windows bacağında iz gerçek hedefi kapsar; olumlu kontrol defterdeki geçici izin girdisinin açık/kapalı zamanına bağlanır), 7 (küçükler: `%N` damgası testte, sabit disk denetimi, var olmayan bileşende dur, `\z`, Y0 eşi kendi günlük aralığında, ters çevrilecek iki test ve eksik testler).
- Son biten: R3 (denetçi T1 CHALLENGE, PR #57 yorum 7242947768; mimar, issue #16 yorum 7242974969; incelenen uç `ca60e26`), uç `e2626fc`. Önceki: R2 `ca60e26`, R1 `67f9229`, Görev 1 `5613cf8`.
- Sıradaki: R4 (yeni oturumda). Sonra mimarın R4 incelemesi, denetçinin T2'si; Görev 2 Step 1 yalnız Görev 1 kapısı açılınca.
- Yarım iş yok; yerel `wip:` commit'i yok. Canlı sistem işlemi yapılmadı; hiçbir bölüm `-Dene` olmadan çalıştırılmadı. Kuru denemenin `%TEMP%` altındaki test klasörleri silindi (kalan 0).
- R3 başında yeniden denetlendi (28 Kasım 2026): plan blob `bac3e21` = `origin/main`; `09d2bf0..origin/main -- bridge/` boş; uzak dal ucu `ca60e26` (başka yazan yok); çalışma ağacı temiz. R1–R3, Görev 1'in (betik ve kuru deneme) devamıdır; Y-015 kapsamında, canlı işlem yok. Tur istekleri CTO oturumundan, kurucunun "sen ilet" sözüyle geldi.
- Denetim: `pocb-test.ps1` **196 tamam, 0 hata** (R2'de 133, R1'de 114, Görev 1'de 70). Belge işi olduğu için npm denetimi yok; `bridge/` ürün kodu değişmedi.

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
Görev 1, R1 ve R2 soruları yanıtlandı ve uygulandı. R3'ten:
1. **N2 kesin duru pratikte geçemez.** Plan ve listen gereği ICMP denetimli bacağı alıcı gözlemi olmadan `[V]`, IPv6 bacağı dağıtımda IPv6 adresi yoksa `[V]`. Eşleştirici bunları "kanıtsız" saydığı için N2 içeren `YenidenDogrula` hiçbir zaman `kesin-dur-hepsi: evet` vermez; dolayısıyla H2'de N6, `claude -p` ve P4 girişi hiç açılamaz. Koşulu gevşetmedim. Karar senin: (a) ICMP ve IPv6 için denetimli alıcı (kafes dışında `tcpdump`; P2 listesine ekleme, kurucunun sözü), (b) bu iki bacağı N2'nin kesin dur kapsamından çıkarıp risk kararına almak (plan değişikliği), ya da (c) H2 bu yüzden "kanıtsız" kalır.
2. **`localhost:<port>` sözdizimi `[V]`.** Olumlu kontrol kuralının kaynak biçimi `sbx` belgesinde örnekli değil; `GeciciIzin` aşaması komutu çalıştırmadan önce yalnız kurucunun onayını ister. Biçim kurulan sürümde tutmazsa olumlu kontrol yapılamaz ve Windows bacağı B adayı kalır (H1 o bacakta geçemez).
