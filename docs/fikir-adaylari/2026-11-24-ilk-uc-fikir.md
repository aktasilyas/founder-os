# İlk üç fikir adayı

Tarih: 24 Kasım 2026. Hazırlayan: mimar (sohbet tarafındaki Claude), İlyas'ın isteğiyle.

Bu dosya araştırma dosyası değildir. Havuza girecek üç adayın neden seçildiğini ve ilk sinyalleri tutar. Sinyaller arama sonuçlarının özetinden alındı; sayfalar baştan sona okunmadı. Kaynaklı, derin araştırma kapıdan geçerken `idea-research` skill'i ile yapılır ve kararı İlyas verir.

Havuza aktarılacak metinler: `docs/fikir-adaylari/2026-11-24-ilk-uc-fikir.json`

## Seçim ölçütü

Üç aday da aynı teze dayanıyor: elde hazır olan beceri ve koddan çıkan, dünyaya satılan, geliştiriciye ya da veri ekibine yönelik ürün.

- Mesai dışında yürütülebilir: az bakım, satış görüşmesi gerektirmeyen ya da geç gerektiren model.
- Reklam bütçesi istemez: alıcı, geliştirici topluluklarında ve paket dizinlerinde bulunur.
- Son kullanıcının kişisel verisini biz tutmayız.
- Gelir dolar üzerinden.

Bu tez yanlışsa (örneğin hedef Türkiye'de tüketici uygulamasıysa) üç aday da değişir; o zaman söylemek yeter.

## Adaylar

### 1. Flutter için kalem ve PDF işaretleme SDK'sı (önem 3, kısa vade)

**Sorun.** Flutter'da el yazısı ve PDF üstüne çizim gereken ekiplerin önünde iki uç var: temel ücretsiz paketler ve fiyatı satış görüşmesiyle belirlenen kurumsal SDK'lar.

**İlk sinyaller.**
- Nutrient (eski PSPDFKit) fiyatı sitede yazmıyor; teklifle veriyor. Kaynak: https://www.nutrient.io/sdk/pricing/
- Syncfusion ticari bir paket; yıllık cirosu 1 milyon doların ve ekibi beş geliştiricinin altında olanlar topluluk lisansıyla ücretsiz kullanabiliyor. Arama sonuçlarında öne çıkan işaretleme türleri metin vurgulama ve yapışkan not; kalem desteğinin düzeyi doğrulanmadı. Kaynak: https://pub.dev/packages/syncfusion_flutter_pdfviewer/license
- pub.dev'de ücretsiz paketler var: yerel görüntüleyiciyi saran `flutter_pdf_annotations`, beta aşamasındaki `pdf_annotations`. Kaynak: https://pub.dev/documentation/flutter_pdf_annotations/latest/

**Kim öder.** Eğitim, saha formu, imza ve not uygulaması yapan ekipler. Uygulama başına yıllık lisans.

**Neden biz.** Elyanotes'un çizim motoru ve pub.dev'de yayımlanmış araç çubuğu paketi hazır. Sıfırdan ürün değil, var olanın paketlenmesi.

**Bilinmeyenler.** Talebin büyüklüğü. Syncfusion'ın ücretsiz katmanının küçük ekipleri ne kadar tuttuğu. Destek yükü (her Flutter sürümünde uyum).

**En ucuz sınama.** Fiyatı açık yazan tek sayfalık tanıtım ve pub.dev'deki ücretsiz paketten ücretli sürüme yönlendirme; iki hafta içinde gelen talep sayısı.

### 2. Microsoft Fabric kapasite ve maliyet bekçisi (önem 2, uzun vade)

**Sorun.** Fabric kapasitesi beklenmedik biçimde doluyor ya da boşa ödeniyor; ekipler faturayı ve kısıtlamayı (throttling) olaydan sonra fark ediyor.

**İlk sinyaller.**
- Microsoft'un kendi belgesi iki riski birlikte anıyor: paylaşılan işlem gücünün tükenmesi ve gereğinden büyük kapasiteye ödeme. Kaynak: https://learn.microsoft.com/fabric/enterprise/optimize-capacity
- Topluluk forumunda beklenenin yaklaşık iki katı Dataflow faturası ve birkaç saatlik denemede yaklaşık 200 dolarlık harcama anlatan başlıklar var. Kaynak: https://community.fabric.microsoft.com/t5/Dataflow/Unexpected-High-Cost-for-Dataflows-Standard-Compute-Despite/m-p/4837437 ve https://community.fabric.microsoft.com/t5/IQ/Unexpected-High-Cost-on-Simple-Use-Case/td-p/5120995
- Microsoft, kısıtlama yerine fazla kullanımı faturalayan isteğe bağlı "capacity overage" özelliğini ekledi; maliyet ile kesinti arasındaki gerilim sürüyor. Kaynak: https://learn.microsoft.com/fabric/enterprise/capacity-overage-overview
- Ücretsiz seçenek FUAM, GitHub'da bir çözüm hızlandırıcı; resmi ürün değil, resmi desteği yok ve Capacity Metrics uygulamasındaki değişiklikle bozulabiliyor. Kaynak: https://github.com/microsoft/fabric-toolbox/tree/main/monitoring/fabric-unified-admin-monitoring

**Kim öder.** Fabric kullanan orta ölçekli şirketlerin veri ekipleri ve danışmanlık firmaları. Aylık abonelik.

**Neden biz.** Fabric üzerinde günlük veri mühendisliği deneyimi. Araştırması bile işteki ustalığı artırır.

**Bilinmeyenler.** Microsoft'un aynı işi platforma eklemesi. FUAM'ın yeterli bulunması. Müşteri kiracısına erişim güveni. İş sözleşmesindeki fikri mülkiyet ve ek iş maddeleri; bu adım hukuki görüş ister.

**En ucuz sınama.** Kendi kapasitesinde çalışan tek bir not defteri: son 14 günün en pahalı on işlemi ve tahmini tasarruf. Bunu açık kaynak yayımlayıp gelen ilgiyi ölçmek.

### 3. Flutter uygulamaları için mağaza uyum kiti (önem 1, orta vade)

**Sorun.** Play Veri Güvenliği formu, Apple gizlilik manifesti ve hesap silme zorunluluğu yüzünden uygulamalar reddediliyor ya da kaldırılıyor. Ücretsiz araçlar formu dolduruyor; uygulama içindeki rıza, metin sürümleme ve hesap silme akışını yazmıyor.

**İlk sinyaller.**
- Play'de kapalı test dahil yayımlanan her uygulama formu doldurmak zorunda; beyanın doğruluğundan yalnızca geliştirici sorumlu. Kaynak: https://support.google.com/googleplay/android-developer/answer/10787469
- Hesap açtıran uygulamalar silme yolunu ve bunun web bağlantısını beyan etmek zorunda. Kaynak: https://support.google.com/googleplay/android-developer/answer/13327111
- 2026 başında yayımlanan bir akademik çalışma, geliştiricilerin hangi verinin beyana girdiğini bulmakta ve formu anlamakta zorlandığını, ret kaygısı taşıdığını aktarıyor (41 geliştirici anketi ve çevrimiçi tartışmalar). Kaynak: https://arxiv.org/abs/2601.20459
- Apple tarafında ITMS-91053 ve ITMS-91061 retleri Flutter projelerinde hâlâ soru konusu. Kaynak: https://developer.apple.com/forums/thread/774960
- Form doldurma işi ücretsiz: TermsFeed üreteci ve Privado'nun çevrimdışı çalışan aracı. Kaynak: https://www.termsfeed.com/google-play-data-safety-form-generator/ ve https://privado.ai/data-safety-report
- Geliştiriciler kod kitine tek seferlik para ödüyor: The Flutter Kit 69 dolar (kendi sitesi). Kaynak: https://theflutterk.it.com/blog/best-flutter-boilerplate-2026

**Kim öder.** Bağımsız Flutter geliştiricileri ve ajanslar. Tek seferlik lisans.

**Neden biz.** Flutter ve izin yönetimi deneyimi aynı kişide.

**Bilinmeyenler.** Uyumun tek başına satın alma nedeni olup olmadığı. Genel başlangıç kitlerinin bunu bir özellik olarak eklemesi. Üç adayın en zayıfı bu.

**En ucuz sınama.** `pubspec.lock` dosyasından Play formu CSV'si ve gizlilik manifesti taslağı üreten ücretsiz bir komut satırı aracı; indirme ve geri bildirim sayısı.

## Elenenler

| Fikir | Neden elendi | Kaynak |
|---|---|---|
| Pazaryeri satıcıları için yapay zekâ soru asistanı | İş Bankası kendi KOBİ müşterilerine paket olarak dağıtıyor; Trendyol kendi modelini geliştiriyor | https://www.isbank.com.tr/is-ticari/yz-pazaryeri-musteri-temsilcisi |
| Etsy ve mikro ihracat için e-arşiv fatura otomasyonu | Hazır entegrasyonlar var (BirFatura, Paraşüt, Faturaport) | https://birfatura.com/etsy-fatura-etsy-e-fatura/ |
| Dijital davetiye ve LCV | Türkçe ücretsiz araçlar var; misafirlerin kişisel verisini tutmak gerekir; mevsimlik | https://www.jotform.com/tr/rsvp-tool/ |
| KOBİ'ler için KVKK uyum aboneliği | Alt uç ucuz eklentilerle dolu (aylık 4,90 dolardan başlayan Shopify uygulaması), üst uç kurumsal satış ister | https://apps.shopify.com/kvkk |
| Yalnızca Play Veri Güvenliği formu üreteci | Ücretsiz rakipler var; üçüncü adayın içine parça olarak girdi | https://www.termsfeed.com/google-play-data-safety-form-generator/ |

## Mevcut projelerle ilişki

SkorRota, Elyanotes, Köypazar ve ShiftGrid fikir değil, başlamış iş. Havuza girmezler; Dilim 3 geldiğinde proje olarak sisteme alınır ve iki aktif proje sınırı (K2) için bu adaylarla yarışırlar. Birinci aday Elyanotes'un motorunu kullandığı için yeni bir dağılma değil, aynı kodun ikinci gelir yoludur.

## Havuza ekleme

Fikir yakalamada ajan komutu yok; `fos` yalnızca okur ve araştırma dosyası gönderir. Bu üç fikir, İlyas'ın açık isteğiyle, servisin `capture` işlevini çağıran tek seferlik bir betikle eklenir ve açıklamalarının başındaki "[Mimar önerisi, 24 Kas 2026]" önekiyle işaretlidir. Önem dereceleri öneridir; İlyas arayüzden değiştirebilir.

24 saat kuralı (K4) eklendiği andan başlar. Aynı anda yalnızca bir fikir araştırmaya alınabilir (K1).
