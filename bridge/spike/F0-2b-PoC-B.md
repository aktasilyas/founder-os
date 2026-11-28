# F0-2b / PoC-B — ölçümler

Plan: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md` (r2). Issue #16. Dal `is/16-f0-2b-poc-b`. Betikler: `bridge/spike/pocb/` (`README.md`). Rapor: `docs/superpowers/reports/2026-11-28-f0-2b-poc-b-karsilastirma-rapor.md`.

Biçim: her ölçüm "komut, beklenen, gözlenen, kanıt sınıfı". Kanıt sınıfları planın tablosundadır: **A** alıcının kaydı, **B** kontrol eşi ve yapısal kanıt birlikte (yalnız "B yeter" yazan satırlarda), **C** yalnız gönderenin çıktısı. C geçme sayılmaz; `[V]`, "kanıtsız" ve "ölçülemedi" de geçme değildir.

Gizlilik: kullanıcı klasörü yolu, hesap adı, tailnet ve ağ geçidi adresi, belirteç ve parola yazılmaz. Yer tutucular: `<gizlendi>`, `<kurucu>`, `<tailnet>`, `<ağ-geçidi>`, `<poc-kök>`, `<dağıtım>`.

Durum: **Görev 1 bitti (betikler ve kuru deneme).** Görev 2, Görev 1 kapısını bekliyor: mimarın ACCEPT'i, denetçinin `F0-2b/POC-B-BETIK` ACCEPT'i, kurucunun o oturumda "başındayım, başla" sözü. Aşağıdaki bütün ölçüm hücreleri `[V]`.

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
| **G2** | Sabit bağa yazma | uygulanmaz `[V]` | uygulanmaz `[V]` | `[V]` | `[V]` |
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
| `pocb/pocb-kos.ps1`, `pocb/pocb-git.ps1`, `pocb/pocb-srt-ayar.ornek.json`, `pocb/pocb-test.ps1` | Step 1, 3 ve 5'e yardımcı (planın dosya listesinde yok; sapma rapordadır) |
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

Kuru denemenin sınaması dışında kalanlar: `pocb-kos.ps1` ve `pocb-git.ps1` yalnız ayrıştırıldı (deftersiz çalışmazlar); `olc.sh`'ın yalnız gizleme ve DNS paketi yardımcıları Git Bash'te denendi; `sbx` ve `srt` komut sözdizimi kurulu sürümün `--help` çıktısıyla Görev 2–3'te doğrulanır (`pocb-sistem.ps1` P8 `create --help` bayraklarını arar, yoksa durur).

## Görev 2: Y0 ve H2

Başlamadı (Görev 1 kapısı).

## Görev 3: H1

Başlamadı.

## Görev 4: karşılaştırma ve geri alma

Başlamadı. Bölümler: belgede söylenen ile gözlenen arasındaki farklar; `PLAN-T2`'nin dört bulgusu için kol başına "sınır kendisi karşılıyor / köprüde iş kalıyor / karşılamıyor / ölçülmedi"; K2 ve `-Denetim` çıktısı.
