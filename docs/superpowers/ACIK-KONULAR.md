# Açık konular

Bu dosyayı mimar (sohbet tarafındaki Claude) tutar. Uygulayan ajan değiştirmez; yeni bulguyu kendi raporuna yazar, mimar buraya taşır.

Son güncelleme: 24 Kasım 2026 (Flutter kapsamı ve kuralları yazıldı, `0746193`; mobil ekranların tamamı Figma'da; KAPSAM İlyas'ın onayını bekliyor)

## Açık

| # | Konu | Kaynak | Karar |
|---|---|---|---|
| A4 | `fos` repo kökü dışından çalıştırılınca hata veriyor ya da boş veritabanı açıyor | Dilim 2 raporu | Dilim 4'e ertelendi: devir skill'i aracı başka repodan çağıracak, o zaman gerekli |
| A5 | Arayüz ve komut satırı aynı anda aynı dosyaya işlem yaparsa nadir yarış; süresi dolmuş dosya kabul edilmiş görünebilir | Dilim 2 raporu | Ertelendi: tek kullanıcı, K3 güvende. Ürünleşmede yeniden bakılır |
| A7 | Linux'ta `npm ci` geçmiyor; kilit dosyası Windows'ta üretildiği için platforma özgü paket eksik | Dilim 1 incelemesi | Ertelendi: CI ya da ikinci işletim sistemi gelince |
| A8 | Dilim 2 gerçek bir fikirle uçtan uca kullanılmadı | Plan tanımı | Üç aday hazır: `docs/fikir-adaylari/2026-11-24-ilk-uc-fikir.md`. İlyas'ta: adayları havuza aldırmak, 24 saat sonra birini araştırmaya almak |
| A9 | İlk kullanım notları: süre, doğrulayıcının geri çevirme sayısı, işe yaramayan bölüm | Dilim 2 planı | İlyas'ta. Dilim 3 planından önce skill'i düzeltmek için kullanılacak |
| A10 | Kaynak linki kuralı alan adında yalnızca nokta arıyor: `https://.`, `https://a.` ve `https://.com` kabul ediliyor | Düzeltme planı doğrulaması (plan "nokta içersin" demişti, kod plana uygun) | Ertelendi: amaç içi boş yer tutucuyu reddetmekti, o sağlandı. Gerçek bir araştırma dosyasında görülürse sıkılaştırılır |
| A11 | Türkçe karakterli alan adı link metninde punycode görünüyor (`şikayetvar.com` yerine `xn--ikayetvar-z2b.com`); tam adres `title` içinde doğru | Düzeltme planı doğrulaması | Ertelendi: görsel kusur, kaynakların çoğu ASCII alan adı kullanıyor. İlk kullanımda rahatsız ederse düzeltilir |
| A12 | Fikir yakalamada kaynak alanı ve ajan komutu yok. İlk üç fikir İlyas'ın isteğiyle tek seferlik betikle eklenir ve açıklama önekiyle ("[Mimar önerisi, …]") işaretlenir | İlyas'ın isteği, 24 Kasım | Ertelendi: fikir öneren ajan bir ürün özelliği olacaksa `ideas` tablosuna kaynak alanı ve yalnızca öneri yazan bir komut tasarıma girer. Karar ilk kullanımdan sonra |
| A13 | Arayüz varsayılan bileşen görünümünde kaldı: renk ve durum işareti yok, açıklama metni kısaltılmadan gri bir duvar gibi duruyor, mobilde (390 px) başlık sütunu sağdaki bilgi yüzünden daralıyor, uygulama kodunda hiç geçiş ya da hareket yok. Neden: planlar davranışı tarif etti, görünümü etmedi; tasarım skill'leri kuruluydu ama planlar çağırmadı; görsel doğrulama yapılmadı | İlyas'ın geri bildirimi ve mimarın ekran görüntüsü incelemesi, 24 Kasım | Arayüz dilimi planlanacak; yön İlyas'ın seçimi. Üç skill eklendi (`animate`, `baseline-ui`, `vercel-react-view-transitions`). Mimar bundan sonra her arayüz planını sandbox'ta ekran görüntüsüyle doğrular |
| A14 | Fikir detay sayfasının yükleme metni liste sayfasınınki: "Fikirler yükleniyor…" | Ekran görüntüsü, 24 Kasım | Arayüz dilimine dahil |
| A15 | Uygulama telefonda kullanılacak. Mobil öncelikli tasarımın ilk yönü (v0) Figma'da: https://www.figma.com/design/mKBkVjVj1L3Snc8WACw0YW (dört ekran: Fikirler, Fikir yakala, Fikir detayı ve araştırma dosyası, 24 saat kuralı sayfası; yerel bileşenler ve `Renk` değişken koleksiyonu) | İlyas'ın isteği, 24 Kasım | İlyas yerel Flutter uygulamasını seçti (24 Kasım). Ekranların tamamı Figma'da çizildi (sayfa `Mobil v1`; A1-A10, B1-B8, C1-C3; devir `docs/flutter/TASARIM.md`). Kapsam ve kurallar yazıldı (`0746193`), mimarın yanıtları `docs/flutter/KAPSAM.md` §0'da. **Bekleyen: İlyas'ın KAPSAM onayı** ve web uygulaması kararı (§8: dondur ya da paralel sürdür; mimarın önerisi dondurmak). Onaydan sonra mimar M1 planını yazar; ondan önce Flutter kodu yazılmaz, `flutter create` çalıştırılmaz. Uygulama notları: yazı tipi Plus Jakarta Sans repoda barındırılır (`next/font/local`); Türkçede "fi" bitişik harfi i'nin noktasını yuttuğu için kapatılır (`font-variant-ligatures: no-common-ligatures`); durum renkleri Figma'daki `durum/*` değişkenlerinden CSS değişkenlerine taşınır |
| A16 | Proje şablonlarının içeriği repoda yok (`web-saas.v1`, `mobile-app.v1`): fazlar, adımlar, bitiş kriterleri | Flutter kapsam raporu, S7 | Mimar iki şablonu M3 planından önce JSON olarak yazar; mobil şablonu İlyas kendi deneyimiyle düzeltir |
| A17 | Figma bağlantısının çağrı limiti doldu (Starter plan, 24 Kasım). A8'e eklenen son iki parça ("Hukuki görüş değildir" notu, Trendler bölümü) yapı olarak doğrulandı, ekran görüntüsüyle doğrulanamadı | Mimar, 24 Kasım | Limit açılınca mimar A8'in görüntüsünü alıp kontrol eder. O zamana kadar Figma'da yeni düzenleme yapılamaz; İlyas dosyayı kendi açıp bakabilir |

## Kapatılan

| # | Konu | Neden kapandı |
|---|---|---|
| A1 | Kaynak linki `https://` gibi içi boş adresi kabul ediyor | `fc6ef39`: adres ayrıştırılabilir, şeması http(s) ve alan adı noktalı olmalı; boşluk içeren değer reddedilir. Doğrulama: düzeltme geri alınınca üç yeni test düşüyor, geri konunca 16/16 geçiyor. Eski kayıtlar okunurken yeniden doğrulanmadığı için görüntülenmeye devam eder |
| A2 | Kaynak linkleri alan adını göstermiyor, yalnızca "kaynak" yazıyor | `93b8e6a`: link metni alan adı (`www.` atılır), tam adres `title` içinde, `rel="noopener noreferrer"` duruyor. Ayrıştırılamayan adres "kaynak" olarak görünür |
| A6 | Süresi dolmuş dosya satırda "Dosya bekleniyor" görünüyor | Beklenen davranış: eski dosya geçersiz, yenisi bekleniyor |
| A3 | İnceleme sayfasındaki tarihler saat dilimi belirtmiyor; liste sayfası UTC kullanıyor | Bilinçli fark: saatli damgalar yerel saatle gösterilir (yerel araç), yalnız tarihli alanlar gün kaymasın diye UTC ile |
