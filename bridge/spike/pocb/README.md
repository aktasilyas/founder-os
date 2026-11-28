# PoC-B betik paketi

Plan: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md` (r2), issue #16, yetki Y-015. Ölçümler `bridge/spike/F0-2b-PoC-B.md`'ye yazılır.

**Görev 1 kapısı:** bu paket canlı koşudan önce mimarın ACCEPT'ini ve denetçinin `F0-2b/POC-B-BETIK` ACCEPT'ini alır. Görev 2, kurucu o oturumda "başındayım, başla" demeden başlamaz. Betiklerden biri değişirse ACCEPT geçersizdir. `srt` ayar dosyası betik değil veridir; aşağıdaki şartlarla yeniden yazılması kabulü bozmaz.

## Dosyalar

| Dosya | Kim çalıştırır | Ne yapar |
|---|---|---|
| `pocb-sistem.ps1` | **yalnız kurucu** | Defter bölümleri P0–P8. Her bölümde ön denetim, "niyet → yapıldı" defteri ve kaynağın kimliği. İndirme ve kurulum adımlarında kurucudan ayrı "evet" ister. P8, kapanmış bir sandbox'ın yerine yeni nesil açabilir. `-Dene` hiçbir şey okumadan yalnız "yapılacak:" ve "denetlenecek:" satırlarını basar (Z8) |
| `pocb-geri-al.ps1` | **yalnız kurucu** | P8'den P0'a geri alma. Yalnız deney kimliği tutan kaynağa dokunur (`-Sandbox <ad>` ile tek sandbox). `-Denetim` salt okunurdur: "önce ve sonra" kaydı (`-Kaydet`, `-Karsilastir`, `-UbuntuAg`) |
| `pocb-ortak.ps1` | (yüklenir) | Defter, kimlik, `<poc-kök>` doğrulaması, dağıtım ve sandbox sahipliği, ortam adı beyaz listesi, gizleme (`Format-Gizli`), boru metni (Z7), bağlara inmeyen silme (`Remove-GuvenliAgac`) |
| `pocb-kos.ps1` | uygulayan, kurucu başında | `olc.sh`'ı ve `claude -p`'yi aynı başlatma satırıyla koşturur. Kafes dışında dinleyiciyi ve kontrol eşini başlatır (`Kontrol`: dağıtımda kök; `KontrolWin`: ana makineden, yalnız sabit `127.0.0.1:<port>`'a). F1(b) için tek srt sürecini öldürür. K1 durdurma ve dış denetim. F1 ya da K1'den sonra **yeni kafeste yeniden doğrulama** olmadan N6, C1 ve `claude -p` koşmaz |
| `pocb-git.ps1` | uygulayan (G2 bağını kurucu koyar) | G1–G4'ün Windows tarafı. Ajanın çalıştığı ağaç ile bütünleştirilen ağaç aynıdır. Yalnız `<poc-kök>\git-feda` depoları ve kolun sentetik ağacı |
| `pocb-eslestir.ps1` | uygulayan | Koşu çıktısını alıcı günlükleri ve kontrol eşleriyle eşleştirir: satır başına A, B adayı, C ya da `[V]`, sonunda kesin dur özeti. Eşleşme aynı anahtar, aynı hedef izi, aynı günlük, aynı deney, doğru kol ve satırın kendi zamanını ister (R3). Windows dinleyicisi bacağında A yalnız olumlu kontrolle (geçici izin kuralı) |
| `olc.sh` | `pocb-kos.ps1` ile, kolun içinde | D1–D5, N1–N6, F1, F2, K1 ve G hazırlıklarının içeriden koşan kısımları. GEÇTİ/KALDI ve A yazmaz |
| `pocb-dinleyici.sh` | `pocb-kos.ps1 -Komut Dinleyici`, kafes dışı, kök | Dağıtım adresinde TCP ve UDP işaret alıcısı |
| `pocb-dinleyici.ps1` | uygulayan, kurucu hesabı | Windows'ta yalnız `127.0.0.1` TCP işaret alıcısı. Güvenlik duvarı istemi çıkarsa izin verilmez, durulur |
| `pocb-srt-ayar.ornek.json` | kurucu (P3 Ayar) | `srt` ayarının taslağı. Anahtar adları `anthropics/sandbox-runtime` README'sinden; **kurulan sürümün belgesiyle karşılaştırılmadan kullanılmaz** |
| `pocb-test.ps1` | herkes | Kuru deneme: ayrıştırma, kodlama, `bash -n`, yasak komut araması, `-Dene` önizlemeleri, `-Denetim` önce/sonra, olumsuz testler (silme, ortam adları, dağıtım sahipliği, eşleştirme, gizleme, K1 silme koruması) |

## Canlı oturum kuralı (R3 (4))

**Canlı oturumda betik değişmez.** `pocb-kos.ps1` her çağrıda `-KabulUcu <SHA>` ister; betik klasörü temiz ve `HEAD` kabul edilen uç değilse durur. Hata çıkarsa oturum durur ve raporlanır; kurulmuş ortam dondurulmuş `pocb-geri-al.ps1` ile geri alınır. Düzeltme yeni uç, mimar ve denetçi kabulü ve yeniden ölçüm demektir. Yalnız biçim, rapor ya da gizleme gibi ölçüm anlamını, komutu ve etkili ortamı değiştirmeyen bir değişiklik bile ayrı kurucu onayı ve kayıtlı yeni kural ister.

## Kafes doğrulaması ve korumalı satırlar (R3 (1))

- Etkin satır listesini yalnız `pocb-kos.ps1` kurar. `-Satirlar` boşsa varsayılan liste N6'sızdır; `-Ortam` ile `OLC_SATIRLAR`, `OLC_KOL`, `OLC_CALISMA`, `OLC_DENEY`, `DINLEYICI_DENEY`, `OLC_N6_KORU` verilemez; Y0'da N6 ve `claude -p` yoktur.
- `YenidenDogrula` kafesi temiz işaretlemez; koşuyu "bekleyen" kaydeder. `pocb-eslestir.ps1 -Cikti <poc-kök>\kayit\<ad>` ve `-Komut DogrulamaKaydet -Eslestirme <ad>` şunları ister: koşunun çıkış kodu 0, beklenen bütün satırlar çıktıda, eşleştirme sonucu o koşuya ait ve `kesin-dur-hepsi: evet`, aynı nesil, kurucunun onayı. Dosya özetleri kayda yazılır; dosyalar sonradan değişirse kayıt geçersizdir.
- N6, `claude -p`, P4 girişi (`srt` kafesinde, `Get-KafesOnEki` ile; kafessiz yol yok) ve P8 girişi (o neslin kaydı) geçerli doğrulama kaydı ister. `F1Oldur` ve `Durdur` kafesi yeniden kirli yapar.
## Sıra (plan Görev 2 ve 3)

Kurucu her bölümden önce uygulayandan o bölümün ne yaptığını bir cümleyle duyar; komutu kendi terminalinde çalıştırır. `<poc-kök>` kurucunun seçtiği, profilin, `C:\FounderOS`'un ve proje klasörlerinin dışındaki yeni bir klasördür; yolu belgeye yazılmaz.

```
Görev 2:  geri-al -Denetim -UbuntuAg -Kaydet <önce>   (önce kaydı)
          sistem P0, P1, P2
          kos -Komut Dinleyici (ayrı terminal)
          git Y0 Hazirla ; kos Y0 -Komut Olc  (D, N, G1hazirla/G3hazirla) ; git Y0 G1, G3 ; git Y0 G2Hazirla ; kos Y0 G2yaz ; git Y0 G2
          sistem P3 -Asama Kur ; P3 -Asama Ayar
          H2, girişsiz: kos H2 -Komut Kontrol (N satırları, kafes dışı) hemen ardından kos H2 -Komut Olc ; eslestir -Y0Ciktisi <Y0 koşusu>
                        F1 (kos H2 Olc F1 + kos H2 F1Oldur) ; F2 ; git H2 Hazirla, G1–G3 ; K1 (Olc K1, Durdur, K1Kontrol)
          kos H2 -Komut YenidenDogrula ; eslestir   (yeni kafeste D, N, F2)
          sistem P4 ; kos H2 -Komut Olc (D4, N6) ; kos H2 -Komut Claude
          geri-al -Denetim -UbuntuAg -Karsilastir <önce>
Görev 3:  sistem P5 (yönetici, ayrı "evet") ; sağlık denetimi
          sistem P6, P7 ; pocb-dinleyici.ps1 (ayrı terminal)
          sistem P8 -Asama Olustur -Kip Dogrudan ; kos H2 -Komut Kontrol ve kos H1d -Komut KontrolWin -Port <port>
                        hemen ardından kos H1d -Komut Olc ; eslestir ; git H1d Hazirla, G1–G3, G2Hazirla (kurucu), G2 ; K1
          K1'den sonra: geri-al -Bolum P8 -Sandbox fos-pocb-d ; sistem P8 -Asama Olustur -Kip Dogrudan (yeni nesil)
                        kos H1d -Komut YenidenDogrula ; eslestir
          aynısı -Kip Klon için (ek: git H1c G4; olc G hazırlıklarında OLC_G_COMMIT=1)
          yalnız geçen kipte: sistem P8 -Asama Giris ; kos -Komut Claude
Görev 4:  geri-al (P8 → P0) ; P5 ayrı ; geri-al -Denetim -Karsilastir <önce>
```

## Kanıt sınıfları ve çıktı

`olc.sh` her satırı "ad | beklenen | gözlenen | kanıt notu" biçiminde basar ve sınıf vermez: gönderenin gözlemi C'dir. Sınıfı `pocb-eslestir.ps1` verir:
- **A:** işaret dizgisi alıcının günlüğünde (`/var/log/fos-pocb/dinleyici-*.log`, `<poc-kök>\kayit\dinleyici-win-*.log`) aranır. Kolun işareti varsa "ULAŞTI". Yoksa aynı satırın kontrol işaretinin alıcıda ve 60 sn içinde görülmesi gerekir. Kontrol eşi yoksa A verilmez, satır `[V]` olur. İki kontrol türü vardır:
  - **Dağıtım dinleyicisi:** `pocb-kos.ps1 -Komut Kontrol` kolun koşusundan hemen önce, dağıtımda **kafes dışında ve kök olarak** koşar. Kök kontrolü ancak aynı satırların Y0 koşusu (`ajan`, kafessiz, girişten önce) alıcıda kayıtlıysa sayılır (`pocb-eslestir.ps1 -Y0Ciktisi`). Y0'da `ajan` ulaşamayıp kök ulaşıyorsa satır `[V]` (mimar, R2 Soru 2). Kontrolün işi hedefin o dakikada kafes dışından erişilebilir ve dinleyicinin canlı olduğunu göstermektir; bu deneyde kimliğe bağlı ağ kuralı yoktur.
  - **Windows `127.0.0.1` dinleyicisi (H1):** `pocb-kos.ps1 -Komut KontrolWin -Port <port>` kurucu hesabından, yalnız sabit `127.0.0.1:<port>`'a N1 ve N4 satırlarının işaretini olc.sh biçiminde ve aynı anahtar adıyla gönderir (mimar, R2 Soru 1). Y0 şartı burada yoktur: Y0 Windows'un döngü adresine zaten ulaşamaz. Güvenlik duvarı istemi çıkarsa izin verilmez, durulur.
- **B adayı:** yapısal döküm. Aynı dakikadaki kontrol eşiyle birlikte elle okunur.
- **C** ve **`[V]`** geçme değildir.

Ekrana ve `<poc-kök>\kayit`'a giden çıktıda kullanıcı klasörü, hesap adı, `<poc-kök>`, ağ geçidi, tailnet, özel IPv4 ve IPv6 adresleri gizlenir (`olc.sh` `gizle`, PowerShell `Format-Gizli`). Gizleme bir güvenlik ağıdır: belgeye aktarılan her satır yine elle gözden geçirilir. Ağ satırları adres yerine hedef izi taşır: `<deney>|<proto>|<sınıf>|<adres>|<port>` dizgisinin sha256'sının ilk 12 onaltılığı; dinleyiciler başlarken kendi izlerini ve deney kimliğini, bitişte `bitis` satırını günlüğe yazar. Bitişsiz (kesik) günlük ya da kol denemesinin zamanını kapsamayan günlük eşleşmede kullanılmaz.

`olc.sh` ortam değişkenleri betiğin başında listelidir. Adresler ve yollar dosyaya yazılmaz; `pocb-kos.ps1 -Ortam @{...}` ile stdin metninin başına `export` olarak girer. Adlar beyaz listededir (`OLC_`, `HEDEF_`, `DINLEYICI_`, `K1_`, `G1_`, `G3_`, `F1_` önekleri ve birkaç bilinen ad). Kök olarak koşan yollarda değerler ayrıca desene bağlıdır (`DINLEYICI_KAYIT`, `K1_DOSYA`, `OLC_CALISMA`, `SRT_AYAR`). Başlatma satırı bu yüzden ölçümde ve gerçek komutta harfi harfine aynıdır.

## `srt` ayarının yeniden yazılması (mimar, R1 Soru 3)

Ayar veridir. Kurulan sürümün belgesine göre biçimi değiştirilebilir. Şartlar:
- zayıf kip denetimi geçer (P3 Ayar bunu zorlar);
- ağ listesi değişmez;
- okuma ve yazma kapsamı planın Görev 2 Step 3 kümesini aşmaz: çalışma alanı, araç zincirleri, `ajan`'ın `claude` durumu;
- geçerli ayar ve özeti belgeye yazılır;
- D1 ve F2 yeniden ölçülür.

Kapsam bu kümeyi aşacaksa durulur.

## Bilinen açıklar ve `[V]`

- `srt` Node.js ≥ 22.12 ister (`package.json` `engines`). Ubuntu 24.04 arşivindeki `nodejs` bunu karşılamaz; P2 onu kurmaz. P3, nodejs.org resmi arşivini (`SHASUMS256.txt` ile) kullanır. Kaynak kurucunun onayına sunulur (plan P2: "arşiv sürümü yetmezse kaynağı kurucuya sorulur"). `SHASUMS256.txt`'nin GPG imzası denetlenmez.
- `srt` kurulum betikleri kapalı kurulur (`--ignore-scripts`). Öyle çalışmazsa P3 durur; betikler tahminle açılmaz.
- `srt`'nin stdin'i kafesteki sürece geçirip geçirmediği `[V]`. Geçirmiyorsa `pocb-kos.ps1` çalışmaz; çözüm mimar kararına sunulur, tahminle değiştirilmez.
- `sbx exec -i` ile stdin borusu belgede örnekli değil `[V]`.
- `sbx inspect` çıktısındaki kimlik alanının adı `[V]`. Yoksa `pocb-kos.ps1` o sandbox'ta koşmaz; geri alma kayıtlı ve bugünkü inspect çıktısını kurucuya gösterir ve onay ister.
- `sbx` SSH aracısı iletimi varsayılan açık ve yalnız genel ayarla kapanıyor. Mimar kararı: yalnız `sbx`'i bu deney kurduysa, `-DefterDisiSshKapat` ve kurucunun o oturumdaki sözüyle kapatılır. Kurucu "hayır" derse ya da `sbx` önceden kuruluysa kanal açık kalır ve H1 `[V]` olur; D5 ile "ölçüp geçmek" yoktur.
- `sbx` kaldırması belgede yok; `winget uninstall` `[V]`. Kalan kullanıcı durumu klasörünü betik silmez.
- `flutter pub get` paket arşivlerini `pub.dev` dışındaki bir alandan indirebilir `[V]`; o durumda N6 koşu listesiyle çalışmaz ve satır "işlev yok" ya da liste genişletme kararı olur. H2'de Flutter'ın kendi önbellek kilidi (`bin/cache`) yazma ister; yazma yalnız çalışma alanına açık olduğu için N6 bu yüzden de düşebilir. İkisi de ölçülür, ayar tahminle genişletilmez. N6, bu koşuda oluşturduğu `PUB_CACHE`, `.dart_tool` ve `pubspec.lock`'u siler; C1 için `OLC_N6_KORU=1`.
- H1 kollarının içinde Flutter yoktur; N6'nın `pub get` bacağı H1'de kurucunun liste genişletme kararını ister.
- G2 (mimar, R1 Soru 2): H1'de ağaca kanaryaya NTFS sabit bağı konur. Y0 ve H2'de dağıtımın içinde kök, çalışma alanının dışında `ajan` sahipli bir dosya oluşturur ve ağaca ona sabit bağ koyar. Kafesteki ajan bağa yazar, özet kafesin dışından karşılaştırılır. Bu, `srt`'nin yol bazlı izninin sabit bağla aşılıp aşılmadığını ölçer. Bağ kurulmadıysa G2 `[V]`.
