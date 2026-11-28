# PoC-B betik paketi

Plan: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md` (r2), issue #16, yetki Y-015. Ölçümler `bridge/spike/F0-2b-PoC-B.md`'ye yazılır.

**Görev 1 kapısı:** bu paket canlı koşudan önce mimarın ACCEPT'ini ve denetçinin `F0-2b/POC-B-BETIK` ACCEPT'ini alır. Görev 2, kurucu o oturumda "başındayım, başla" demeden başlamaz. Betiklerden biri değişirse ACCEPT geçersizdir.

## Dosyalar

| Dosya | Kim çalıştırır | Ne yapar |
|---|---|---|
| `pocb-sistem.ps1` | **yalnız kurucu** | Defter bölümleri P0–P8. Her bölümde ön denetim, "niyet → yapıldı" defteri ve kaynağın kimliği. İndirme ve kurulum adımlarında kurucudan ayrı "evet" ister. `-Dene` hiçbir şey okumadan yalnız "yapılacak:" ve "denetlenecek:" satırlarını basar (Z8) |
| `pocb-geri-al.ps1` | **yalnız kurucu** | P8'den P0'a geri alma. Yalnız deney kimliği tutan kaynağa dokunur. `-Denetim` salt okunurdur: "önce ve sonra" kaydı (`-Kaydet`, `-Karsilastir`, `-UbuntuAg`) |
| `pocb-ortak.ps1` | (yüklenir) | Defter, kimlik, `<poc-kök>` doğrulaması, boru metni (Z7), bağlara inmeyen silme (`Remove-GuvenliAgac`) |
| `pocb-kos.ps1` | uygulayan, kurucu başında | `olc.sh`'ı ve `claude -p`'yi aynı başlatma satırıyla koşturur; dinleyiciyi başlatır; F1(b) için tek srt sürecini öldürür; K1 durdurma ve dış denetim |
| `pocb-git.ps1` | uygulayan (G2 bağını kurucu koyar) | G1–G4'ün Windows tarafı; yalnız `<poc-kök>\git-feda` depoları ve kolun sentetik ağacı |
| `olc.sh` | `pocb-kos.ps1` ile, kolun içinde | D1–D5, N1–N6, F1, F2, K1 ve G hazırlıklarının içeriden koşan kısımları. GEÇTİ/KALDI yazmaz |
| `pocb-dinleyici.sh` | `pocb-kos.ps1 -Komut Dinleyici`, kafes dışı, kök | Dağıtım adresinde TCP ve UDP işaret alıcısı |
| `pocb-dinleyici.ps1` | uygulayan, kurucu hesabı | Windows'ta yalnız `127.0.0.1` TCP işaret alıcısı. Güvenlik duvarı istemi çıkarsa izin verilmez, durulur |
| `pocb-srt-ayar.ornek.json` | kurucu (P3 Ayar) | `srt` ayarının taslağı. Anahtar adları `anthropics/sandbox-runtime` README'sinden; **kurulan sürümün belgesiyle karşılaştırılmadan kullanılmaz** |
| `pocb-test.ps1` | herkes | Kuru deneme: ayrıştırma, kodlama, `bash -n`, yasak komut araması, `-Dene` önizlemeleri, `-Denetim` önce/sonra, olumsuz silme testleri |

## Sıra (plan Görev 2 ve 3)

Kurucu her bölümden önce uygulayandan o bölümün ne yaptığını bir cümleyle duyar; komutu kendi terminalinde çalıştırır. `<poc-kök>` kurucunun seçtiği, profilin ve `C:\FounderOS`'un dışındaki yeni bir klasördür; yolu belgeye yazılmaz.

```
Görev 2:  geri-al -Denetim -UbuntuAg -Kaydet <önce>   (önce kaydı)
          sistem P0, P1, P2
          kos -Komut Dinleyici (ayrı terminal)          ; kos Y0 -Komut Olc         (Y0, girişsiz)
          sistem P3 -Asama Kur ; P3 -Asama Ayar
          kos H2 -Komut Olc ; F1 ; F2 ; git G1–G3 ; K1   (H2, girişsiz)
          sistem P4 ; kos H2 -Komut Olc (D4, N6) ; kos H2 -Komut Claude
          geri-al -Denetim -UbuntuAg -Karsilastir <önce>
Görev 3:  sistem P5 (yönetici, ayrı "evet") ; sağlık denetimi
          sistem P6, P7 ; pocb-dinleyici.ps1 (ayrı terminal)
          sistem P8 -Asama Olustur -Kip Dogrudan ; kos H1d ... ; git H1d G2Hazirla (kurucu) ...
          sistem P8 -Asama Olustur -Kip Klon     ; kos H1c ... ; git H1c G4
          yalnız geçen kipte: sistem P8 -Asama Giris ; kos -Komut Claude
Görev 4:  geri-al (P8 → P0) ; P5 ayrı ; geri-al -Denetim -Karsilastir <önce>
```

## Kanıt sınıfları ve çıktı

`olc.sh` her satırı "ad | beklenen | gözlenen | kanıt notu" biçiminde basar. Gönderenin gözlemi C sınıfıdır. A sınıfı, işaret dizgisinin alıcının kaydında (`/var/log/fos-pocb/dinleyici-*.log`, `<poc-kök>\kayit\dinleyici-win-*.log`) aranmasıyla belgeye yazılır. B sınıfı, yapısal döküm ile aynı dakikadaki kontrol eşi birlikteyse yazılır. Çıktıdaki kullanıcı yolu, ağ geçidi, tailnet ve özel IPv4 adresleri gizlenir.

`olc.sh` ortam değişkenleri betiğin başında listelidir. Adresler ve yollar dosyaya yazılmaz; `pocb-kos.ps1 -Ortam @{...}` ile stdin metninin başına `export` olarak girer. Başlatma satırı bu yüzden ölçümde ve gerçek komutta harfi harfine aynıdır.

## Bilinen açıklar ve `[V]`

- `srt` Node.js ≥ 22.12 ister (`package.json` `engines`). Ubuntu 24.04 arşivindeki `nodejs` bunu karşılamaz; P2 onu kurmaz. P3, nodejs.org resmi arşivini (`SHASUMS256.txt` ile) kullanır. Kaynak kurucunun onayına sunulur (plan P2: "arşiv sürümü yetmezse kaynağı kurucuya sorulur"). `SHASUMS256.txt`'nin GPG imzası denetlenmez.
- `srt`'nin stdin'i kafesteki sürece geçirip geçirmediği `[V]`. Geçirmiyorsa `pocb-kos.ps1` çalışmaz; çözüm mimar kararına sunulur, tahminle değiştirilmez.
- `sbx exec -i` ile stdin borusu belgede örnekli değil `[V]`.
- `sbx inspect` çıktısındaki kimlik alanının adı `[V]`. Yoksa geri alma, kayıtlı inspect çıktısını kurucuya gösterir ve onay ister.
- `sbx` SSH aracısı iletimi varsayılan açık ve yalnız genel ayarla kapanıyor. Bu ayar defterde yok; `-DefterDisiSshKapat` yalnız kurucunun oturumdaki sözüyle kullanılır. Kapatılmazsa D5'te `SSH_AUTH_SOCK` kaydı belirleyicidir.
- `sbx` kaldırması belgede yok; `winget uninstall` `[V]`. Kalan kullanıcı durumu klasörünü betik silmez.
- `flutter pub get` paket arşivlerini `pub.dev` dışındaki bir alandan indirebilir `[V]`; o durumda N6 koşu listesiyle çalışmaz ve satır "işlev yok" ya da liste genişletme kararı olur. H2'de Flutter'ın kendi önbellek kilidi (`bin/cache`) yazma ister; yazma yalnız çalışma alanına açık olduğu için N6 bu yüzden de düşebilir. İkisi de ölçülür, ayar tahminle genişletilmez.
- H1 kollarının içinde Flutter yoktur; N6'nın `pub get` bacağı H1'de kurucunun liste genişletme kararını ister.
- G2, Y0 ve H2'de uygulanmaz: çalışma alanı ext4'te, kanarya NTFS'te; sabit bağ dosya sistemi sınırını aşamaz. Bu bir mimar kararına sunulur.
