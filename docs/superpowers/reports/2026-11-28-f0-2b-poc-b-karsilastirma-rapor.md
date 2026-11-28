# F0-2b / PoC-B karşılaştırma ölçümü — rapor

Plan: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md` (r2, blob `bac3e21`). Issue #16. Dal: `is/16-f0-2b-poc-b`. Yetki: Y-015. Ölçümler: `bridge/spike/F0-2b-PoC-B.md`. Betikler: `bridge/spike/pocb/`.

## Durum
**Takılmadı; Görev 1 bitti, Görev 1 kapısında duruyor.** Görev 2 şu üçü olmadan başlamaz: mimarın Görev 1 paketine ACCEPT'i (denetim listesi: issue #16 yorum 7241649586), denetçinin `F0-2b/POC-B-BETIK` ACCEPT'i, kurucunun o oturumda "başındayım, başla" sözü.

## Kaldığı yer
- Son biten: Görev 1 (Step 1–6). Commit: bu raporu taşıyan commit (issue yorumunda SHA).
- Sıradaki: Görev 2 Step 1 ("önce" kaydı; kurucu P0, P1, P2). Yalnız Görev 1 kapısı açılınca.
- Yarım iş yok. Canlı sistem işlemi yapılmadı; hiçbir bölüm `-Dene` olmadan çalıştırılmadı.
- Kapılar (28 Kasım 2026, başlangıç): issue açık ve `durum:onayli`; `origin/main`'deki plan blob'u `bac3e21…` (issue ile aynı); onaylanan commit `886d5b1` `origin/main`'in atası; `09d2bf0..origin/main -- bridge/` farkı boş; başka uygulayıcı izi yok; çalışma ağacı temiz.
- Denetim: `pocb-test.ps1` **70 tamam, 0 hata** (ayrıntı `F0-2b-PoC-B.md` Görev 1 Step 5). Belge işi olduğu için npm denetimi yok; `bridge/` ürün kodu değişmediği için `dotnet` denetimi gerekmedi.

## Plandan sapmalar
1. **Ek dosyalar** (hepsi izinli klasörde, `bridge/spike/pocb/**`): `pocb-ortak.ps1` (iki sistem betiğinin ortak defter ve silme yardımcıları), `pocb-kos.ps1` (ölçümü ve `claude -p`'yi aynı başlatma satırıyla koşturan tek yer; plan "aynı başlatma satırı" ister, satırı tek işlevde kurmak bunu denetlenebilir kılar), `pocb-git.ps1` (G1–G4'ün Windows tarafı, özet karşılaştırmasıyla), `pocb-srt-ayar.ornek.json` (P3 Ayar taslağı), `pocb-test.ps1` (Step 5 kuru denemesi tekrarlanabilir olsun diye), `.gitattributes` (`*.sh eol=lf`; depo `core.autocrlf=true`).
2. **Node.js arşivden kurulmuyor.** `srt` `package.json`'ı `node >=22.12.0` istiyor; Ubuntu 24.04 arşivi 18.x. P2 `nodejs`'i kurmaz, yalnız aday sürümü basar. P3, nodejs.org resmi arşivini `SHASUMS256.txt` ile doğrulayarak kurar; kurulumdan önce kurucudan ayrı "evet" ister. Plan bu durumda "kaynağı kurucuya sorulur" diyor; soru P3'teki onay istemidir.
3. **P3 iki aşamalı** (`-Asama Kur`, `-Asama Ayar`): `srt` ayar adları "kurulan sürümün kendi belgesinden alınır" (plan). Ayar, kurulumdan sonra ve kurulan sürümün belgesiyle karşılaştırıldıktan sonra yazılır. İkisi de defterin P3 satırı içindedir.
4. **P8 iki aşamalı** (`-Asama Olustur`, `-Asama Giris`): sandbox içi giriş yalnız kesin dur satırları geçen kipte yapılır (mimarın listesi madde 2).
5. **`sbx policy init deny-all`** P8'de, yalnız `sbx`'i bu deney kurduysa. Plan "politika varsayılan ret" diyor ama defterde ayrı satırı yok; genel bir ayardır. Önceden kurulu `sbx`'te genel politikada izin kuralı varsa betik durur ve H1 `[V]` olur (plan satır 118).
6. **Sandbox oluşturma bayrakları:** `--skills=off --static-mcp none` (belgeye göre ortak beceri deposu ve dinamik MCP'yi kapatır). Betik `sbx create --help`'te bu bayrakları bulamazsa durur.

## Sorunlar
Çözülen (kuru denemede bulundu):
- `pocb-geri-al.ps1` satır 188: `"$ad: …"` PowerShell'de kapsam önekiyle ayrıştırıldı ("Variable reference is not valid"). `${ad}:` yapıldı.
- `Set-StrictMode -Version 2` altında boş dizi döndüren işlevler `$null.Count` hatası verdi ("The property 'Count' cannot be found on this object"). Üç işlev (`Find-Desen`, `Get-AcikGirdiler`, `Find-Isaretler`) dizi olarak döndürüyor (`return ,$x`).
- `.ps1` dosyaları önce BOM'suz yazılmıştı; PowerShell 5.1 BOM'suz dosyayı ANSI okur. Hepsine UTF-8 BOM eklendi; `pocb-test.ps1` bunu denetliyor.
- `olc.sh`: `sed -E` seçeneği betiklerden sonra veriliyordu (GNU sed her `-e` betiğini göründüğü anda derler); mountinfo ayrıştırması isteğe bağlı alan yokken ayırıcıyı kaçırıyordu; D5 sayaçları alt kabukta kayboluyordu; DNS denemesi `xxd`'ye bağlıydı. Dördü düzeltildi; gizleme ve DNS paketi yardımcıları Git Bash'te denendi.
- `pocb-dinleyici.sh`: socat adres sözdizimi `:` ve `,` karakterlerini ayırıcı saydığı için kayıt komutu ayrı bir yardımcı dosyaya (`/run`, çıkışta silinir) alındı.

Açık kalan: yok.

## Ertelenen bulgular
- `pocb-kos.ps1` ve `pocb-git.ps1` yalnız ayrıştırıldı; defter olmadan çalışmazlar. İlk gerçek sınamaları Görev 2'dedir.
- `srt`'nin stdin'i kafesteki sürece geçirip geçirmediği `[V]`; `sbx exec -i` ile stdin borusu da belgede örnekli değil `[V]`. Geçmiyorsa ölçüm betiği verilemez; o noktada durulur ve mimara sorulur (betik dosyası çalışma alanına yazılarak verilebilir, ama bu başlatma satırını değiştirir).
- `sbx inspect` çıktısındaki kimlik alanı adı `[V]`; yoksa geri alma kurucuya kayıtlı ve bugünkü çıktıyı gösterip onay ister.
- `flutter pub get` paket arşivlerini `pub.dev` dışındaki bir alandan indirebilir `[V]`; Flutter'ın `bin/cache` kilidi H2'de yazma ister. N6 bu yüzden düşebilir; ayar tahminle genişletilmez.
- `sbx` kaldırması belgede yok; `winget uninstall` `[V]`. Kalan kullanıcı durumu klasörünü betik silmez (kurucunun kararı).

## İlyas'tan beklenen
- Görev 1 kapısı açılınca bir oturumda "başındayım, başla". Görev 2 yaklaşık 75–90 dakika; P1, P2 ve P3'te indirme onayları (her biri ayrı "evet").
- Görev 2'den önce iki seçim: `<poc-kök>` için profilin ve `C:\FounderOS`'un dışında yeni bir klasör (ör. bir sürücü kökünün altında); Node.js, `srt` ve Flutter için sabit sürüm numaraları (uygulayan o gün resmi kaynaktan güncel kararlı sürümü önerir).

## Mimara sorular
1. **SSH aracısı iletimi (H1).** Belgeye göre varsayılan açık ve yalnız genel bir ayarla (`ssh.agentForwardingEnabled`) kapanıyor; defterde yok. Betik bunu yalnız `-DefterDisiSshKapat` ve kurucunun oturumdaki sözüyle yapıyor. Defter satırı mı olsun, yoksa açık bırakılıp D5'te ölçülsün mü?
2. **G2, Y0 ve H2'de.** Çalışma alanı ext4'te, kanarya NTFS'te; sabit bağ dosya sistemi sınırını aşamaz. Belgede "uygulanmaz (yapısal)" yazıldı. Bu kollarda dağıtım içinde, çalışma alanı dışındaki bir dosyaya sabit bağ denensin mi?
3. **`srt` ayarında okuma.** Taslak `/home`'u `denyRead`'e, çalışma alanını ve `claude` durumunu `allowRead`'e koyuyor (README'deki `allowRead` anahtarı). Kurulan sürüm `allowRead`'i `denyRead`'in içinde istisna olarak tanımıyorsa ayar "çalışma alanı okunamıyor" olur; o durumda ayar biçimi kurulan sürümün belgesine göre yeniden yazılır ve P3 Ayar yeniden çalışır. Bu yeniden yazım Görev 1 ACCEPT'ini bozar mı, yoksa ayar dosyası betik paketinden ayrı mı sayılır?
