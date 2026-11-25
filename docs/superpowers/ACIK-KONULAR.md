# Açık konular

Bu dosyayı mimar (sohbet tarafındaki Claude) tutar. Uygulayan ajan değiştirmez; yeni bulguyu kendi raporuna yazar, mimar buraya taşır.

Son güncelleme: 25 Kasım 2026, 17:50 (K2 bitti, rapor okundu)

## Açık

| # | Konu | Kaynak | Karar |
|---|---|---|---|
| A12 | Fikir yakalamada kaynak alanı ve ajan komutu yok. İlk üç fikir İlyas'ın isteğiyle tek seferlik betikle eklenir ve açıklama önekiyle ("[Mimar önerisi, …]") işaretlenir | İlyas'ın isteği, 24 Kasım | Ertelendi: fikir öneren ajan bir ürün özelliği olacaksa `ideas` tablosuna kaynak alanı ve yalnızca öneri yazan bir komut tasarıma girer. Karar ilk kullanımdan sonra |
| A17 | Figma bağlantısı ayda 20 çağrıyla sınırlı (İlyas'ın koltuğu Collab) | Mimar, 24 Kasım | Çerçeveler PNG olarak `docs/flutter/ekranlar/` altında; mimar ve uygulayan ajan oradan çalışır. A8'in son iki parçası PNG'de doğrulandı. Figma değişirse PNG'ler yeniden dışa aktarılır. Kalıcı çözüm: koltuğu Dev ya da Full yapmak |
| A22 | Tailscale bilgisayarda ve telefonda kurulu değil; köprüye telefondan erişim buna bağlı | Tasarım, 25 Kasım | İlyas kurar (K1 Görev 7 sonundaki adımlar). K3'ten önce bitmeli |
| A28 | Eski sert sınırlar (tek araştırma, en çok iki aktif proje, gerekçeli aşma) köprü akışında yok; köprü yalnız "aynı anda tek koşu" uygular. Kapıda ret projeyi durdurur, "düzeltip yeniden yaz" yolu yok | Mimar, K2 planı yazılırken | İlyas'a sorulacak: sınırlar köprüye mi taşınsın, telefonda mı kalsın. K3'ten önce karar |
| A29 | Birleştirme kapısında testlerin geçtiğini kimse doğrulamıyor: inceleyici komut çalıştıramıyor, telefondaki İlyas da çalıştıramaz. K2 denemesinde Code elle koştu | K2 raporu, soru 15 | Köprü, inceleme aşamasından önce geliştirme dalında `flutter analyze` ve `flutter test`'i kendisi koşar, sonucu olay ve `cikti/dogrulama.md` olarak yazar; kırmızıysa iş `failed` olur, kapıya gelmez. K2b planı |
| A30 | Reddedilen araç çağrıları olay akışında görünmüyor (yalnız Claude'un yerel oturum kaydında) | K2 raporu, soru 15 | Ayrıştırıcı `system/permission_denied` satırını `tool` olayı "Reddedildi: …" olarak yazar. K2b planı |
| A31 | Köprünün attığı commit'ler makinenin kimliğiyle (`aktasilyas`) atılıyor; İlyas'ın kendi commit'lerinden ayırt edilemiyor | K2 raporu, soru 6 | Köprü her zaman "Founder OS" kimliğiyle commit atar. K2b planı |
| A32 | Kirli ağaçta `retry` `201` dönüp yeni iş hemen düşüyor | K2 raporu, soru 11 | Uç önceden denetler, `409` ve açıklama döner. K2b planı |
| A33 | K1'den kalma deneme kayıtları (`deneme`, `k2-surec-deneme`; biri bozuk karakterli, biri kapısız `awaitingDecision`) ve `not-defteri` telefondaki listede görünecek; silme ucu yok | K2 raporu | K2b: `DELETE /api/projects/{id}` yalnız kaydı arşivler (olaylar silinmez), klasöre dokunmaz. Klasörü İlyas siler |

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

## Kapatılan

| # | Konu | Neden kapandı |
|---|---|---|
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
