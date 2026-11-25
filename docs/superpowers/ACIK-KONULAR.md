# Açık konular

Bu dosyayı mimar (sohbet tarafındaki Claude) tutar. Uygulayan ajan değiştirmez; yeni bulguyu kendi raporuna yazar, mimar buraya taşır.

Son güncelleme: 25 Kasım 2026, 21:40 (K2b ve K3 bitti; K4 planı yazıldı)

## Açık

| # | Konu | Kaynak | Karar |
|---|---|---|---|
| A12 | Fikir yakalamada kaynak alanı ve ajan komutu yok. İlk üç fikir İlyas'ın isteğiyle tek seferlik betikle eklenir ve açıklama önekiyle ("[Mimar önerisi, …]") işaretlenir | İlyas'ın isteği, 24 Kasım | Ertelendi: fikir öneren ajan bir ürün özelliği olacaksa `ideas` tablosuna kaynak alanı ve yalnızca öneri yazan bir komut tasarıma girer. Karar ilk kullanımdan sonra |

## Web dondurulduğu için bekleyen (24 Kasım)

Web uygulamasına ara verildi. Bu konular web kodunda düzeltilmez; mobilde karşılığı olan, ilgili dilimde ele alınır.

| # | Konu | Kaynak | Mobildeki karşılığı |
|---|---|---|---|
| A4 | `fos` repo kökü dışından çalıştırılınca hata veriyor ya da boş veritabanı açıyor | Dilim 2 raporu | Yok: mobilde `fos` yok |
| A5 | Arayüz ve komut satırı aynı anda aynı dosyaya işlem yaparsa nadir yarış; süresi dolmuş dosya kabul edilmiş görünebilir | Dilim 2 raporu | Yok: mobilde tek süreç; çift dokunma M1'de test edilir |
| A7 | Linux'ta `npm ci` geçmiyor; kilit dosyası Windows'ta üretildiği için platforma özgü paket eksik | Dilim 1 incelemesi | Yok |
| A8 | Dilim 2 gerçek bir fikirle uçtan uca kullanılmadı | Plan tanımı | M2'nin bitti ölçütü aynı şeyi ister: gerçek bir fikir telefonda uçtan uca |
| A9 | İlk kullanım notları: süre, doğrulayıcının geri çevirme sayısı, işe yaramayan bölüm | Dilim 2 planı | M2'nin ilk kullanım notları |
| A10 | Kaynak linki kuralı alan adında yalnızca nokta arıyor: `https://.`, `https://a.` ve `https://.com` kabul ediliyor | Düzeltme planı doğrulaması (plan "nokta içersin" demişti, kod plana uygun) | M2 planı: aynı davranış korunur; gerçek dosyada görülürse sıkılaştırılır |
| A11 | Türkçe karakterli alan adı link metninde punycode görünüyor (`şikayetvar.com` yerine `xn--ikayetvar-z2b.com`); tam adres `title` içinde doğru | Düzeltme planı doğrulaması | M2 planı: mobil etiket alan adını Unicode gösterir (Görev 3 testi) |
| A13 | Arayüz varsayılan bileşen görünümünde kaldı: renk ve durum işareti yok, açıklama metni kısaltılmadan gri bir duvar gibi duruyor, mobilde (390 px) başlık sütunu sağdaki bilgi yüzünden daralıyor, uygulama kodunda hiç geçiş ya da hareket yok. Neden: planlar davranışı tarif etti, görünümü etmedi; tasarım skill'leri kuruluydu ama planlar çağırmadı; görsel doğrulama yapılmadı | İlyas'ın geri bildirimi ve mimarın ekran görüntüsü incelemesi, 24 Kasım | Mobil arayüz Figma'dan yazılır (A15, `TASARIM.md`) |
| A14 | Fikir detay sayfasının yükleme metni liste sayfasınınki: "Fikirler yükleniyor…" | Ekran görüntüsü, 24 Kasım | Yok |

| A34 | K3 ekranları önceki tasarım diline benzemiyor, akış ham araç adlarını gösteriyor | İlyas, 25 Kasım (telefonda kronometre koşusundan sonra) | Figma'da D bölümü çizildi ve onaylandı; K4 planı ekranları yeniden yazar |
| A35 | Akıştaki cümleler ve karar özetleri telefonda, köprü metninden ve belge başlıklarından türetiliyor; rol dosyası biçimi değişirse özet sessizce kaybolur | Mimar, K4 planı | Kabul: özet çıkmazsa kart özetsiz çalışır. K4 Görev 7 çıkmayan belgeleri raporlar; sık oluyorsa özet köprüye (yapılandırılmış alan) taşınır |
| A36 | Rapor dosyalarında İlyas'ın Tailscale adresi ve kullanıcı klasörü yolu açık yazıyor (K3 raporu) | Genel kontrol, 25 Kasım | Depo özel kaldıkça risk düşük (adres yalnız tailnet içinde geçerli). Depo açılırsa geçmişten temizlenmeli; Code'a raporlara adres ve kişisel yol yazmaması söylenecek |
| A37 | Fikirler sekmesi hâlâ eski akışta ("Ajana ver", içe aktarma); fikir havuzu projelere bağlı değil | K3 kararı | K4'ten sonraki plan: fikirden "Ekibe ver", eski akışın kaldırılması |

## Kapatılan

| # | Konu | Neden kapandı |
|---|---|---|
| A17 | Figma bağlantısı ayda 20 çağrıyla sınırlıydı (Collab koltuğu) | 25 Kasım: `whoami` koltuğu Full (pro) gösteriyor; sınır geçerli değil |
| A29-A33 | K2 bulguları (test doğrulaması, ret olayları, commit kimliği, retry denetimi, arşivleme) | K2b'de yapıldı (rapor: bitti); gerçek koşuda `verify` aşaması çalıştı |
| A28 | Eski sert sınırlar köprü akışında yoktu | İlyas'ın kararı (25 Kasım): köprü üçüncü aktif projeyi reddeder, gerekçeyle aşılır. K3 Görev 1. "Tek araştırma" kuralı kalktı (kuyruk aynı anda tek koşu sağlıyor). "Ret = proje durur, yeniden yazdırma yok" şimdilik böyle kalıyor |
| A22 | Tailscale kurulumu | İlyas bilgisayara ve telefona kurdu; telefondan `/api/health` `ok` döndü (25 Kasım 18:34) |
| A23 | Köprü sert ölünce çocuk `claude` yaşıyordu | K2 Görev 1: Windows Job Object; ölçüm 148 ms |
| A24 | Kullanıcı eklenti, hook ve MCP'leri koşuya sızıyordu | K2 Görev 1: `--safe-mode --restricted --setting-sources "" --strict-mcp-config --disable-slash-commands`. Klasör dışına yazmayı yalnız `--restricted` durdurdu (Code buldu; plandaki bayraklar yetmiyordu) |
| A25 | `Agent` ve `ToolSearch` listede olmadan kullanılabiliyordu | K2 Görev 1: `--tools` ile koşuda yoklar |
| A26 | `SessionId` koşu bitince yazılıyor | `--resume` kullanılmıyor, bağlam `cikti/` ile taşınıyor; gerek kalmadı |
| A27 | Giriş düşünce anlaşılır ileti yoktu | K2 Görev 4-5: `LoginExpired` iletisi ve `retry` ucu |
| A21 | `claude -p` koşularının Max aboneliğiyle çalıştığı doğrulanmamıştı | K1 Görev 1 ve 7: `apiKeySource: "none"`, `subscriptionType: "max"`, gerçek araştırma koşusu 1 dk 37 sn, sınıra takılmadı. Uzun kullanımda sınır davranışı K2 koşularında izlenir |
| A16 | Proje şablonlarının içeriği (`web-saas.v1`, `mobile-app.v1`) | Yön değişikliğiyle düştü (25 Kasım): M3 iptal. Proje iskeleti K2'de şablon depo olarak ele alınır |
| A18 | Domain taşımasında saat hassasiyeti | M1'de çözüldü (`INTEGER` + `UtcMillisConverter`) |
| A19 | M1 raporundaki mimar soruları (kural sayfası metni, Park satırı, şema geçişi, denetim komutları) | M2 planı Görev 1 ve 2'ye girdi |
| A20 | M1 son incelemesinden ertelenenler | M2 planı Görev 2'ye girdi |
| A15 | Uygulama telefonda kullanılacak; mobil tasarım ve kapsam | Ekranların tamamı Figma'da (`Mobil v1`, `TASARIM.md`); KAPSAM onaylandı ve web uygulamasına ara verildi (İlyas, 24 Kasım); M1 planı: `docs/superpowers/plans/2026-11-24-m1-mobil-fikir-kapisi.md` |
| A1 | Kaynak linki `https://` gibi içi boş adresi kabul ediyor | `fc6ef39`: adres ayrıştırılabilir, şeması http(s) ve alan adı noktalı olmalı; boşluk içeren değer reddedilir. Doğrulama: düzeltme geri alınınca üç yeni test düşüyor, geri konunca 16/16 geçiyor. Eski kayıtlar okunurken yeniden doğrulanmadığı için görüntülenmeye devam eder |
| A2 | Kaynak linkleri alan adını göstermiyor, yalnızca "kaynak" yazıyor | `93b8e6a`: link metni alan adı (`www.` atılır), tam adres `title` içinde, `rel="noopener noreferrer"` duruyor. Ayrıştırılamayan adres "kaynak" olarak görünür |
| A6 | Süresi dolmuş dosya satırda "Dosya bekleniyor" görünüyor | Beklenen davranış: eski dosya geçersiz, yenisi bekleniyor |
| A3 | İnceleme sayfasındaki tarihler saat dilimi belirtmiyor; liste sayfası UTC kullanıyor | Bilinçli fark: saatli damgalar yerel saatle gösterilir (yerel araç), yalnız tarihli alanlar gün kaymasın diye UTC ile |
