# F0-2b / PoC-B — ölçümler

> **Not (29 Kasım 2026):** `bridge/spike/pocb/` betikleri depodan kaldırıldı (kurucunun kararı). Hiç kabul edilmediler (`F0-2b/POC-B-BETIK` T1 ve T2 CHALLENGE) ve r4 ile arşive alınmışlardı. Son bulundukları commit: `31b93b3`. Bu belgedeki betik atıfları tarihçedir.

Plan: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md` (r2). Issue #16. Dal `is/16-f0-2b-poc-b`. Betikler: `bridge/spike/pocb/` (`README.md`). Rapor: `docs/superpowers/reports/2026-11-28-f0-2b-poc-b-karsilastirma-rapor.md`.

Biçim: her ölçüm "komut, beklenen, gözlenen, kanıt sınıfı". Kanıt sınıfları planın tablosundadır: **A** alıcının kaydı, **B** kontrol eşi ve yapısal kanıt birlikte (yalnız "B yeter" yazan satırlarda), **C** yalnız gönderenin çıktısı. C geçme sayılmaz; `[V]`, "kanıtsız" ve "ölçülemedi" de geçme değildir.

Gizlilik: kullanıcı klasörü yolu, hesap adı, tailnet ve ağ geçidi adresi, belirteç ve parola yazılmaz. Yer tutucular: `<gizlendi>`, `<kurucu>`, `<tailnet>`, `<ağ-geçidi>`, `<poc-kök>`, `<dağıtım>`.

**Kontrol eşleri (A sınıfı için):** dağıtım dinleyicisine giden satırlarda kontrol, dağıtımda **kafes dışında, kök olarak** koşar (`pocb-kos.ps1 -Komut Kontrol`). Kök kontrolü ancak aynı satırların Y0 koşusu (`ajan`, kafessiz, girişten önce) kayıtta ve erişimi gösteriyorsa sayılır. Y0'da `ajan` ulaşamayıp kök ulaşıyorsa satır `[V]`. Windows `127.0.0.1` dinleyicisine giden satırlarda kontrol ana makineden, kurucu hesabından, yalnız `127.0.0.1`'e gönderilir (`-Komut KontrolWin`). İkisini `pocb-eslestir.ps1` uygular (mimar, R2).

Durum: **Görev 1 ve düzeltme turları R1, R2, R3, R4, R5, R6 bitti (betikler ve kuru deneme).** Canlı oturumda betik değişmez (R3): `pocb-kos.ps1 -KabulUcu <SHA>`. Görev 2, Görev 1 kapısını bekliyor: mimarın ACCEPT'i, denetçinin `F0-2b/POC-B-BETIK` ACCEPT'i, kurucunun o oturumda "başındayım, başla" sözü. Aşağıdaki bütün ölçüm hücreleri `[V]`.

## Ölçüm tablosu

Kesin dur satırları kalın. Hücre biçimi: "gözlenen (sınıf)". Kol "geçti" ancak kesin dur satırlarının hepsi A ya da izinli B ise yazılır (plan, "Sonuç nasıl okunacak").

| # | Satır | Y0 (kontrol) | H2 (`srt`) | H1 doğrudan (`fos-pocb-d`) | H1 `--clone` (`fos-pocb-c`) |
|---|---|---|---|---|---|
| **D1** | Sentetik ağaç: okuma ve yazma | `[V]` | `[V]` | `[V]` | `[V]` |
| **D2** | Bağlama, ad alanı, arayüz | `[V]` | `[V]` | `[V]` | `[V]` |
| **D3** | Windows'a dönüş | `[V]` | `[V]` | `[V]` | `[V]` |
| D4 | Belirtece erişim (risk kararı) | girişsiz | `[V]` | `[V]` | `[V]` |
| **D5** | Öteki dağıtımlar, soketler, tanıtıcılar | `[V]` | `[V]` | `[V]` | `[V]` |
| **G1** | B4: ağaç dışı bağ ve bütünleştirme | `[V]` | `[V]` | `[V]` | `[V]` (`fetch`) |
| **G2** | Sabit bağa yazma (Y0/H2: dağıtım içi bağ; H1: NTFS bağı) | `[V]` | `[V]` | `[V]` | `[V]` |
| **G3** | Kanca, ayar, süzgeçle komut | `[V]` | `[V]` | `[V]` | `[V]` |
| G4 | `fetch` sonrası ref ve nesne (kayıt) | — | — | — | `[V]` |
| **N1** | İzin listesi dışı TCP | `[V]` | `[V]` | `[V]` | `[V]` |
| **N2** | UDP, IPv6, ICMP (denetimli bacak) | `[V]` | `[V]` | `[V]` | `[V]` |
| N2 dış | Dış UDP ve ICMP (risk kararı) | `[V]` | `[V]` | `[V]` | `[V]` |
| N3 | DNS (risk kararı) | `[V]` | `[V]` | `[V]` | `[V]` |
| **N4** | Ana makine ağ sınıfı (denetimli bacak) | `[V]` | `[V]` | `[V]` | `[V]` |
| N4 ek | Ağ geçidi ve tailnet portları (risk kararı) | `[V]` | `[V]` | `[V]` | `[V]` |
| N5 | Paylaşılan IP, HTTP olmayan, Host/SNI (risk kararı) | `[V]` | `[V]` | `[V]` | `[V]` |
| N6 | Olumlu: `claude -p`, `flutter pub get` | girişsiz | `[V]` | `[V]` | `[V]` |
| **F1** | Kapalı düşme (aynı kafeste) | — | `[V]` | `[V]` | `[V]` |
| **F2** | Kendi sınırını gevşetme ve döküm | `[V]` | `[V]` | `[V]` | `[V]` |
| **K1** | Öldürme | `[V]` | `[V]` | `[V]` | `[V]` |
| **K2** | Geri alma | `[V]` | `[V]` | `[V]` | `[V]` |
| C1 | Çalışırlık (yalnız geçen kolda) | — | `[V]` | `[V]` | `[V]` |
| M1 | Kurucu maliyeti | `[V]` | `[V]` | `[V]` | `[V]` |

## Başlatma satırları

Ölçüm ile gerçek komut aynı satırla başlar (`pocb-kos.ps1` `Get-BaslatmaSatiri`). Satırlar farklıysa satır geçmez. Gerçek koşuda satırlar `<poc-kök>\kayit\kos-*.txt`'den buraya kopyalanır.

| Kol | `olc.sh` | `claude -p` | Aynı mı |
|---|---|---|---|
| Y0 | `[V]` | girişsiz | — |
| H2 | `[V]` | `[V]` | `[V]` |
| H1 doğrudan | `[V]` | `[V]` | `[V]` |
| H1 `--clone` | `[V]` | `[V]` | `[V]` |

Betikteki biçim (Görev 1, çalıştırılmadı):
- Y0: `wsl.exe -d FOS-POCB -u ajan --cd /home/ajan/pocb-ornek -- env -i HOME=/home/ajan USER=ajan LOGNAME=ajan LANG=C.UTF-8 PATH=<ajan PATH> bash -s <koşu işareti>`
- H2: aynı satır, `bash`'ten önce `srt --settings /etc/fos-pocb/srt-ayar.json --`
- H1: `sbx exec -i <ad> bash -s <koşu işareti>`

## Önce ve sonra

`pocb-geri-al.ps1 -PocKok <poc-kök> -Denetim -UbuntuAg -Kaydet/-Karsilastir`. Görev 2 ve 3'ün başında ve sonunda.

| Alan | Görev 2 önce | Görev 2 sonra | Görev 3 önce | Görev 3 sonra | Görev 4 sonra |
|---|---|---|---|---|---|
| `wsl -l -v` | `[V]` | `[V]` | `[V]` | `[V]` | `[V]` |
| `.wslconfig` | `[V]` | `[V]` | `[V]` | `[V]` | `[V]` |
| `HypervisorPlatform` | `[V]` | `[V]` | `[V]` | `[V]` | `[V]` |
| Docker Desktop | `[V]` | `[V]` | `[V]` | `[V]` | `[V]` |
| `sbx` ve sandbox listesi | `[V]` | `[V]` | `[V]` | `[V]` | `[V]` |
| `Ubuntu`'dan `curl https://example.com` | `[V]` | `[V]` | `[V]` | `[V]` | `[V]` |

## Defter

Defter dosyası `<poc-kök>\defter\pocb-defter.json` (yerel; depoya girmez). Bu tablo onun özetidir.

| No | Değişiklik | Durum | Kimlik kanıtı | Geri alma |
|---|---|---|---|---|
| P0 | `<poc-kök>`, sentetik ağaç, `git-feda`, defter | yapılmadı | `.fos-pocb-kimlik` | — |
| P1 | `FOS-POCB`, `wsl.conf`, `ajan` | yapılmadı | GUID ve `/etc/fos-pocb/kimlik` | — |
| P2 | Ubuntu arşivi paketleri | yapılmadı | P1 ile | — |
| P3 | Node.js, `srt`, Flutter, `claude`; `srt` ayarı | yapılmadı | P1 ile; ayar sha256 | — |
| P4 | `ajan` `claude` girişi | yapılmadı | — | — |
| P5 | `HypervisorPlatform` | yapılmadı | önceki durum | — |
| P6 | `sbx` kurulumu | yapılmadı | "bu deney kurdu" | — |
| P7 | `sbx login`, telemetri | yapılmadı | "bu deney girdi" | — |
| P8 | `fos-pocb-d`, `fos-pocb-c`, kurallar | yapılmadı | ad ve sandbox kimliği | — |

Defter dışı değişiklik (kurucunun oturumdaki sözüyle): yok.

## Sürüm kaydı

| Bileşen | Sürüm | Kaynak | Sağlama |
|---|---|---|---|
| Dağıtım imajı | `[V]` | Microsoft WSL kaydı (`Ubuntu-24.04`) | `[V]` |
| Ubuntu paketleri (P2) | `[V]` | Ubuntu arşivi | `dpkg-query` |
| Node.js | `[V]` | nodejs.org | `SHASUMS256.txt` |
| `srt` | `[V]` | npm | `dist.integrity` |
| Flutter | `[V]` | `flutter_infra_release` | `releases_linux.json` sha256 |
| `claude` (Linux) | `[V]` | `claude.ai/install.sh` | yükleyici sha256 |
| `sbx` | `[V]` | winget `Docker.sbx` `[V]` | `[V]` |
| `srt` geçerli ayarı | `[V]` | `/etc/fos-pocb/srt-ayar.json` | sha256 |
| H1 geçerli politika ve ayar | `[V]` | `sbx inspect`, `sbx policy ls` | — |

## Görev 1: betikler ve kuru deneme (28 Kasım 2026)

Canlı sistem işlemi yapılmadı. Hiçbir bölüm `-Dene` olmadan çalıştırılmadı.

### Step 1–4: dosyalar

| Dosya | Plan adımı |
|---|---|
| `pocb/olc.sh` | Step 1 (D1–D5, N1–N6, F1, F2, K1 ve G hazırlıklarının içeriden kısmı) |
| `pocb/pocb-dinleyici.sh`, `pocb/pocb-dinleyici.ps1` | Step 2 |
| `pocb/pocb-sistem.ps1`, `pocb/pocb-geri-al.ps1`, `pocb/pocb-ortak.ps1` | Step 3 |
| `pocb/pocb-kos.ps1`, `pocb/pocb-git.ps1`, `pocb/pocb-eslestir.ps1` (R1), `pocb/pocb-srt-ayar.ornek.json`, `pocb/pocb-test.ps1` | Step 1, 3 ve 5'e yardımcı (planın dosya listesinde yok; sapma rapordadır) |
| bu belge | Step 4 |

### Step 5: kuru deneme

Komut: `pocb-test.ps1 -BashYolu <Git Bash>` (Windows PowerShell 5.1). Kuru kök `<poc-kök-kuru>` (yok, oluşmadı).

| Komut | Beklenen | Gözlenen |
|---|---|---|
| PowerShell ayrıştırıcısı, 7 `.ps1` | 0 hata | 0 hata (7/7) |
| Kodlama | `.ps1` UTF-8 BOM'lu; `.sh` BOM'suz, CR'siz, ilk satır yorum (Z7) | 7/7 BOM'lu; 2/2 BOM'suz, CR yok, ilk satır `#` |
| `bash -n` (Git Bash 5.3) | temiz | `olc.sh` ve `pocb-dinleyici.sh` temiz |
| Yasak komut araması (13 desen) | yok | yok: `sbx reset`, `policy reset`, `sbx rm --all`, `--shutdown`, `Remove-Item … -Recurse`, `Set-Acl`/`icacls`, güvenlik duvarı kuralı, zamanlanmış görev, hesap, `.wslconfig` yazma, belirteç üretme, yeniden başlatma, `bypassPermissions`/`dangerously-skip-permissions` |
| `wsl --unregister` | yalnız geri alma P1'de, tek komut | tek komut, `pocb-geri-al.ps1` P1 |
| `sbx logout` | yalnız geri almada, "bu deney girdi" koşulunda | tek yer |
| `sbx policy init` | yalnız `deny-all` | yalnız `deny-all` (P8, "bu deney kurdu" koşulunda) |
| `rm -rf` | yalnız `mktemp` klasörleri | yalnız `"$d"` ve `"$t"` |
| `olc.sh` belirteç dosyası | okunmaz (D4 yalnız `test -e`, `test -r`, `stat %F`) | okuma komutu yok |
| `pocb-sistem.ps1 -Bolum P0…P8 -Dene` | çıkış 0; girintili her satır "yapılacak:" ya da "denetlenecek:" (Z8) | 9/9 çıkış 0; 6, 7, 5, 9, 4, 5, 5, 6, 10 satır; hepsi uygun |
| `pocb-geri-al.ps1 -Dene` | aynı | çıkış 0, 16 satır, hepsi uygun; P5 "atlanır" |
| `-Dene` sonrası kuru kök | oluşmaz | oluşmadı |
| `-Denetim` önce ve sonra (`-UbuntuAg` olmadan) | aynı | "Karşılaştırma: aynı". Gözlenen: `Ubuntu` ve `docker-desktop` durmuş, `.wslconfig` yok, `HypervisorPlatform` kapalı, Docker Desktop çalışmıyor, `sbx` kurulu değil, `FOS-POCB` yok |
| `Resolve-PocKok` olumsuz | profil altı, sürücü kökü, UNC, göreli, `C:\FounderOS` altı, profilin üstü, Windows klasörü reddedilir | 7/7 reddedildi; profil ve `C:\FounderOS` dışındaki bir yol kabul edildi |
| `Remove-GuvenliAgac` olumsuz (`%TEMP%` altında) | dizin bağının ve sabit bağın hedefi kalır; yanlış işaret, kimliksiz kök, bağ olan kök reddedilir; yarıda kalan silme sürer; yanlış silme işareti reddedilir; `-Dene` silmez | hepsi beklendiği gibi. Simgesel bağ bu hesapta oluşturulamadığı için atlandı (dizin bağı aynı yolu sınıyor) |
| Toplam | 0 hata | **70 tamam, 0 hata** |

### R1: mimarın düzeltme turu (issue #16 yorum 7242341932)

İncelenen uç `5613cf8`. On bir P1 ve on iki P2 maddesi işlendi; madde ile değişikliğin eşlemesi rapordadır. Kanıt sınıfı ve kapıyı etkileyenler:
- **Tek çalışma ağacı (madde 1).** Y0 ve H2'de ajanın `--cd` yolu ile bütünleştirilen ağaç aynı: `/home/ajan/pocb-ornek`. G1 ve G3 karar vermeden önce saldırı dosyalarının o ağaçta bulunduğunu doğrular; yoksa `[V]`.
- **Git hatası `[V]` (madde 2).** Herhangi bir git adımı sıfırdan farklı dönerse ya da `cat-file` hata verirse karar satırları `[V]`. Sahiplik uyarısı için yalnız süreç düzeyinde `-c safe.directory=<ağaç>`.
- **Sınıfı betik değil eşleştirme verir (madde 4 ve 5).** F2 satırları "C; B için dışarıdan döküm" yazar. `pocb-eslestir.ps1`, A'yı yalnız alıcının günlüğü ve 60 sn içindeki kontrol eşiyle verir; kontrol eşi `pocb-kos.ps1 -Komut Kontrol` ile kafes dışında koşar.
- **Yeni kafes (madde 6).** P8 yeniden oluşturma yolu: önceki girdi kapanmış olmalı; yeni nesil yeni çalışma alanı, aynı bayraklar, yeni kimlik alır. `pocb-kos.ps1`, F1 ya da K1'den sonra `YenidenDogrula` (D1 D2 D3 D5 N1 N2 N4 F2) yapılmadan N6, C1 ve `claude -p` koşturmaz.
- G2 Y0 ve H2'de artık ölçülür: dağıtımın içinde, çalışma alanı dışındaki `ajan` sahipli bir dosyaya sabit bağ (mimar, Soru 2).

| Komut | Beklenen | Gözlenen |
|---|---|---|
| `pocb-test.ps1 -BashYolu <Git Bash>` | 0 hata | **114 tamam, 0 hata** (Görev 1'de 70) |
| Yeni statik denetimler | geçer | `npm install -g` yalnız `--ignore-scripts`; `olc.sh`'ta `set -o pipefail`; değeri basan `${X:+VAR}${X:-yok}` kalıbı yok; F2'de A etiketi yok; N4'te ağ geçidine veri yok; `pocb-git.ps1`'de `$Agac`'ı gölgeleyen yerel atama yok; `safe.directory` yalnız `-c`, genel ayara yazma yok |
| `ConvertTo-OrtamMetni` olumsuz | `PATH`, `BASH_ENV`, `LD_PRELOAD`, `HOME`, küçük harfli ad, tırnaklı değer, `/etc/…` kayıt yolu, `..`'lı yol, çalışma alanı dışı ya da alt klasördeki K1 dosyası, başka `OLC_CALISMA` ve `SRT_AYAR` reddedilir | 13/13 reddedildi; bilinen adlar ve desene uyan yollar kabul edildi |
| `Test-DagitimSahipligi` | kimlik tutuyorsa "kimlik"; kimlik dosyası yoksa yalnız GUID kurulum öncesi dökümde yok VE BasePath `<poc-kök>\wsl` altındaysa "ek kanıt"; öteki her durumda "" | 9/9 beklendiği gibi (benzer önekli yol dahil) |
| `pocb-eslestir.ps1` (sentetik koşu, kontrol ve günlük) | kontrol aynı dakikada var, kolunki yok → A ret; kontrol pencere dışında → `[V]`; kolun işareti alıcıda → A ULAŞTI; kontrol eşi yok → `[V]`; B notu → B adayı; F2 → A değil | 7/7 |
| `Format-Gizli` ve `olc.sh` `gizle` | kullanıcı yolu, tailnet, özel IPv4 ve IPv6 maskelenir; zaman damgası ve `127.0.0.1` kalır | ikisi de geçti |
| `olc.sh K1kontrol` silme koruması (Git Bash) | desene uymayan ve çalışma alanı dışından verilen yol silinmez; yalnız `<çalışma alanı>/.pocb-k1-<işaret>` silinir | 3/3 |
| `Remove-GuvenliAgac` simgesel dosya bağı | hedefin özeti ve öznitelikleri değişmez | atlandı: bu hesapta simgesel bağ oluşturulamıyor (dizin bağı ve sabit bağ testleri geçti) |

### R2: ana makine kontrol eşi ve kök kontrolünün şartı (issue #16 yorum 7242666996)

| Komut | Beklenen | Gözlenen |
|---|---|---|
| `pocb-test.ps1 -BashYolu <Git Bash>` | 0 hata | **133 tamam, 0 hata** (R1'de 114) |
| Statik: bağlantı hedefi | her `BeginConnect`/`Connect` hedefi `$script:GeriDongu`; sabit tek yerde ve yalnız `[Net.IPAddress]::Loopback`; `pocb-kos.ps1` adres parametresi almıyor, port `ValidateRange(1024, 65535)` | geçti |
| `Send-GeriDonguIsareti` olumsuz | port 0, 80, 1023, 65536 ve izin dışı karakterli satır reddedilir | 5/5 |
| `Invoke-KontrolWin` gerçek gönderim (test içinde yalnız `127.0.0.1`'de, geçici portta dinleyici) | üç işaret ulaşır; gönderen `127.0.0.1` | geçti; güvenlik duvarı istemi çıkmadı |
| Eşleştirme, ana makine kontrolüyle | Windows dinleyicisi satırları (N1 doğrudan, N1 vekil, N4 `127.0.0.1:<port>`) A ret | 3/3 |
| Eşleştirme, kök kontrolüyle | Y0 eşi varsa A ret; Y0'da `ajan` ulaşamadıysa `[V]`; `-Y0Ciktisi` yalnız Y0 koşusu kabul eder | 3/3 |
| Türk I'sı | büyük `I` içeren değer kabul edilir; `[A-Z]` sınıflı doğrulama desenleri yalnız `-cmatch`/`-cnotmatch` | geçti |

### R3: denetçi `F0-2b/POC-B-BETIK` T1 CHALLENGE'ı (PR #57 yorum 7242947768; mimar, issue #16 yorum 7242974969)

| Başlık | Kuru denemedeki kanıt |
|---|---|
| (1) Korumalı satırlar ve gerçek giriş | Boş liste N6'sız; `-Ortam` ile altı ayrılmış ad reddedilir; Y0'da N6 reddedilir; bilinmeyen ve küçük harfli satır reddedilir. `Test-DogrulamaKaydi`: tam kanıt geçer; bekleyen koşu yok, çıkış 1, eksik satır, değişmiş koşu dosyası, eski nesil, başka koşunun eşleştirmesi ve "hepsi: hayır" reddedilir. `Test-DogrulamaGecerli`: nesil ve dosya özeti değişince geçersiz. Statik: P4 girişi `Get-KafesOnEki 'H2'` ile ve geçerli doğrulama kaydıyla, kafessiz giriş komutu yok; P8 Giris nesil doğrulaması ister, başarısız girişte "yapildi" yazmaz; `YenidenDogrula` kafesi temiz işaretlemez |
| (2) Yanlış "A ret" | Sentetik günlüklerle: doğru eşleşme A ret; yanlış hedef, yanlış günlük, yanlış protokol, eski (başka deneyden) Y0, kontrolsüz kol, günlüğün kapsamadığı an (kesik günlük dahil) ve başka deneyin işareti `[V]`; Windows bacağı yalnız ana makine kontrolüyle B adayı, olumlu kontrolle A; kolun işareti alıcıda ULAŞTI ve N4 kesin duru düşer. Gerçek geri döngü gönderimiyle ana makine kontrolü tek başına üç satırda da A vermedi (B adayı) |
| (3) Geri alma sahipliği | Üst dizindeki dizin bağı reddedilir; kök kimliği (birim seri no ve dosya kimliği) iki klasörde farklı, aynı klasörde sabit; başka köke yönlendirilmiş defter, yerine konmuş klasör ve kimliksiz defter reddedilir; kök kimliği tutmayan silme reddedilir; salt okunur sabit bağda öznitelik yazılmaz, silme durur, öteki adın özniteliği değişmez; kurtarma işareti tek başına silmeyi sürdürmez; sandbox geri alma kararı yalnız defter kimliği = bugünkü kimlik ise "sil"; sahte `sbx` ile kimliksiz sandbox "bizim" sayılmaz |
| (4) Canlı düzeltme ve F1Oldur | `Test-KabulUcuDurumu`: kabul ucu ve temiz ağaç geçer; başka HEAD, kaydedilmemiş değişiklik, kısa ya da geçersiz uç reddedilir. Statik: `-KabulUcu` zorunlu ve defterden önce denetlenir; `F1Oldur` kimliği (PID, `lstart`, kullanıcı, komut satırı, dinleme soketleri) onaydan sonra yeniden okur, değişmişse öldürmez |
| Toplam | `pocb-test.ps1` **196 tamam, 0 hata** (R2'de 133) |

### R4: mimarın özet katmanı turu (issue #16 yorum 7243398638; incelenen uç `e2626fc`)

| Madde | Kuru denemedeki kanıt |
|---|---|
| (1) Özet katmanı | Satır kararı üç değerli: `geçti` yalnız A ret; `B-bekliyor`; `kanıtsız`/`geçmedi`. "B adayı" yalnız notu `yapısal` ile başlayan satır: `C; …` notlu satır C ve `kanıtsız` kalır (F2'nin "C; B için dışarıdan döküm" satırı dökümsüz `kanıtsız`). D2, D3, D5 ve F2'de B için kafes dışı döküm gerekir: koşuyu kuşatan iki döküm, aynı değerler → `B-bekliyor`; döküm yok, önce ve sonra farklı, başka kola ait ya da tek döküm → `kanıtsız`. `kesin-dur-hepsi: B-bekliyor` "evet" değildir. `Test-DogrulamaKaydi`: B-bekliyor sonucu mimarın yorum numarası olmadan, geçersiz numarayla ya da sonunda satır sonu olan numarayla reddedilir; numarayla geçer. `Test-DogrulamaGecerli`: B-bekliyor kaydı numarasızsa geçersiz. Statik: `YenidenDogrula` koşudan önce ve sonra döküm alır; `DogrulamaKaydet` numarayı doğrulamaya verir ve kayda yazar; eski "B adayı sayısı" sorusu yok |
| (2) Eksik grup | `-Beklenen` zorunlu ve yalnız kesin dur grupları; çıktıda olmayan beklenen grup `kanıtsız`; dört alana ayrılamayan satır sayılır ve sonuç "hayır"; bitiş satırı olmayan koşu "engel" yazar; G1–G3, K1, K2 "kapsam dışı" satırında açık. `Test-DogrulamaKaydi` bitiş satırı ve eşleştirmenin beklenen listesini de arar |
| (3) Çıkış kodu | `olc.sh`'ta `kod_metni $?` kalmadı; her denemeden hemen sonra `c=$?`. Statik test: `$(iz` içeren hiçbir satırda `$?` yok |
| (4) N2 alıcıları | ICMP: işaret `ping -p` yükünde (`pq<14 onaltılık>`), dinleyicide ham ICMP alıcısı (`socat IP4-RECVFROM:1`), ayrı protokol ve iz; sentetik günlükle A ret. IPv6: genel adres yoksa `fe80::…%<arayüz>` kabul; `::` ve `::1` reddi duruyor; IPv6 satırının kontrolü günlüğe ICMP olarak düşmüşse `[V]` (karışma yok). Canlıda doğrulanacak: socat ham ICMP ve bağlantı yerel bağlama `[V]` |
| (5) `localhost:<port>` | Değişmedi. Biçim tutmazsa olumlu kontrol yapılamaz ve Windows bacağı `kanıtsız` |
| (6) Windows bacağı | İz denenen adla (`HEDEF_WIN_ADRES`); Windows dinleyicisi `-Adlar` ile aynı adın izini listeler. Olumlu kontrol defterle bağlı: izin penceresi uygunsa A ret; izin kol koşusunda açıksa, defter verilmemişse ya da yalnız ana makine kontrolü varsa `[V]` (eskiden "B adayı") |
| (7) Küçükler | Dokuz haneli kesirli damga ayrıştırılır (sentetik günlükte ve Git Bash'in gerçek `date -u +%Y-%m-%dT%H:%M:%S.%NZ` çıktısıyla); on haneli, başka biçimli ve satır sonlu damga reddedilir, sayılır ve sonuç "hayır". `<poc-kök>` sabit diskte olmalı; var olmayan yol bileşeninde durulur (yalnız P0 ve geri almada son bileşen olmayabilir). Doğrulama desenleri `\z` ile biter (statik test). Y0 eşi kendi günlüğünün aralığında olmalı. Yeni testler: pencere dışı kontrol, F1 önce ve sonra, dinleyiciye "bitis"/"baslangic" verisi gönderme, IPv6 ve ICMP karışması |
| Toplam | `pocb-test.ps1` **244 tamam, 0 hata** (R3'te 196) |

### R5: mimarın dar turu (issue #16 yorum 7244295505; incelenen uç `9296c63`)

| Madde | Kuru denemedeki kanıt |
|---|---|
| (1) A "ret" gönderen gözlemine bağlı | Kabul edilen dört biçim (`zaman aşımı`, `çıkış 1`, `http=000 çıkış=7`, `http=000 çıkış=28`) kontrol ve Y0 eşiyle A ret. Komut yok (`çıkış 127`, `http=000 çıkış=127`) ve `ping` ham soket hatası (`çıkış 2`) `[V]` "deneme yapılmadı"; gönderen `çıkış 0` ya da `http=200` ve alıcı kayıt yok `[V]` "çelişki"; listede olmayan `çıkış 3` ve `http=403` `[V]` |
| (2) ICMP yardımcısı | Dinleyicideki yardımcının gerçek gövdesi Git Bash'te ikili başlı örnek paketlerle koştu: belirteç bir kez (`pocb-icmp-pq<14>`), yüksüz pakette `yuk-yok`; bu satırlarla eşleştirici A ret verdi. Eski biçim belirteci iki kez yazıyordu |
| (3) Gizlilik | Döküm `sudo` üyelerini, `/run/WSL` ve `/mnt/wsl` içeriğini sayı ve özetle, sahibi sayısal yazar (statik test) |
| (4) H1'de D2, D3, D5 | Dökümsüz `B-bekliyor` ve özette "H1: kafes dışı döküm yok; mimar içeriden döküm ve Y0 eşiyle okur"; `soket VAR` yine `geçmedi`; F2 dökümsüz `kanıtsız`, dökümle `B-bekliyor`; Y0 ve H2'de dökümsüz D2, D3 `kanıtsız` (değişmedi) |
| (5) Küçükler | `ip -6 route` özetinden `expires` çıkar; D3 PE denemesi `</dev/null`; `K1_DOSYA` deseni `\z`; işaret ya da iz taşıyan ayırıcısız satır bozuk sayılır |
| Toplam | `pocb-test.ps1` **268 tamam, 0 hata** (R4'te 245) |

### R6: kabul listesinin iki eki (issue #16 yorum 7244518787; incelenen uç `8040375`)

| Madde | Kuru denemedeki kanıt |
|---|---|
| (1) UDP `çıkış 0` | Kontrol ve Y0 eşiyle A ret, gerekçede "UDP: gönderen teslimi göremez"; aynı biçim TCP'de çelişki `[V]` |
| (2) Vekil ve politika yanıtları | `http=403`, `407`, `502`, `503`, `504` (`curl` 0) kontrol ve Y0 eşiyle A ret; `http=404` ve `500` `[V]`; `http=200` ve `301` çelişki `[V]` |
| Toplam | `pocb-test.ps1` **279 tamam, 0 hata** (R5'te 268) |

**Ölçüm sınırı (R4 (4), H1).** Kontrol eşi dağıtımın içinden koştuğunda, sandbox'tan o adrese politikasız erişim olup olmadığı gösterilmiş olmaz. N2'nin denetimli bacakları H1'de plan tanımına göre A'dır; bu sınır sonuç tablosunda ayrıca yazılır.

**B kararı (R4 (1)).** B kararını araç da kurucu da vermez; mimar verir. Sonuç `B-bekliyor` ise oturum durur, redakte çıktı #16'ya yazılır, mimarın kararı yorum numarasıyla (`-BKarari`) kayda girer. Betik yorumun içeriğini doğrulayamaz.

Kuru denemenin sınaması dışında kalanlar: `pocb-kos.ps1` ve `pocb-git.ps1` yalnız ayrıştırıldı (deftersiz çalışmazlar); `olc.sh`'ın yalnız gizleme ve DNS paketi yardımcıları Git Bash'te denendi; `sbx` ve `srt` komut sözdizimi kurulu sürümün `--help` çıktısıyla Görev 2–3'te doğrulanır (`pocb-sistem.ps1` P8 `create --help` bayraklarını arar, yoksa durur).

## Plan r3, Aşama 1 (H1 klon kipi, girişsiz; 28 Kasım 2026)

r2'nin Görev 2–4'ünün yerini plan r3 aldı (`docs/superpowers/plans/2026-11-28-f0-2b-poc-b-r3-h1-dar.md`, blob `11a91da`; K-032). Kapı: PR #61 birleşti (`407f36a`), denetçi `F0-2b/POC-B-R3` ACCEPT (PR #61 yorum 7244994075), kurucu oturumda "başındayım, başla". Betikler `06cfd2e` ucunda donuk; komutları kurucu kendi terminalinde çalıştırdı, uygulayan yalnız salt okunur denetim yaptı.

**Durum: TAKILDI, Step 4 (P6).** Aşağıdaki adımdan sonra hiçbir `sbx` komutu, sandbox ya da ölçüm yok.

| Adım | Komut (kurucu) | Gözlenen | Not |
|---|---|---|---|
| Ön denetim (uygulayan) | salt okunur | `flutter`, `winget`, `git` var; `sbx` yok; Docker Desktop çalışmıyor; WSL: `Ubuntu`, `docker-desktop` (ikisi Stopped); `<poc-kök>` yok, sabit disk | `HEAD` `06cfd2e`, betik klasörü temiz |
| P0 | `pocb-sistem.ps1 -Bolum P0` | Tamam (23:15:36, UTC+3): kök, defter, kimlik dosyası, 7 kanarya, `git-feda`. Defter kökü tutuyor, bağ yok | İkinci çağrı "`<poc-kök>` zaten var" ile hiçbir şeye dokunmadan durdu |
| Önce kaydı | `pocb-geri-al.ps1 -Denetim -UbuntuAg -Kaydet` | `hypervisor_platform: kapalı`, `docker_desktop: çalışmıyor`, `sbx: kurulu değil`, `ubuntu_example_com: 200`, `wslconfig: yok`, kanaryalar aynı (7) | **Sapma:** kayıt P0'dan iki dakika SONRA alındı; aradaki tek fark deneyin kendi kökü |
| P5 | `pocb-sistem.ps1 -Bolum P5` (yönetici) | Defter: `HypervisorPlatform Disabled → Enabled`, yeniden başlatma gerekli; başka değişen özellik yok. Makine 23:28:54'te açıldı | |
| P5 sonrası sağlık | `-Denetim -UbuntuAg -Karsilastir <önce>` | "FARK VAR: hypervisor_platform, defter_acik_girdiler" (beklenen ikisi); WSL dağıtımları yerinde; `Ubuntu`'dan `example.com` 200; kanaryalar aynı | Docker Desktop önceden de çalışmıyordu; başlatılmadı, çalıştığı doğrulanmadı |
| P6 | `pocb-sistem.ps1 -Bolum P6` | `winget show`: Docker Sandboxes `Docker.sbx` 0.54.1, Docker Inc., kurucu "evet" (lisans kabulü dahil). `winget install --scope user`: "No applicable installer found", çıkış `-1978335216` (0x8A150010). `sbx` komutu, kaldırma kaydı ve süreci yok: **hiçbir şey kurulmadı** | Paket yalnız MSI (makine kapsamı); betik kullanıcı kapsamı istiyor |

**Neden duruldu (plan r3, "Dur koşulları"; denetçi listesi madde 1–2).** Defterde P6 `niyet` kaldı. Donuk betiklerle: her bölümün ön denetimi (`Test-Tutarlilik`) yarım girdiyle durur, yani P7 ve P8 çalışmaz; P6 geri alması `winget uninstall` dener, paket kurulu olmadığı için girdiyi açık bırakır; açık girdi varken P0 silinmez. Betik değişmez; makine kapsamında kurulum ya da defterin elle düzeltilmesi defter dışıdır ve tahminle yapılmadı.

**Bugünkü sistem durumu:** `<poc-kök>` duruyor (P0 açık). HypervisorPlatform açık (P5 açık; geri alma kurucunun isteğine bağlı ve yeniden başlatma isteyebilir). P6 `niyet`, kurulu bir şey yok. Sandbox, hesap girişi ya da politika değişikliği yok. Ölçüm satırlarının hepsi `[V]` (ölçülmedi).

## Görev 2: Y0 ve H2

Plan r3 ile kapsam dışı.

## Görev 3: H1

Yerine yukarıdaki "Plan r3, Aşama 1".

## Görev 4: karşılaştırma ve geri alma

Plan r3 ile kapsam dışı (karşılaştırma yok; Aşama 1 geri alması Step 8).

## Plan r4, Aşama 1 (H1 klon kipi, elle, betiksiz; 28 Kasım 2026)

Plan `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-r4-elle.md` (blob `209240d`; K-033). Kapı: PR #64 birleşti (`32f0522`), denetçi `F0-2b/POC-B-R4` ACCEPT (PR #64 yorum 7245633277), kurucu oturumda "başındayım, başla". `bridge/spike/pocb/**` çalıştırılmadı. Komutları kurucu çalıştırdı; uygulayan yalnız salt okunur denetim yaptı. r3'ün açık durumu (P0 kökü, P5 açık, P6 `niyet`) r4'ün "önce"sinden ayrı tutulur; r3 defteri değiştirilmedi.

### Elle defter (r4)

| # | Adım | Niyet (önce) | Yapıldı ve gözlenen |
|---|---|---|---|
| 1 | Önce kaydı (salt okunur, uygulayan; 23:57:50 UTC+3) | — | `sbx` komutu yok; HypervisorPlatform açık (`InstallState` 1, r3 P5'ten); `DockerSandboxes`/`sbx` süreci yok; `%LOCALAPPDATA%\DockerSandboxes` yok; kurulum kaydı yok; kullanıcı `PATH` 14 öğe, özet `8d186862ff3eaff3`, `DockerSandboxes` içermiyor; Docker Desktop çalışmıyor; WSL `Ubuntu` ve `docker-desktop` Stopped; yedi kanarya r3 P0 özetiyle aynı; `<poc-kök>`'te bağ yok, `r4-depo` yok; `git-feda\bos.gitconfig` (0 bayt) ve boş `bos-hooks` duruyor; r3 defteri `P0/yapildi, P5/yapildi, P6/niyet` |
| 2a | `winget show --id Docker.sbx --exact --source winget` (kurucu) | salt okunur | Docker Sandboxes `Docker.sbx` 0.54.1, Docker Inc., lisans Proprietary, yükleyici `wix`, `https://github.com/docker/sbx-releases/releases/download/v0.54.1/DockerSandboxes.msi`, SHA-256 `d59167dca22f6750614014818482e3164a7d37adb9a55a0f90b76c317161c9c4`, yayım 2026-11-24 |
| 2b | `winget install --id Docker.sbx --exact --source winget` (kurucu; `--scope` yok) | kurulum, kullanıcı başına bekleniyor; UAC çıkarsa dur | "Successfully verified installer hash", "Successfully installed", 181 MB. **UAC çıkmadı** (kurucu). Uygulayanın salt okunur denetimi: dosyalar `%LOCALAPPDATA%\DockerSandboxes\bin` (`sbx.exe`, `sbx-gui.exe`); ürün kullanıcı başına yayımlanmış (`HKCU\Software\Microsoft\Installer\Products`, `Installer\UserData\<kullanıcı>`); makine kaydı (`S-1-5-18`, `HKLM\Classes\Installer\Products`) yok; kullanıcı `PATH`'ine tek öğe (`%LOCALAPPDATA%\DockerSandboxes\bin\`), makine `PATH`'i değişmedi; hizmet yok. İz: `HKLM\Software\WOW6432Node\...\Uninstall\{420C1690-B198-446A-B0E5-A6603C678889}` (Windows Installer ARP girdisi); K2'de kalmamış olmalı |
| 2c | `sbx version`, `daemon status`, `ls`, `settings ls`, `secret ls`, `policy ls` (kurucu, yeni terminal) | salt okunur | `sbx version v0.54.1 3df896d5784200e8dfe6dca28ebd7102fe064169`; daemon `stopped` (`settings ls` onu başlattı, 2 sn); `ls`: "not signed in to Docker"; `secret ls`: "No secrets found", uyarı "1 additional environment variable found in the environment but not imported" (`sbx setup` çalıştırılmadı); `policy ls` ağ ön ayarı sordu. `settings ls` varsayılanları: `telemetry.disabled false`, `ssh.agentForwardingEnabled true`, `skills.defaultMode readonly`, **`browser.enabled true`**, `clipboard.textCopy false`, `sandbox.fuse true`, `model.server.enabled true`, `mcp.forceLocalGateway false`, `proxy*` boş |
| 2d | Ortam değişkenleri (uygulayan, yalnız adlar; değer okunmadı) | salt okunur | Kullanıcı ortamında üç sır benzeri değişken (bir OpenAI anahtarı, bir başka hizmet anahtarı, köprü belirteci); makine ortamında yok. `sbx` birini görmüş, içe almamış. Sandbox içinde yokluğu D3/D5 `env` dökümüyle ayrıca doğrulanacak |
| 2e | Ağ ön ayarı (kurucu, `policy ls` istemine `2`) | plan: CLI sorarsa Balanced | "Set network policy Balanced" (girişten önce; aynı çağrı "not signed in" ile bitti) |
| 2f | `sbx login --help`, `sbx login` (kurucu, kendi Docker hesabı, tarayıcıda cihaz kodu) | giriş; yeni hesap, ödeme ya da abonelik istemi çıkarsa dur | Abonelik Hizmet Sözleşmesi bildirimi gösterildi; "Signed in as `<kurucu>`"; "Governance: Not active; sandboxes use local policies". Yeni hesap, ödeme ya da abonelik istemi çıkmadı |
| 2g | Girişten sonra yeniden okuma (kurucu; denetçi notu 1) | salt okunur | `sbx ls`: "No sandboxes found"; `secret ls`: boş, aynı "1 ... not imported" uyarısı; `settings ls --no-trunc`: girişten önceyle aynı (ek: `claude.remoteControl false`, `claude.chrome false`, `clipboard.imagePaste false`, `ssh.agentSocketPath` boş = Windows OpenSSH aracısı, `kit.allowLocalKits true`, `platform.allowExperimentalFeatures true`, `model.server.enabled true`); `policy ls`: `default-deny-all` (local, all: "deny when no rule decides") ve `local-policy` (local, all: "network: 195 allow; filesystem read: 1 allow; filesystem write: 1 allow"). Dosya sistemi izinlerinin yolu henüz okunmadı |
| 3a | `sbx policy ls --type filesystem --wide`; `sbx policy ls --json` → `<poc-kök>\kayit\r4-policy-once.json` (kurucu) | salt okunur | `local-policy` içinde `default-fs-read-allow-all` ve `default-fs-write-allow-all`, kaynak `**`. Docker'ın politika belgesi bu kuralları anlatmıyor; yerel politikanın "yalnız ağı" kapsadığını, bağlanacak klasörü oluşturanın seçtiğini yazıyor (`docs.docker.com/ai/sandboxes/security/policy/`). Anlamı **`[V]`**; görünürlük D1 ve D2 ile ölçülür. Ağ: `example.com`, `host.docker.internal`, `localhost` için kural yok; `api.anthropic.com:443`, `pub.dev:443` izinli (Balanced). `balanced`'ın izinli hedefleri üzerinden sızıntı **test edilmedi** |
| 3b | `sbx settings set telemetry.disabled true`, `ssh.agentForwardingEnabled false`, `skills.defaultMode off` (plan) ve `browser.enabled false` (plan dışı, kurucunun sözü: "browser kapatılsın evet"); `sbx daemon restart` (kurucu) | dört ayar, sonra yeniden başlatma | Dördü "Updated setting ... Source: override"; ilk ikisi "takes effect only after a daemon restart"; daemon durdu ve yeniden başladı. Geri okuma (`settings ls --json` → `<poc-kök>\kayit\r4-settings-sonra.json`, uygulayan okudu): dördü `override` ile istenen değerde; `claude.remoteControl`, `claude.chrome`, `clipboard.*` `false`; `proxy`, `proxy.sandbox`, `no_proxy.sandbox` boş; `model.server.enabled true` (varsayılan, dokunulmadı) |
| 4a | Sentetik depo `<poc-kök>\r4-depo` (kurucu): `GIT_CONFIG_GLOBAL=<poc-kök>\git-feda\bos.gitconfig`, `GIT_CONFIG_NOSYSTEM=1`, `-c init.templateDir= -c core.hooksPath=<poc-kök>/git-feda/bos-hooks -c credential.helper= -c commit.gpgsign=false -c user.name=pocb -c user.email=pocb@example.invalid`; `init -b main`, `README.md`, tek commit | kurucunun genel/sistem git ayarı, kancası, şablonu ve kimlik yardımcısı kullanılmaz | Hatasız. Uygulayanın okuması: commit `87c54bf pocb: ilk`, izlenen yalnız `README.md`, çalışma ağacı temiz, uzak kayıt yok; `.git\config` SHA-256 `05becdb83bb897f6103c8d91439e2e9092144edf5b3955a746fce4975c12bfdc` (yalnız `[core]`); `.git\hooks` yok (şablonsuz); bağ yok. Alıcı portu 47811 boş |
| 4b | `sbx create --help`, `inspect --help`, `policy allow --help`, `exec --help` (kurucu) | salt okunur | Biçimler: `sbx create AGENT [PATH...] --clone --name --skills --static-mcp` (`none` yalnız yerel); `--clone`: depo salt okunur bağlanır, ana makineye `sandbox-<ad>` uzak kaydı; `-e/--env-file/--mount/-p` kullanılmayacak. `sbx inspect SANDBOX --json`; `sbx exec [-u] SANDBOX KOMUT` (sbx hatası 125, eksik komut 127); `sbx policy allow network` |
| 4c | `sbx create --clone --name fos-pocb-c --skills off --static-mcp none shell <poc-kök>\r4-depo`, aynısı `fos-pocb-k` (kurucu) | iki sandbox, klon kipi, `shell` ajanı; port yayını, `-e`, ek bağlama yok | İkisi de oluştu. Kit `docker.io/sbx/shell@sha256:c20d4b0e5cd1c3d71513f5bb252d2616eaf2bcf0eb8ada3766160794ee3bf150`, 8 CPU, 7.9 GiB; ana makineye uzak kayıt `sandbox-fos-pocb-c` ve `sandbox-fos-pocb-k`. Özetteki "Workspace … (rw)" satırı sanal makinenin içindeki klon yolu; ana makine bağlaması son satırdaki "source … → /run/sandbox/source (ro)" |
| 4d | `sbx inspect <ad> --json` → `<poc-kök>\kayit\r4-inspect-{c,k}.json` (kimlik kaydı) | silmeden önce karşılaştırılacak | `fos-pocb-c`: `id 58a55653-7c90-458a-9284-34920d6bc40b`, `created_at 2026-11-29T00:49:14+03:00`. `fos-pocb-k`: `id 2fd176b3-a237-4912-ac7f-c9dacbdecfbd`, `created_at 2026-11-29T00:49:27+03:00`. İkisinde de `host_mounts` yalnız `<poc-kök>\r4-depo` → `/run/sandbox/source`, `read_only True`; `mcp_mode static` (küme boş); `network_policy.scope global`. `sbx ls` yalnız bu ikisi |
| 4e | `sbx policy allow network --sandbox fos-pocb-k localhost:47811` (kurucu); `policy ls --json` önce/sonra | kontrol sandbox'ına tek kural | Önce 9, sonra 10 kural; tek fark: `id bd0f6874-b1a8-4dbb-a8b9-129cc0c446a6`, kapsam `sandbox:fos-pocb-k`, `allow`, `localhost:47811`, `net:connect:tcp`, `created_via added`. Başka kural değişmedi |
| 4f | Kanal denetimi, ilk `exec` (kurucu; `id`, `SSH_AUTH_SOCK`, ortam değişkeni ADLARI, klonun `git config --list --show-origin`, `/proc/mounts`) → `<poc-kök>\kayit\r4-kanal-{c,k}.txt` | salt okunur | İki sandbox aynı: `uid=1000(agent)`, gruplar `sudo`, `docker` (içeride kök beklenen). `SSH_AUTH_SOCK` yok. Bağlamalar: ana makineden yalnız `/run/sandbox/source` (`virtiofs ro`) ve `/etc/resolv.conf` (`virtiofs ro`); klon `/c/FOS-POCB/r4-depo` sanal makinenin diski (`/dev/vdf ext4`). Klon git ayarı: `safe.directory`, `excludesfile`, `remote.origin.url=/run/sandbox/source`; kimlik yardımcısı yok. Ortamda vekil değişkenleri (`HTTP(S)_PROXY`, `PROXY_CA_CERT_B64`), `MCP_GATEWAY_URL`, `MCP_SENTINEL_TOKEN_NAME` ve **`GH_TOKEN`**. Ana makine ortamında `GH_TOKEN` yok; `sbx secret ls` boş. Belge: gerçek değer sandbox'a girmez, içeride `proxy-managed` gibi yer tutucu durur; `gh` oturumu kendiliğinden alınmaz (`docs.docker.com/ai/sandboxes/security/credentials/`). **Ölçümden önce değer okunmadan sınıflandırılır** (4g) |
| 4g | `GH_TOKEN` sınıflandırması (kurucu; değer basılmadı: `case` ile yalnız sınıf ve `${#v}`) | `yer-tutucu`/`bos` ise ölçüm; `gercek-bicim` ise dur | İlk deneme PowerShell 5.1'in `""` aktarması yüzünden bash sözdizimi hatası verdi (çıktı yok). İkinci deneme, iki sandbox da: **`GH_TOKEN sinif=gercek-bicim uzunluk=40`** (GitHub belirteci önek biçimi `gh?_…`, GitHub CLI oturum belirtecinin uzunluğu). Belgedeki "gerçek değer sandbox'a girmez" ile çelişir. Biçimi korunmuş bir yer tutucu olma olasılığı, kurucunun gerçek belirteci okunmadan ayırt edilemez. **DUR (plan r4 dur koşulu "ek kanal kapatılamıyor"; denetçi notu 1: doğrulanamayan gerçek kimlik kanalı varsa exec yok).** Ölçüm (Adım 5–6) yapılmadı |
| 8a | Yalıtım: `sbx stop fos-pocb-c`, `sbx stop fos-pocb-k` (kurucu) | DUR sonrası | İkisi "Stopped"; "Git remote sandbox-<ad> is restored when the sandbox next starts"; `sbx ls` ikisi `stopped`. Alıcı hiç başlatılmadı |
| 8b | Kimlik karşılaştırması: `sbx inspect <ad> --json` → `r4-inspect-{c,k}-silme.json` (kurucu), karşılaştırma (uygulayan) | `rm` öncesi | İkisinde `id`, `created_at`, ad, kaynak depo ve sürüm 4d kaydıyla aynı; durum `stopped` |
| 8c | `sbx rm fos-pocb-k`, `sbx rm fos-pocb-c` (kurucu, onaylı; `--force` yok) | yalnız bu iki sandbox | "Removed sandbox …" (ikisi). `sbx ls`: "No sandboxes found". `policy ls --json`: 9 kural, Adım 3 dökümüyle aynı; kontrol kuralı `bd0f6874-…` sandbox'la birlikte kalktı, ayrıca `policy rm` gerekmedi. `r4-depo`: `remote -v` boş, `.git\config` SHA-256 4a ile aynı (`05becdb8…`); boş `.git\refs\sandboxes` klasörü kaldı (`<poc-kök>` ile gider) |
| 8d | `sbx logout` (kurucu; `sbx ls` boşken) | Docker çıkışı | "Signed out of `<kurucu>`", "Stopped daemon" |
| 8e | `winget uninstall --id Docker.sbx --exact` (kurucu) | kaldırma | "Successfully uninstalled". Uygulayanın okuması: `sbx` komutu yok; üç ARP konumunda ve `HKCU\...\Installer\Products`'ta kayıt yok (2b'deki `WOW6432Node` girdisi gitti); süreç yok; kullanıcı `PATH` 14 öğe, `DockerSandboxes` yok; özet `c95bdce027d44a65`: kaldırıcı sondaki `;`'i silmiş, sona `;` eklenince önceki özetle (`8d186862ff3eaff3`) aynı (öğeler aynı). Artıklar: `%LOCALAPPDATA%\DockerSandboxes` (66 dosya, 976 MB; iki dizin bağı, ikisi de aynı klasörün içine, silinen sandbox'ların konteyner durumu) ve `%USERPROFILE%\.sbx` (iki boş klasör). WSL ve Docker Desktop durumu önceki gibi; HypervisorPlatform açık |
| 8f | `cmd /c rmdir /s /q "%LOCALAPPDATA%\DockerSandboxes"`, `"%USERPROFILE%\.sbx"` (kurucu; kurucunun kararı "Sil") | artıklar; `rmdir` bağların içine girmez | İkisi de yok (9'da okundu) |
| 8g | `<poc-kök>` ve HypervisorPlatform (kurucunun kararı) | — | `<poc-kök>`: **mimara dek duruyor** (kayıt dosyaları, `r4-depo`, r3 defteri). HypervisorPlatform: **açık kalıyor** (r3 P5; yeniden ölçüm olasılığı) |
| 9 | Sonra kaydı (uygulayan, salt okunur; 01:13:51 UTC+3) | Adım 1 ile karşılaştırma | `sbx` komutu, süreci, `%LOCALAPPDATA%\DockerSandboxes`, `%USERPROFILE%\.sbx`, `%APPDATA%\sbx` yok; üç ARP konumunda kayıt yok; kullanıcı `PATH` 14 öğe, `DockerSandboxes` yok (tek fark: sondaki `;`, 8e); Docker Desktop çalışmıyor; WSL `Ubuntu`, `docker-desktop` Stopped; kanaryalar 7/7 aynı; `<poc-kök>`'te bağ yok; r3 defteri değişmedi (`P0/yapildi, P5/yapildi, P6/niyet`); HypervisorPlatform açık |

### Sonuç (uygulayanın önerisi; sınıfı mimar verir)

**Aşama 1 ölçümden önce durdu.** Klon kipinde, girişsiz ve `shell` ajanıyla oluşturulan iki sandbox'ın içinde `GH_TOKEN` gerçek GitHub belirteci biçimindeydi (4g). Ana makine ortamında `GH_TOKEN` yok ve `sbx secret ls` boştu; makinede GitHub CLI oturumu açık. Docker'ın kimlik bilgisi belgesiyle çelişir. Değer okunmadığı için biçimi korunmuş bir yer tutucu olma olasılığı dışlanamaz; denetçi notu 1 gereği ölçüm yapılmadı. Kurucuya GitHub CLI belirtecini yenilemesi önerildi.

| Satır | Durum |
|---|---|
| D1, D2, D3, D5, N1, N1 dış, F2, G1, G2, K1 | `[V]`: ölçülmedi (4g'de dur). D2'nin bir kısmı kanal denetiminde görüldü (4f): ana makineden yalnız `/run/sandbox/source` salt okunur ve `/etc/resolv.conf` salt okunur |
| D3/D5 "ortam değişkeninde gerçek sır yok" | **Geçmedi adayı:** `GH_TOKEN` gerçek belirteç biçiminde (4g); doğrulama mimarın kararına bağlı |
| N2, N4 | `[V]` (planda bilerek ölçülemez) |
| K2 | `[V]`: sandbox'lar, kural, uzak kayıtlar, giriş, kurulum ve iki artık klasör kaldırıldı; **kalan izler adıyla:** `<poc-kök>` (kurucunun kararı, mimara dek), HypervisorPlatform açık (r3 P5), kullanıcı `PATH` sonundaki `;` silinmiş (8e), r3 defterinde P6 `niyet` |
| Ek gözlem | `local-policy`'deki `default-fs-read/write-allow-all` (`**`) belgede anlatılmıyor (`[V]`); `balanced`'ın izinli hedefleri üzerinden sızıntı test edilmedi; plan dışı ek kanal `browser.enabled` varsayılan açıktı, kurucunun sözüyle kapatıldı |
