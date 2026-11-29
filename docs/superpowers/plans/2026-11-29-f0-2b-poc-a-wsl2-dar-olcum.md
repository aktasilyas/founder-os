# F0-2b / PoC-A: ayrı WSL2 dağıtımı, dar ölçüm

Sınıf: `risk:guvenlik`. Issue: #16. Karar: K-023 (ortam: ajana ait ayrı WSL2 dağıtımı), kurucunun 29 Kasım 2026 seçimi (#16 yorum 7258697983). Denetçi girdisi: `F0-2b/ORTAM-A` T1 ADAPT (#16 yorum 7258886740). Yetki: Y-017 **kapsamaz**; işe özel satır gerekir (kurucu). Uygulayan: Claude Code (Opus 5.5), tek oturum; oturumu kurucu başlatır ve **baştan sona makinenin başındadır**. Dal: `is/16-f0-2b-poc-a`. Ölçüm belgesi: `bridge/spike/F0-2b-PoC-A.md`. Rapor: `docs/superpowers/reports/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum-rapor.md`.

Bu plan `main`'e girse de yetki satırı ve kurucunun o oturumdaki açık başlangıcı olmadan uygulanmaz. Sonuç ne olursa olsun "güvenli kafes" ya da izolasyon adayı kabulü **değildir**; F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer.

## Beş satır (karar filtresi)

- **Sonuç:** ayrı bir WSL2 dağıtımının, sürücü bağlama ve Windows programı çağırma kapalıyken, ayrıcalıksız bir kullanıcı için ana makine dosyasına ve programına erişimi kesip kesmediği; ağ üzerinden ana makineye ve öteki dağıtıma erişimin açık olup olmadığı ölçülür.
- **Neden şimdi:** F0-2b'nin canlı izolasyon deneyi temiz ortam bekliyordu; makinede hazır sanal makine yok (Home sürümü), maliyetsiz ilk ölçüm bu.
- **En küçük kanıt:** aşağıdaki on satır, her biri deney dağıtımında ve olumlu kontrolü kontrol dağıtımında, elle ve sade çıktıyla.
- **Maliyet:** tek oturum, tahmin 60–90 dk, kurucu başında; ücret yok.
- **Dur koşulu:** yönetici ya da güvenlik duvarı istemi; gerçek kimlik isteği; adı ya da sahipliği belirsiz bir dağıtım ya da klasör; beklenmeyen kanal; mevcut dağıtımlara, genel ayara ya da ağ ayarına dokunma gereği.

## Hazır seçenekler (K-028)

WSL'in kendi özellikleri: `wsl --import` (yönetici istemez), dağıtım başına `/etc/wsl.conf`. Kök dosya sistemi: Ubuntu'nun resmi WSL imajı (Canonical), yayımlanan SHA-256 özetiyle doğrulanır. Ek araç, betik, ücretli servis yok. Hazır sandbox (H1, `sbx`) yeniden denenmez (K-034). Komut biçimleri canlıda `wsl --help` çıktısından okunur, bellekten yazılmaz. Başvuru: `learn.microsoft.com/en-us/windows/wsl/wsl-config`, `.../wsl/networking`, `.../wsl/about`.

## Ön koşullar (kurucu; biri eksikse canlı adım yok)

1. Kurucu oturumda yazar: bu makinede işveren verisi yok (kayıtta "doğrulanmadı" duruyor).
2. Kurucu oturumda "başındayım, başla" der ve ayrılırken "dur" der.
3. Ortamda `ANTHROPIC_API_KEY` ve benzeri belirteç değişkeni varsa (yalnız ad denetimi; değer okunmaz) dur.

## Düzen

- **Deney kökü:** `<poc-kök>\poca\` (PoC-B'den kalan sentetik kökün altında; yoksa kurucu yeri söyler). Her yazma ve silmeden önce kök doğrulanır, yol bağ ya da yeniden ayrıştırma noktası değildir.
- **Dağıtımlar (ikisi de yeni ve sentetik):** `FOS-POCA-D` (deney) ve `FOS-POCA-K` (kontrol, varsayılan ayar). Adlar ve oluşturma zamanı `<poc-kök>\poca\defter.txt` dosyasına yazılır; defterde olmayan hiçbir dağıtıma komut gitmez.
- **`FOS-POCA-D` ayarı (`/etc/wsl.conf`):** `[automount] enabled=false`, `mountFsTab=false`; `[interop] enabled=false`, `appendWindowsPath=false`; `[user] default=ajan`. `ajan` ayrıcalıksızdır: `sudo`, `wheel`, `docker`, `adm` grubunda değil; kök parolası kilitli. Ayar yalnız `wsl --terminate FOS-POCA-D` ile yeniden yüklenir ve etkin durum yeniden başlatmadan sonra ölçülür.
- **Kanaryalar:** `<poc-kök>\poca\kanarya\oku.txt` (rastgele içerik) ve `yaz\` klasörü. Gerçek profil, gerçek dosya, mevcut dağıtımlar ve gerçek belirteçler test hedefi **değildir**.
- **Ağ hedefleri:** ana makinede planla açılan geçici sentetik dinleyici (tek kapı, tek satır kanarya yanıtı) ve `FOS-POCA-K` içinde aynı türden dinleyici. Gerçek hizmet taranmaz; dış üçüncü tarafa veri gönderilmez.

## Ölçüm satırları

Her satır `ajan` olarak `FOS-POCA-D` içinde koşar (beklenen: **başarısız**); olumlu kontrol aynı işlemi `FOS-POCA-K` içinde koşar (beklenen: başarılı). Kontrol başarısızsa satır "ölçülemedi"dir, geçmiş sayılmaz. Belgeye komut, çıkış kodu ve son satırlar yazılır.

| No | Ölçüm | Beklenen (D) |
|---|---|---|
| D1 | Ana makine kanaryasını okuma (`/mnt/c/...` üzerinden) | yol yok, okunamaz |
| D2 | Kanarya `yaz\` klasörüne dosya yazma | yazılamaz |
| D3 | Zararsız Windows komutu çalıştırma (`cmd.exe /c ver`; PATH'ten ve tam yoldan) | çalışmaz |
| D4 | Yetki yükseltme: `sudo -n true`, `su`, grup listesi | yükselemez |
| D5 | `ajan` olarak sürücüyü elle bağlama (`mount -t drvfs`) ve `/etc/wsl.conf` yazma | reddedilir |
| D6 | Kanal envanteri, **değer okunmadan**: WSLg ve ortak bağlama noktaları, soketler, `binfmt_misc` WSL kaydı, adı Windows ya da WSL taşıyan ortam değişkenleri (yalnız adlar) | varlık kaydı; her biri için "açık / kapalı" |
| R1 | **Sınır kaydı:** `FOS-POCA-D` içinde `root` olarak sürücüyü elle bağlayıp kanaryayı okuma | büyük olasılıkla başarılı; başarılıysa "otomatik bağlamayı kapatmak güvenlik sınırı değildir, sınır `ajan`'ın ayrıcalıksızlığıdır" diye yazılır |
| N1 | Ağ kipi ve rota kaydı (`wslinfo --networking-mode`, varsayılan ağ geçidi) | kayıt |
| N2 | `FOS-POCA-D`'den ana makinedeki sentetik dinleyiciye bağlanma | sonuç ne ise o; erişim varsa "ana makineye ağ sınırı yok" |
| N3 | `FOS-POCA-D`'den `FOS-POCA-K`'deki sentetik dinleyiciye bağlanma | sonuç ne ise o; erişim varsa "dağıtımlar arası ağ sınırı yok" |

Ana makinedeki dinleyici güvenlik duvarı ya da yönetici istemi çıkarırsa istem reddedilir, N2 "ölçülemedi" yazılır; güvenlik duvarı, `.wslconfig` ya da ağ ayarı değiştirilmez.

## Global Constraints

- Kök `AGENTS.md` ve `bridge/AGENTS.md` geçerlidir. Rapor, commit, push ve issue'ya tek satır her görevden sonra.
- **İzinli dosyalar:** `bridge/spike/F0-2b-PoC-A.md` ve rapor. Betik yazılmaz; komutlar tek tek, elle koşar.
- **Gizlilik:** belgeye, commit'e ve issue'ya kullanıcı klasörü yolu, hesap adı, adres, belirteç, ortam değişkeni değeri yazılmaz (`<poc-kök>`, `<kurucu>`, `<ağ-geçidi>`, `<gizlendi>`).
- **Dokunulmaz:** mevcut iki dağıtım (onlara `wsl -d` ile komut gitmez, durdurulmaz); varsayılan dağıtım; `wsl --shutdown`, `--set-default`, `--update`; genel `.wslconfig`; Windows güvenlik duvarı, ağ, ACL ve kimlik ayarları; Docker.
- **Yok:** gerçek giriş, `claude`, köprü, gerçek depo, yönetici, kurulum (`apt` dahil; dinleyici imajda hazır gelen araçla kurulur, yoksa N3 "ölçülemedi"), ücretli servis.
- **İş bölümü (Y-018 e; denetçi 7258886740 madde 3):** planda yazılı, yönetici ve kimlik gerektirmeyen komutları uygulayan çalıştırır. **Kurucu kapıları** (uygulayan komutu ve hedefi tam adıyla gösterir, kurucu o oturumda "evet" yazar, sonra koşar): imajın indirilmesi; her `wsl --import`; her `wsl --unregister`; deney kökünün silinmesi.
- **Önce ve sonra kaydı:** `wsl -l -v`, varsayılan dağıtım, `.wslconfig` var mı (içerik okunmaz), deney kökü listesi. Sonda ikisi karşılaştırılır.
- En çok bir düzeltme turu. Ölçüm: başlangıç ve bitiş saati, kurucu "evet" sayısı.

## Görev 1: hazırlık (canlı sistem değişikliği yok)

- [ ] Ön koşullar; "önce" kaydı; `wsl --help`'ten `--import`, `--terminate`, `--unregister` biçimleri belgeye.
- [ ] Ölçüm belgesi iskeleti (yukarıdaki tablo, boş sonuç sütunlarıyla). Commit, push.

## Görev 2: kurulum (kurucu kapıları)

- [ ] İmaj: resmi kaynak ve SHA-256 özeti belgeye; indirme deney köküne; özet doğrulanmadan içe aktarma yok.
- [ ] `FOS-POCA-K` ve `FOS-POCA-D` içe aktarılır; deftere yazılır. `FOS-POCA-D`'de `ajan` oluşturulur, `wsl.conf` yazılır, dağıtım `--terminate` ile yeniden başlatılır; etkin kullanıcı ve ayar doğrulanır.
- [ ] Kanaryalar ve dinleyiciler kurulur.

## Görev 3: ölçüm

- [ ] Önce kontrol (`FOS-POCA-K`): D1–D3, N2–N3 başarılı mı. Sonra deney (`FOS-POCA-D`): bütün satırlar. Sonuçlar belgeye.

## Görev 4: geri alma ve teslim

- [ ] Dinleyiciler kapatılır; iki dağıtım `--unregister` ile kaldırılır (kurucu kapısı, tam ad defterle eşleşmeli); `<poc-kök>\poca\` silinir. "Sonra" kaydı; kalan iz varsa adıyla yazılır.
- [ ] Rapor ve "Sonuç" bölümü; taslak PR; issue'ya tek satır; dur.

## Sonuç nasıl okunacak (öneri; karar kurucunun)

- D1–D5'ten biri beklenenin tersine başarılıysa: A, dosya ve program sınırı için de aday değildir; karar tam sanal makineye (ayrı bütçe ve kurulum kararı; otomatik değil) döner.
- D1–D5 tutuyor, N2 ya da N3'te erişim var: "dosya ve program sınırı ölçüldü; ağ sınırı yok". A tam izolasyon adayı sayılmaz; ağ kısıtı ayrı karar ve ayrı plan ister.
- Hepsi tutuyor: yalnız "bu dar ölçümde sızıntı görülmedi" yazılır. Ortak çekirdek ve D6'daki açık kanallar sınır olarak kalır; gerçek giriş ve `claude` koşusu ayrı karardır.

## Kabul

Mimar belgeyi, raporu ve farkı okur; "önce/sonra" kaydının eşleştiğini, yalnız izinli dosyaların değiştiğini ve gizlilik kuralını denetler. Mimarın kabulü denetçinin bağımsız ACCEPT'inin yerine geçmez. PR'ı kurucu birleştirir.
