# Açık konular

Bu dosyayı mimar (sohbet tarafındaki Claude) tutar. Uygulayan ajan değiştirmez; yeni bulguyu kendi raporuna yazar, mimar buraya taşır.

Son güncelleme: 24 Kasım 2026 (M1 bitti: 15 commit, `4c4f5f1`; telefona kuruldu; mimar golden'ları Figma ile karşılaştırdı)

## Açık

| # | Konu | Kaynak | Karar |
|---|---|---|---|
| A12 | Fikir yakalamada kaynak alanı ve ajan komutu yok. İlk üç fikir İlyas'ın isteğiyle tek seferlik betikle eklenir ve açıklama önekiyle ("[Mimar önerisi, …]") işaretlenir | İlyas'ın isteği, 24 Kasım | Ertelendi: fikir öneren ajan bir ürün özelliği olacaksa `ideas` tablosuna kaynak alanı ve yalnızca öneri yazan bir komut tasarıma girer. Karar ilk kullanımdan sonra |
| A16 | Proje şablonlarının içeriği repoda yok (`web-saas.v1`, `mobile-app.v1`): fazlar, adımlar, bitiş kriterleri | Flutter kapsam raporu, S7 | Mimar iki şablonu M3 planından önce JSON olarak yazar; mobil şablonu İlyas kendi deneyimiyle düzeltir |
| A17 | Figma bağlantısı ayda 20 çağrıyla sınırlı: plan Professional, ama İlyas'ın koltuğu Collab. Mimar ekranları okuyamıyor; A8'e eklenen son iki parça ("Hukuki görüş değildir" notu, Trendler bölümü) ekran görüntüsüyle doğrulanmadı. Uygulayan ajan da aynı hesapla bağlanıyorsa aynı sınıra takılır | Mimar, 24 Kasım | Ücretsiz yol: İlyas 21 ekran çerçevesini Figma'dan 2x PNG olarak dışa aktarır, `docs/flutter/ekranlar/` altına `A1.png`, `A2.png` … adlarıyla konur ve push edilir; M1'in ekran görevleri bu dosyalarla da yürür. Kalıcı yol: Admin > Members'tan koltuğu Dev ya da Full yapmak (Professional'da günde 200 çağrı) |
| A19 | M1 raporundaki mimar soruları | M1 raporu | **Kural sayfası (A4, C2):** Figma'ya geçilir: başlık durumu söyler ("Bu fikir havuzda yeni", "Araştırmada zaten bir fikir var", "Kabul edilmiş araştırma dosyası yok", "Bir projede {gün} gündür kanıt yok"), gövde tek paragraf (kalan süre + kuralın nedeni), K kod etiketi gösterilmez. Fark `docs/flutter/web-farklari.md` dosyasına yazılır. Gerekçe alanı açık gelir; "Gerekçeyle aş" boşken pasif kalır. **A10 Park etiketi:** etiket yalnız "Park"; tarih altında ayrı satırda "Yeniden bak: 12 Ocak 2027" (ek üretilmez). **Şema:** M2 ilk görevi `schemaVersion` 2, `onUpgrade` ve `drift_schema_v1.json`'dan geçiş testi; telefondaki veri korunur. **Denetim komutları:** önerilen desenler KURALLAR §3.1 ve §9.2'ye işlendi. Hepsi M2'nin ilk görevine girer |
| A20 | M1 son incelemesinden ertelenenler: bulunamadı eşlemesi tutarsız, eylem hatası gösterimi farklı, akışlar yalnız `Exception` yakalıyor, `nowProvider` ön plana dönüşte yenilenmiyor, bekleme çipi periyodik tik testi yok, `audit.sh` grep'in 2 çıkışını algılamıyor | M1 raporu | M2'nin ilk görevinde ortak hata eşlemesi ve `AppLifecycleState.resumed` ile `nowProvider` yenilemesi; geri kalanı aynı görevde küçük düzeltme |
| A18 | Domain taşımasında saat hassasiyeti: Drift'in `DateTime` sütunu saniye hassasiyetinde ve yerel saatle çalışıyor, web milisaniye UTC saklıyor | M1 planı yazılırken | M1'de `INTEGER` sütun + `UtcMillisConverter`; şema testi ham değeri denetler. KAPSAM §4 düzeltildi |

## Web dondurulduğu için bekleyen (24 Kasım)

Web uygulamasına ara verildi. Bu konular web kodunda düzeltilmez; mobilde karşılığı olan, ilgili dilimde ele alınır.

| # | Konu | Kaynak | Mobildeki karşılığı |
|---|---|---|---|
| A4 | `fos` repo kökü dışından çalıştırılınca hata veriyor ya da boş veritabanı açıyor | Dilim 2 raporu | Yok: mobilde `fos` yok |
| A5 | Arayüz ve komut satırı aynı anda aynı dosyaya işlem yaparsa nadir yarış; süresi dolmuş dosya kabul edilmiş görünebilir | Dilim 2 raporu | Yok: mobilde tek süreç; çift dokunma M1'de test edilir |
| A7 | Linux'ta `npm ci` geçmiyor; kilit dosyası Windows'ta üretildiği için platforma özgü paket eksik | Dilim 1 incelemesi | Yok |
| A8 | Dilim 2 gerçek bir fikirle uçtan uca kullanılmadı | Plan tanımı | M2'nin bitti ölçütü aynı şeyi ister: gerçek bir fikir telefonda uçtan uca |
| A9 | İlk kullanım notları: süre, doğrulayıcının geri çevirme sayısı, işe yaramayan bölüm | Dilim 2 planı | M2'nin ilk kullanım notları |
| A10 | Kaynak linki kuralı alan adında yalnızca nokta arıyor: `https://.`, `https://a.` ve `https://.com` kabul ediliyor | Düzeltme planı doğrulaması (plan "nokta içersin" demişti, kod plana uygun) | M2: `source_url.dart` taşınırken aynı davranış korunur, sıkılaştırma kararı orada verilir |
| A11 | Türkçe karakterli alan adı link metninde punycode görünüyor (`şikayetvar.com` yerine `xn--ikayetvar-z2b.com`); tam adres `title` içinde doğru | Düzeltme planı doğrulaması | M2: mobildeki kaynak etiketi alan adını Unicode gösterebilir; karar orada |
| A13 | Arayüz varsayılan bileşen görünümünde kaldı: renk ve durum işareti yok, açıklama metni kısaltılmadan gri bir duvar gibi duruyor, mobilde (390 px) başlık sütunu sağdaki bilgi yüzünden daralıyor, uygulama kodunda hiç geçiş ya da hareket yok. Neden: planlar davranışı tarif etti, görünümü etmedi; tasarım skill'leri kuruluydu ama planlar çağırmadı; görsel doğrulama yapılmadı | İlyas'ın geri bildirimi ve mimarın ekran görüntüsü incelemesi, 24 Kasım | Mobil arayüz Figma'dan yazılır (A15, `TASARIM.md`) |
| A14 | Fikir detay sayfasının yükleme metni liste sayfasınınki: "Fikirler yükleniyor…" | Ekran görüntüsü, 24 Kasım | Yok |

## Kapatılan

| # | Konu | Neden kapandı |
|---|---|---|
| A15 | Uygulama telefonda kullanılacak; mobil tasarım ve kapsam | Ekranların tamamı Figma'da (`Mobil v1`, `TASARIM.md`); KAPSAM onaylandı ve web uygulamasına ara verildi (İlyas, 24 Kasım); M1 planı: `docs/superpowers/plans/2026-11-24-m1-mobil-fikir-kapisi.md` |
| A1 | Kaynak linki `https://` gibi içi boş adresi kabul ediyor | `fc6ef39`: adres ayrıştırılabilir, şeması http(s) ve alan adı noktalı olmalı; boşluk içeren değer reddedilir. Doğrulama: düzeltme geri alınınca üç yeni test düşüyor, geri konunca 16/16 geçiyor. Eski kayıtlar okunurken yeniden doğrulanmadığı için görüntülenmeye devam eder |
| A2 | Kaynak linkleri alan adını göstermiyor, yalnızca "kaynak" yazıyor | `93b8e6a`: link metni alan adı (`www.` atılır), tam adres `title` içinde, `rel="noopener noreferrer"` duruyor. Ayrıştırılamayan adres "kaynak" olarak görünür |
| A6 | Süresi dolmuş dosya satırda "Dosya bekleniyor" görünüyor | Beklenen davranış: eski dosya geçersiz, yenisi bekleniyor |
| A3 | İnceleme sayfasındaki tarihler saat dilimi belirtmiyor; liste sayfası UTC kullanıyor | Bilinçli fark: saatli damgalar yerel saatle gösterilir (yerel araç), yalnız tarihli alanlar gün kaymasın diye UTC ile |
