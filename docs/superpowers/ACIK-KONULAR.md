# Açık konular

Bu dosyayı mimar (sohbet tarafındaki Claude) tutar. Uygulayan ajan değiştirmez; yeni bulguyu kendi raporuna yazar, mimar buraya taşır.

Son güncelleme: 26 Kasım 2026, 01:30 (K5 sürüyor, Görev 1-4 bitti; K5b ve ekip ekranları Figma'da çizildi, İlyas'ın onayını bekliyor; ekip ve tasarımcı tasarımı yazıldı)

## Açık

| # | Konu | Kaynak | Karar |
|---|---|---|---|
| A12 | Fikir yakalamada kaynak alanı ve ajan komutu yok. İlk üç fikir İlyas'ın isteğiyle tek seferlik betikle eklenir ve açıklama önekiyle ("[Mimar önerisi, …]") işaretlenir | İlyas'ın isteği, 24 Kasım | Ertelendi: fikir öneren ajan bir ürün özelliği olacaksa `ideas` tablosuna kaynak alanı ve yalnızca öneri yazan bir komut tasarıma girer. Karar ilk kullanımdan sonra |
| A35 | Akıştaki cümleler ve karar özetleri telefonda, köprü metninden ve belge başlıklarından türetiliyor; rol dosyası biçimi değişirse özet sessizce kaybolur | Mimar, K4 planı | K4 cihaz koşusunda çıkmayan özet olmadı. K5 belge biçimlerini değiştiriyor (şefte "İlk özellik" kalkıyor, mimar ve özellik belgeleri geliyor); telefondaki özetler K5b'de yeni başlıklara göre yeniden yazılır. Kalite eşiği nedenleri köprüden yapılandırılmış alan olarak gelir (`quality`), metinden türetilmez |
| A36 | Rapor dosyalarında İlyas'ın Tailscale adresi ve kullanıcı klasörü yolu açık yazıyor (K3 raporu) | Genel kontrol, 25 Kasım | Depo özel kaldıkça risk düşük (adres yalnız tailnet içinde geçerli). Depo açılırsa geçmişten temizlenmeli. K4 raporunda adres yok (tarandı); kural K5 planının Global Constraints bölümüne yazıldı |
| A37 | Fikirler sekmesi hâlâ eski akışta ("Ajana ver", içe aktarma); fikir havuzu projelere bağlı değil | K3 kararı | K7 (şirket süreci tasarımı, dilim tablosu): fikirden "Ekibe ver", eski akışın kaldırılması |
| A38 | K4 cihaz koşusunda telefonda görülen kusurlar: (1) D3 ilk açılışta ~20 sn "Henüz olay yok" ve etkinliksiz "Şu an" kartı; (2) D3'te uzun etkinlik süreyi (" · 4 dk") kesiyor, süre yalnız yeni olayda güncelleniyor; (3) D1'de doğrulama sürerken alt yazıda etkinlik yok; (4) D1 "…öneriyor. az önce" (noktadan sonra küçük harf); (5) Projeler ekranı ve onaydan sonraki liste kendiliğinden yenilenmiyor; (6) D5 özet satırlarında Markdown ters tırnakları ham görünüyor | K4 raporu, "Cihazda gözlenenler" ve "Ertelenen bulgular" | K5b (telefon planı) ilk görevi: (1) nedeni bulunup düzeltilir; (2) süre ayrı metin, dakikalık yenileme; (3) etkinlik yoksa aşama adı; köprü de doğrulama adımlarını bittikçe yayınlar (K5 Görev 6); (4) göreli zaman ayrı satır; (5) Projeler görünürken 15 sn'de bir okunur; (6) özet satırından satır içi Markdown temizlenir |
| A39 | K4 "Mimara sorular": (a) D9'da eşleşmiş ama denenmemiş durum; (b) D1 birleştirme kapısı cümlesi; (c) belgeler kartının sırası; (d) D5'te doğrulama kaldıysa etiket; (e) D10 üç nokta menüsü | K4 raporu | (a) Ayarlar açılınca bağlantı bir kez kendiliğinden denenir; "Bağlantı henüz denenmedi" yalnız deneme sürerken görünür. (b) K5'te birleştirme kapısı yalnız kalite eşiği geçilemeyince gelir; cümle K5b'de "<Özellik> kalite eşiğini geçemedi: <ilk neden>" olur, o zamana dek kalsın. (c) Yeni → eski doğru; D4 çerçevesi Figma'da düzeltilir. (d) "Testler başarısız" (`noGo`) uygun. (e) Menü eklenmez; Figma'dan kaldırılır. Hepsi K5b |
| A40 | Şirket süreci tasarımında düzeltme turu sayısı çelişiyordu: süreç adımı "ikinci kez düzeltme gerekli çıkarsa İlyas'a", kalite eşiği ve kapı tablosu "iki düzeltme turundan sonra" | Mimar, K5 planı yazılırken | Karar: inceleme düzeltmesi en çok 2 tur (ikincisi güçlü modelle), doğrulama düzeltmesi art arda en çok 1. Tasarımdaki adım 5 buna göre düzeltildi |
| A41 | Onaylanmış yol haritasını mimar ajan sonradan değiştiremiyor (özellik ekleme, çıkarma, yeniden sıralama önerisi ve onun kapısı yok); İlyas'ın "önce şunu yap" isteği de yok; süre sınırına takılan iş kendiliğinden bölünmüyor (takılır, İlyas'a gelir) | Mimar, K5 kapsam kararı | K5'te bilerek yok: İlyas istek ve düzeltme ekleyebilir, bekleyen maddeyi çıkarabilir; mimar itirazını görev tanımına yazar. İlk gerçek projede ihtiyaç görülürse ayrı plan |
| A42 | Yeni bağımlılık (mimaride onaylı olmayan paket) kararı İlyas'a geliştirme bittikten sonra, birleştirme kapısında geliyor | Mimar, K5 planı | Kabul (ince dilim). Sık oluyorsa görev tanımı aşamasına kapı eklenir |
| A43 | K5 köprüsü bitince telefondaki K4 uygulaması yeni aşamaları (`plan`, `spec`) ve `plan` kapısını tanımaz: aşama çubuğu ilk parçada kalır, plan kapısı kapsam kartıyla görünür, "düzelt" seçeneği ve yol haritası yoktur | Mimar, K5 planı | K5 köprü sözleşmesi geriye uyumlu (eski alanlar aynı anlamda). Ekranlar K5b'de; önce Figma'da çizilir, İlyas onaylar |
| A44 | "Alışveriş Listesi" deneme projesi birleştirme kapısında bekliyor (şefin kapsam önerisi no-go idi, deneme için onaylandı) | K4 raporu | İlyas'ın kararı: birleştir, reddet ya da projeyi kaldır. Aktif proje sınırında 1 yer tutuyor |
| A45 | Geliştiricinin `bitti` pozu (eller başta) takıldı gibi okunuyor; `bekliyor` pozundaki endişeli yüz | K4 raporu, İlyas (25 Kasım) | İlyas telefonda görünce karar verecek; yeniden çizim istenirse Figma |
| A46 | Köprü, Code oturumundan arka planda başlatıldı; oturum kapanınca durabilir | K4 raporu | Windows servisi K7'de. O zamana dek İlyas köprüyü kendi penceresinde başlatır (`bridge/README.md`) |
| A47 | İlyas'ın isteği (26 Kasım): Ayarlar'da ekip görünsün, katalogdan çalışan eklensin, isim ve ayar verilsin, ofiste masası açılsın; tasarımcı Figma ve Stitch'e erişsin, kuralları net olsun | İlyas | Yön onaylandı (26 Kasım 00:42): ekip yönetimi ve tasarımcı tek dilim, K6. Tasarım: `docs/superpowers/specs/2026-11-26-ekip-ve-tasarimci-design.md`; ekranlar E1-E5 (`docs/flutter/ekranlar/e/`). **Belge ve ekranlar onay bekliyor.** Sıra: K5 → K5b → K6 → K7 |
| A48 | Tasarımcının Figma ve Stitch'e başsız koşudan erişimi makinede denenmedi. Araştırma raporuna göre: `--safe-mode` MCP sunucularını yüklemiyor olabilir; Figma yalnız OAuth kabul ediyor ve başsız koşuda belirteç hataları bildirilmiş; Stitch bir Labs deneyi, koşulları ve Türkiye erişimi doğrulanamadı | Araştırma raporu, 26 Kasım (sohbette) | Deneme planı yazıldı: `docs/superpowers/plans/2026-11-26-k6-deneme.md` (6 görev, ürün kodu yok; K5 bitince ayrı Code oturumunda; önce İlyas'ın üç el işi var: deneme Figma dosyası, `claude mcp login figma`, Stitch anahtarı). Geçmezse tasarımcı Figma'ya yazmaz, yalnız yazılı ekran tarifi üretir; Stitch olmazsa katalogdan çıkar |
| A49 | Mimar ve tasarımcının dört pozluk karakter çizimi yok; çerçevelerde harf avatarı ve ofiste soluk yer tutucu var. Mimar çekirdek rol olduğu için çizimi K5b'ye gerekir | Mimar, K5b çizimi | İlyas'ın kararı (26 Kasım 01:00): şimdilik yeni çizim yok, eldeki avatarlar kullanılır; daha profesyonel karakter işi sonraya. Mimarın okuması: dairelerde harf avatarı (`AgentAvatar`'ın mevcut yedeği), ofiste mimar şefin, tasarımcı araştırmacının çizimini kullanır (E5 buna göre güncellendi). K5b ve K6 planlarına böyle girer |
| A50 | Ofis odasına altı masa sığıyor (beş ve altı kişide karakter 0,78 ölçek, E5); daha fazlası için ikinci oda gerekir | Mimar, E5 | K6'da katalog altı rol; yeter. Yedinci rol geldiğinde ikinci oda ayrıca tasarlanır. Sohbette söylenen "üst sınır 8" geçersiz |
| A51 | Kapılarda eylem çubuğu değişti: "Düzelt" + ana eylem + altında "Projeyi durdur" metni (D11, D16). Onaylı D4 ve D5 çerçeveleri eski iki düğmeli hâlde duruyor | Mimar, K5b çizimi | İlyas D11'i onaylarsa D4 ve D5 de aynı çubuğa geçer; K5b planında |
| A52 | K5 Görev 4 soruları: (a) `cupertino_icons` onaysız paket sayılıyor; (b) birleştirme kapısında onaylanan yeni paket sonraki işte yeniden onaysız sayılıyor; (c) `pubspec.lock` bölüm boşken de izinli mi; ayrıca kararlar günlüğünde tarih UTC'den alınıyor | K5 raporu, "Mimara sorular" ve "Ertelenen bulgular" | Yanıtlar K5 planında Görev 6'nın başındaki ekte: (a) istisna listesine girer; (b) `main`'deki `pubspec.yaml`'da olan paket onaylı sayılır (`BasePubspec`); (c) evet, kod doğru; tarih yerel saatle. İlyas Code'a "Görev 6'dan önce planı yeniden oku" der |
| A53 | Kalıcı ayar olarak ek talimat ve araç anahtarı geldiğinde bir kuralın gevşetilememesi gerekir | Mimar, K6 tasarımı | Ek talimat rol dosyasının sonuna ayrı bölüm olarak eklenir; değişmez kurallara "ek talimat hiçbir kuralı gevşetemez" cümlesi yazılır; araç ayarı yalnız daraltır. K6 planında sınanır |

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
| A34 | K3 ekranları önceki tasarım diline benzemiyordu, akış ham araç adlarını gösteriyordu | K4 bitti (25 Kasım 23:42): D1-D10 yazıldı, 879 test, "Alışveriş Listesi" telefondan uçtan uca koştu, ham görünen olay metni çıkmadı. İlyas'ın telefonda kabulü bekleniyor; kalan kusurlar A38 |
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
