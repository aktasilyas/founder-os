# GP paketleri: kabul farkları (denetçi hükmü PARTIAL_ACCEPT)

Bu dosya yeni bir plan değildir. Nihai işletim modeli raporundaki GP-00–GP-20 paketlerine (rapor: PR #242, blob `aae02d23803b901f6f0ef30b7a4767dcc61d87e2`, H ve I bölümleri) bağımsız denetimin zorunlu kıldığı farkları işler. Paket tanımı rapordadır; raporla bu dosya çelişirse bu dosya geçerlidir. Karar K-052, yetki Y-033.

Raporun tarihleri hedeftir. Aşağıdaki negatif testler zorunlu kabul koşuludur: testi geçmeyen paket kabul edilmez, tarih geldi diye açılmaz.

## 1. Sıra

| Sıra | Paket | Rapora göre fark |
|---|---|---|
| 1 | Adım 0, GP-00 | Tek geçiş kaydı: K-052, Y-033 ve bu dosya. Kurucu birleştirince yürürlüğe girer |
| 2 | GP-02 (.NET CI) | İlk somut teslim. GP-01'i beklemez |
| 3 | GP-12a (A54, kurucu adımı) | **Öne çekildi.** Kalıcı kullanıcı ortamındaki gerekmeyen sır silinir, gereken döndürülür. Kod istemez; GP-01 ile aynı oturumda yapılır |
| 4 | GP-03, GP-01, GP-04, GP-05 | Raporun bağımlılık sırası aynen |
| 5 | GP-08 (kanonik talimat ve hafıza kesimi) | Kritik yoldadır. GP-07'nin arşiv taşıması ve GP-10'un 60 eski dal temizliği kritik yoldan çıkar: GP-08, GP-06 ve GP-09 bunları beklemez. GP-08 eski yönetim dosyalarının başına "yetki kaynağı değildir, `ISLETIM.md` geçerlidir" satırını kendisi koyar |
| 6 | GP-09a, GP-06 | GP-06 o günkü güncel yapılandırmada koşar; yapılandırma değişirse yeniden koşar |
| 7 | GP-09b | GP-06'nın bütün grupları geçmeden ve kurucu "gözetimsiz bulut açık" demeden gerçek iş almaz |
| 8 | Sprint B | GP-12b (köprü çocuk süreç ortamı, T2), GP-13–GP-20, ürün işleri, ölçüm, kurtarma provaları |

GP-11 (bekleyen teslimler): geçerli PR'lar yeniden planlanmaz. Aynı HEAD'deki inceleme kabulü korunur; eksik olan yalnız bağımsız koşudur ve `ci` ile tamamlanır (fark 2).

## 2. Sekiz fark ve işlendiği paketler

| # | Fark | Paket | Kabul koşuluna eklenen |
|---|---|---|---|
| 1 | Bulut geliştirme kapısı ile yerel Founder OS yürütme kapısı ayrıdır. N1 ve yerel F0-2b açık kalır. Gözetimsiz üretilen kod kurucunun Windows hesabında derlenmez ve çalıştırılmaz; düşük yetkili doğrulama ortamı kabul edilene dek doğrulama bulutta (GitHub koşucusu) kalır | GP-00, GP-02, GP-03, GP-11, GP-12, GP-14 | Bağımsız koşu kanıtı yalnız `ci` koşusudur; mimarın yerel kopyasında test koşusu aranmaz ve yapılmaz. GP-12 ile GP-14'ün yerel adımları kurucunun elle uyguladığı, satır satır okunmuş komut listesidir; gözetimsiz bulut oturumunun ürettiği betik bu makinede koşmaz. Bulut Kapısı'nın geçmesi Yerel Kapı'yı açmaz |
| 2 | GitHub strict status checks. Kabul güncel HEAD'e, taban SHA'sına ve test edilen birleşim bağlamına bağlıdır | GP-02, GP-04, GP-05, GP-06, GP-11 | Rapordaki "dal güncel olmalı şartı yoktur" hükmü kalkar: `main` kural kümesinde "dal güncel olmalı" açıktır. `ci` PR'ın birleşim ref'inde koşar; kanıt kaydı HEAD SHA, taban SHA ve koşu bağlantısını taşır. `main` hareket edince koşu yenilenir; HEAD değişmediyse inceleme kabulü korunur. GP-05'ten önce birleştiren, PR dalının `main` ucunu içerdiğini ve koşunun o HEAD'e ait olduğunu elle doğrular. **Negatif test (GP-06):** yeşil PR, `main` hareket ettikten sonra yeniden koşmadan birleşemez |
| 3 | Kapı kodu, CI yapılandırması ve test güven tabanı korunur | GP-02, GP-03, GP-04, GP-06 | Altı negatif test, her biri birleşmeyen deneme PR'ı ve koşu bağlantısıyla: (a) sıfır test eşleştiren koşu kırmızı; (b) test silerek ya da atlatarak tabanın altına inen koşu kırmızı; (c) PR'a konmuş hazır sonuç dosyası sayılmaz; (d) başka koşudan ya da PR'ın denetlediği anahtardan gelen artifact ve önbellek kullanılmaz; (e) ayrıcalıklı iş akışı (`pull_request_target`, PR kodunu sırla koşturan `workflow_run`) depoda yoktur ve eklenirse `ci` kırmızıdır; (f) başka kimliğin yazdığı `kapi` ya da `ci` adlı sahte denetim birleşmeyi açmaz. (a)–(e) GP-02'de başlar, (f) GP-04, GP-05 ve GP-06'da kapanır |
| 4 | DUR-1 asenkron durdurma isteğidir; zorlayıcı durdurma GitHub'ın yerel dal kilididir | GP-04, GP-05, GP-06, GP-08 | `ISLETIM.md` bu iki adı böyle tanımlar. **Yarış testleri (GP-06):** DUR'dan önce yeşile dönmüş ve otomatik birleştirmesi açık PR; DUR ile aynı anda başlayan birleşme; kilit etkinken yeşil PR. Her biri üç kez denenir, tıklamadan ilk reddedilen yazmaya kadar geçen süre ölçülür ve kaydedilir. Ölçülmemiş süre güvence olarak yazılmaz |
| 5 | Kurucu kimliği ajan yüzeylerinden ayrılır; denetçi ve danışman gereksiz yazma yetkisi almaz; Kapı Uygulaması en az yetkilidir | GP-01, GP-05, GP-06, GP-18 | Makine Kullanıcısı yönetici değil, yazma düzeyinde ortak çalışandır. Kapı Uygulaması yalnız bu depoya kurulur; raporun izin listesi en aza indirilir (hedef: Checks yazma, Pull requests ve Contents okuma), her ek izin GP-04'te gerekçesiyle yazılır. Denetçi ve danışman yüzeylerine platform izin veriyorsa salt okunur bağlantı verilir; vermiyorsa bu, adıyla kalan risk olarak kaydedilir. **Negatif testler (GP-06), Makine Kullanıcısı kimliğiyle:** doğrudan birleştirme, `main`'e itme, onaysız iş akışı değişikliğinin birleşmesi, ortam sırrını okuma ya da ortamı değiştirme, kural kümesi ya da depo ayarı değiştirme: hepsi reddedilir |
| 6 | İlk pilotta tek aktif yürütücü | GP-09a, GP-09b, GP-06, GP-19 | `ayar.yml` başlangıç değeri: aynı anda bir iş. **Yedi test (GP-06), geçmeden paralellik artmaz:** çift tetik; bayat sahiplik; eski yürütücünün geri dönmesi; tekrar oynatılan olay; ortak yol çakışması; yetkisiz iş kapanışı; sprint kapsamının sonradan genişletilmesi. Paralelliği artırmak ayrı kurucu kararıdır |
| 7 | GitHub'ın yerel özellikleri önce gelir | GP-01, GP-04, GP-16 | Özel orkestrasyon servisi, yeni veritabanı, ücretli API, yeni donanım ve ek abonelik yoktur. Rapordaki GitHub Pro geçişi bu kaydın parçası değildir: GP-01 planı ölçer; kural kümeleri bugünkü planda çalışmıyorsa bu, tutarıyla birlikte ayrı bir kurucu harcama kararıdır |
| 8 | Zamanlama temel uyandırma mekanizmasıdır | GP-01, GP-09b, GP-16, GP-19 | GP-09b yalnız zamanlamayla açılır. Olay tetikleri, 24 saatlik nabız ölçütü geçtikten ve tetik ayrı sınandıktan sonra hızlandırıcı olarak eklenir. Koşu başına kullanım kotası ve Actions dakikası ölçülür, GP-02'nin ilk koşularından başlayarak issue'ya yazılır. Tetikli Parti aynı kural kümesi, `ci` ve `kapi` kapılarından geçer; GP-19'un kabulü bunu gösterir |

## 3. Değişmeyenler

- Kurucu onayı olmadan yeni yetki, harcama, gerçek sır, production, ticari başlatma ve gözetimsiz gerçek yürütme yoktur.
- K-048'in ticari GO şartı korunur. Bulut geliştirme pilotu, Founder OS ürününün AUTONOMY-READY kabulü değildir.
- Her tamamlanan pakette gerçek SHA, test kanıtı, açık risk ve sıradaki iş paketin issue'suna yazılır.
- Kurucuya yalnız stratejik karar ile hesap, kimlik ve güvenlik işlemleri gelir.
