# Açık konular

Bu dosyayı mimar (sohbet tarafındaki Claude) tutar. Uygulayan ajan değiştirmez; yeni bulguyu kendi raporuna yazar, mimar buraya taşır.

Son güncelleme: 25 Kasım 2026 (yön değişikliği: ajan takımı; K1 planı yazıldı)

## Açık

| # | Konu | Kaynak | Karar |
|---|---|---|---|
| A12 | Fikir yakalamada kaynak alanı ve ajan komutu yok. İlk üç fikir İlyas'ın isteğiyle tek seferlik betikle eklenir ve açıklama önekiyle ("[Mimar önerisi, …]") işaretlenir | İlyas'ın isteği, 24 Kasım | Ertelendi: fikir öneren ajan bir ürün özelliği olacaksa `ideas` tablosuna kaynak alanı ve yalnızca öneri yazan bir komut tasarıma girer. Karar ilk kullanımdan sonra |
| A17 | Figma bağlantısı ayda 20 çağrıyla sınırlı (İlyas'ın koltuğu Collab) | Mimar, 24 Kasım | Çerçeveler PNG olarak `docs/flutter/ekranlar/` altında; mimar ve uygulayan ajan oradan çalışır. A8'in son iki parçası PNG'de doğrulandı. Figma değişirse PNG'ler yeniden dışa aktarılır. Kalıcı çözüm: koltuğu Dev ya da Full yapmak |
| A21 | `claude -p` koşularının Max aboneliğiyle, API anahtarı olmadan çalıştığı ve sınırlarının köprü kullanımına yettiği İlyas'ın makinesinde doğrulanmadı | Tasarım, 25 Kasım | K1 Görev 1 dener; tutmazsa iş durur ve tasarım yeniden ele alınır. Görev 7 kullanım gözlemini rapora yazar |
| A22 | Tailscale bilgisayarda ve telefonda kurulu değil; köprüye telefondan erişim buna bağlı | Tasarım, 25 Kasım | İlyas kurar (K1 Görev 7 sonundaki adımlar). K3'ten önce bitmeli |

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
| A16 | Proje şablonlarının içeriği (`web-saas.v1`, `mobile-app.v1`) | Yön değişikliğiyle düştü (25 Kasım): M3 iptal. Proje iskeleti K2'de şablon depo olarak ele alınır |
| A18 | Domain taşımasında saat hassasiyeti | M1'de çözüldü (`INTEGER` + `UtcMillisConverter`), M2'de korundu |
| A19 | M1 raporundaki mimar soruları (kural sayfası metni, Park satırı, şema geçişi, denetim komutları) | M2 planı Görev 1 ve 2'ye girdi |
| A20 | M1 son incelemesinden ertelenenler | M2 planı Görev 2'ye girdi |
| A15 | Uygulama telefonda kullanılacak; mobil tasarım ve kapsam | Ekranların tamamı Figma'da (`Mobil v1`, `TASARIM.md`); KAPSAM onaylandı ve web uygulamasına ara verildi (İlyas, 24 Kasım); M1 planı: `docs/superpowers/plans/2026-11-24-m1-mobil-fikir-kapisi.md` |
| A1 | Kaynak linki `https://` gibi içi boş adresi kabul ediyor | `fc6ef39`: adres ayrıştırılabilir, şeması http(s) ve alan adı noktalı olmalı; boşluk içeren değer reddedilir. Doğrulama: düzeltme geri alınınca üç yeni test düşüyor, geri konunca 16/16 geçiyor. Eski kayıtlar okunurken yeniden doğrulanmadığı için görüntülenmeye devam eder |
| A2 | Kaynak linkleri alan adını göstermiyor, yalnızca "kaynak" yazıyor | `93b8e6a`: link metni alan adı (`www.` atılır), tam adres `title` içinde, `rel="noopener noreferrer"` duruyor. Ayrıştırılamayan adres "kaynak" olarak görünür |
| A6 | Süresi dolmuş dosya satırda "Dosya bekleniyor" görünüyor | Beklenen davranış: eski dosya geçersiz, yenisi bekleniyor |
| A3 | İnceleme sayfasındaki tarihler saat dilimi belirtmiyor; liste sayfası UTC kullanıyor | Bilinçli fark: saatli damgalar yerel saatle gösterilir (yerel araç), yalnız tarihli alanlar gün kaymasın diye UTC ile |
