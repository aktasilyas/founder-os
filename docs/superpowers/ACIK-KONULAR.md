# Açık konular

Bu dosyayı mimar (sohbet tarafındaki Claude) tutar. Uygulayan ajan değiştirmez; yeni bulguyu kendi raporuna yazar, mimar buraya taşır.

Son güncelleme: 24 Kasım 2026

## Açık

| # | Konu | Kaynak | Karar |
|---|---|---|---|
| A1 | Kaynak linki `https://` gibi içi boş adresi kabul ediyor | Dilim 2 planındaki iskelet testi (plan hatası) | Düzeltme planı, Görev 1 |
| A2 | Kaynak linkleri alan adını göstermiyor, yalnızca "kaynak" yazıyor | Dilim 2 raporu | Düzeltme planı, Görev 2 |
| A4 | `fos` repo kökü dışından çalıştırılınca hata veriyor ya da boş veritabanı açıyor | Dilim 2 raporu | Dilim 4'e ertelendi: devir skill'i aracı başka repodan çağıracak, o zaman gerekli |
| A5 | Arayüz ve komut satırı aynı anda aynı dosyaya işlem yaparsa nadir yarış; süresi dolmuş dosya kabul edilmiş görünebilir | Dilim 2 raporu | Ertelendi: tek kullanıcı, K3 güvende. Ürünleşmede yeniden bakılır |
| A7 | Linux'ta `npm ci` geçmiyor; kilit dosyası Windows'ta üretildiği için platforma özgü paket eksik | Dilim 1 incelemesi | Ertelendi: CI ya da ikinci işletim sistemi gelince |
| A8 | Dilim 2 gerçek bir fikirle uçtan uca kullanılmadı | Plan tanımı | İlyas'ta. 24 saat kuralı nedeniyle istisnasız en erken, fikrin havuza girişinden bir gün sonra |
| A9 | İlk kullanım notları: süre, doğrulayıcının geri çevirme sayısı, işe yaramayan bölüm | Dilim 2 planı | İlyas'ta. Dilim 3 planından önce skill'i düzeltmek için kullanılacak |

## Kapatılan

| # | Konu | Neden kapandı |
|---|---|---|
| A6 | Süresi dolmuş dosya satırda "Dosya bekleniyor" görünüyor | Beklenen davranış: eski dosya geçersiz, yenisi bekleniyor |
| A3 | İnceleme sayfasındaki tarihler saat dilimi belirtmiyor; liste sayfası UTC kullanıyor | Bilinçli fark: saatli damgalar yerel saatle gösterilir (yerel araç), yalnız tarihli alanlar gün kaymasın diye UTC ile |
