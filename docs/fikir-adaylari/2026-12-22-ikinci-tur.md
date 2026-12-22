# İkinci tur: hazır rakip sınamasını baştan geçen yeni aday

Tarih: 22 Aralık 2026. Hazırlayan: Yürütücü (iş #383). Belge öneridir; ürün seçmez, karar yazmaz. Değerlendirme Lider'in, karar kurucunundur. Önceki belgeler: [on ürün fırsatı](2026-12-22-on-firsat.md) (kısaca "ilk belge"), [ucuz sınama](2026-12-22-ucuz-sinama.md), [derin inceleme](2026-12-22-derin-inceleme.md), [saha raporu](2026-12-22-saha-raporu-inceleme.md).

## Kısa sonuç

- Sekiz ham fikirden **altısı düştü, biri ölçülemedi, biri kaldı**. İkinci bir aday çıkmadı.
- Kalan: **iOS 27'nin bozuk kaydettiği PDF'i uygulama içinde onaran Swift paketi** (fikir 2). Sorun gerçek; para ödeyecek biri bulunamadı.
- **En güçlü "yapma" nedeni:** Apple hatayı bir güncellemeyle düzeltirse ürünün nedeni kalmaz.
- "Kalır", yalnız hazır rakip bulunamadığını söyler. Lehte güçlü ödeme kanıtı bu turda da yok.

## Okuma kuralları

- **okundu:** sayfa, dizin yanıtı ya da yayımlanmış paket arşivi 22 Aralık 2026'da bu oturumda açıldı. Paketler kurulmadı, çalıştırılmadı; özellikleri kaynaktan ya da kendi README'sinden okundu.
- **arama özeti:** sayfa açılmadı; bilgi arama sonucunun özetinden geldi, eksik ya da yanlış olabilir.
- **satıcı iddiası:** bilgiyi ürünü yapan taraf yazıyor. README'den alınan özellikler de böyledir. **varsayım:** kaynağı olmayan tahmin.
- **Güçlü** yalnız okunmuş ve satıcıdan bağımsız kaynağa dayanır; yalnız arama özetine dayanan bulgu en çok **zayıf**tır.
- Sorgulardaki "pub", "npm" ve "web": pub.dev araması, npm dizin araması ve genel web araması.

## 1. Sekiz ham fikir

Üçüncü sütun ilk işarettir; "kim öder" sütununun tamamı varsayımdır.

| No | Sorun | Kim öder | İlk işaret |
|---|---|---|---|
| 1 | Dart ile üretilen PDF ekran okuyucuya uygun etiket taşımıyor | Kuruma belge üreten Flutter ekipleri | Bir PDF paketi PDF/UA'yı eksik sayıp katkı istiyor ([E1], okundu) |
| 2 | iOS 27, kaydettiği PDF'i bozabiliyor; Acrobat sayfayı boş gösteriyor | PDF kaydeden iOS uygulamaları | Apple forumu ([E2], okundu) |
| 3 | Katmanlı uygulama simgesi (`.icon`) Apple'ın Mac aracına bağlı | Mac'siz derleyen küçük ekipler | Eski macOS için simge sorusu ([E3], başlık okundu) |
| 4 | Xcode çeviri kataloğunda (`.xcstrings`) hata elle aranıyor | Çok dilli uygulama yayımlayanlar | Katalogda süzme sorusu ([E4], başlık okundu) |
| 5 | E-kitapların erişilebilirlik eksikleri elle düzeltiliyor | AB'de satan bağımsız yazarlar | AB erişilebilirlik yasası rehberi ([E5], arama özeti) |
| 6 | Flutter'da kaynak planlama çizelgesi (Gantt) gerekiyor | İş takip uygulaması yapanlar | "resource timeline scheduler" aramasında sonuçların çoğu ilgisiz ([E6], okundu) |
| 7 | Zebra etiketi (ZPL) yazıcısız ve çevrimdışı görülemiyor | Depo ve kargo yazılımı yapanlar | Bir paket, dış servise gerek kalmamasını öne çıkarıyor ([E7], okundu) |
| 8 | Apple mali raporu muhasebeye elle çevriliyor | Bağımsız uygulama geliştiricileri | Apple forumunda para birimi sorusu ([E8], arama özeti) |

## 2. Hazır rakip sınaması

Ölçüt: dört özelliği birlikte, ücretsiz ya da bir kez 20 doların altında veren tek ürün var mı?

### Fikir 1. Erişilebilir PDF (Dart): **düşer**
- Dört özellik: başlık, liste ve paragraf etiketi; görsele alternatif metin; belge dili ve başlığı; PDF/UA denetimi.
- Sorgular: pub `accessible pdf tagged`, `PDF/UA`, `tagged pdf`, `pdf structure tree accessibility`; web `dart pdf package tagged PDF accessibility PDF/UA structure tree Flutter generate accessible PDF`.
- Rakip: `pdf_document` 16.6.0, Apache-2.0 ([R1], okundu). Dördü de kaynakta: etiket yazma ve otomatik etiketleme (`lib/src/struct_tree_editor.dart:187`), `Alt` (`:71`), `Lang` (`:160`), denetim (`lib/src/pdf_ua.dart:30`). pub aramalarında çıkmadı; önceki işten bilindiği için bulundu.

### Fikir 2. iOS 27 PDF onarımı (Swift): **kalır**
- Dört özellik: iOS uygulaması içinde çalışan Swift paketi; boş nesneye dönmüş sıfır uzunluklu akışı onarma; eksik `/Length` değerini tamamlama; kayıttan önce ve sonra bağlantı ile içindekiler kaybını bildirme.
- Sorgular: npm `pdf repair`, `swift pdf repair`; pub `pdf repair`; web `iOS 27 PDFKit dataRepresentation corrupt PDF blank pages Adobe Acrobat workaround repair Swift package`, `Swift package qpdf wrapper iOS repair PDF structure rewrite xcframework`, `Swift PDF library write save annotations without PDFKit iOS open source pure Swift PDF parser serializer incremental update`, `open source Swift PDF editing library iOS alternative to PDFKit write annotations MIT PDFium MuPDF Swift package 2026`, `iOS 27 PDF saved from app opens blank in Acrobat PDFKit bug "PDFDocument" annotations workaround fixed 27.3`.
- Rakip bulunamadı. En yakınlar: `pikepdf`, qpdf'e dayanan ücretsiz bir Python onarım aracı ([R2], okundu); `@peculiar/pdf-repair`, AGPL lisanslı bir Node paketi ([R13], okundu: dizin kaydı); PDFAnnotator, MIT lisanslı bir Swift işaretleme paketi ([R3], arama özeti; onarım özelliği görülmedi).
- Sınır: Swift paket dizini ayrıca taranmadı. qpdf'in iOS paketi olmadığı kanıtlanmadı; yalnız aramada çıkmadı.

### Fikir 3. Mac'siz uygulama simgesi: **düşer**
- Dört özellik: SVG ya da PNG'den `.icon` üretme; koyu ve tonlu görünüm; her işletim sisteminde düz önizleme; mağaza için saydamlıksız 1024 piksel PNG.
- Sorgular: pub `icon composer liquid glass`; npm `icon composer .icon`, `liquid glass icon generator`; web `Icon Composer .icon file generate command line Windows Linux without Mac ictool actool alternative fallback icns PNG`.
- Rakip: `icon-composer-mcp` 1.1.1, MIT; dördü de README'de ([R4], okundu; satıcı iddiası). Eski macOS yedeğini ücretsiz `iconmage` Mac'te üretiyor ([R5], okundu; satıcı iddiası).

### Fikir 4. Çeviri kataloğu denetçisi: **düşer**
- Dört özellik: eksik ve boş çeviri; bozuk yer tutucu; CI'da hata kodu; çevrimdışı ve hesapsız çalışma.
- Sorgular: npm `xcstrings`, `xcstrings lint validate`; pub `xcstrings`.
- Rakip: `@shipi18n/cli` 2.16.2, Apache-2.0; dördü de README'de ([R6], okundu; satıcı iddiası). `@stringlane/cli` de ücretsiz ([R7], okundu; satıcı iddiası).

### Fikir 5. E-kitap erişilebilirlik düzelticisi: **düşer**
- Dört özellik: görsellere toplu alternatif metin; erişilebilirlik üst verisi yazma; dil ve rol düzeltme; masaüstünde çevrimdışı çalışma. Denetim kapsam dışı tutuldu; ücretsiz Ace onu yapıyor ([R8], okundu: dizin kaydı).
- Sorgular: npm `epub accessibility`, `epub accessibility fix`, `epub alt text`; web `EPUB accessibility repair desktop app offline one-time purchase alt text editor schema.org metadata Ace Sigil plugin free`, `Sigil plugin Access-Aide alt text accessibility metadata EPUB`, `free EPUB accessibility tool edit image alt text bulk add accessibility metadata Windows Mac calibre Thorium Ace app`.
- Rakip: Sigil için Access-Aide eklentisi, LGPL; ilk üç özellik özette yazıyor ([R9], arama özeti). Çevrimdışı çalışması, masaüstü eklentisi olmasından çıkarımdır. Hükmün dayanağı bu yüzden zayıftır.

### Fikir 6. Flutter kaynak planlama çizelgesi: **düşer**
- Dört özellik: sürükleme ve süre değiştirme; görev bağımlılığı; kaynak yükü grafiği; görünen aralığı sonradan yükleme.
- Sorgular: pub `gantt`, `resource timeline scheduler`, `gantt resource dependency`, `project schedule gantt drag`.
- Rakip: `legacy_gantt_chart` 11.0.1, MIT; dördü de README'de ([R10], okundu; satıcı iddiası).

### Fikir 7. Çevrimdışı ZPL önizleme: **düşer**
- Dört özellik: çevrimdışı PNG; tarayıcı ve Node desteği; satır konumlu hata bildirimi; çok etiketli iş.
- Sorgular: npm `zpl preview render`, `zpl lint`; pub `zpl label`.
- Rakip: `zplr` 0.3.2, MIT; dördü de README'de ([R11], okundu; satıcı iddiası).

### Fikir 8. Apple mali raporundan muhasebe dosyası: **ölçülemedi**
- Dört özellik: Apple mali raporunu okuma; Apple şirketine göre ayırma; ana para birimine çevirme; CSV çıktısı.
- Sorgular: pub `app store connect report`; npm `apple financial report`, `app store connect finance report cli`; web `App Store Connect financial reports convert to accounting CSV tool currency exchange one-time purchase app developers`, `Plutus Financial Reports app App Store Connect currency conversion exchange rate subscription price reverse charge invoices free`, `App Store Connect financial report parser open source reverse charge invoice Apple subsidiary plutus-financial-slicer`, `Revenual App Store Google Play reverse charge invoices pricing exchange rates indie developers`.
- En yakın: Mac uygulaması Plutus. Özette rapor indirme, şirkete göre ayırma ve CSV yazıyor; para birimi çevrimi yalnız sürüm notundan anlaşılıyor ([R12], arama özeti). **Fiyatı okunamadı**, bu yüzden hüküm "düşer" olamadı. Fiyat 20 doların altındaysa fikir düşer.

## 3. Kalan aday: iOS 27 PDF onarım paketi

Apple forumundaki yazılar etiket listesi sayfasından okundu ([E2]); yazıların kendi sayfası ve yanıtlar okunamadı (bkz. Sınırlar).

### Talep: zayıf
- Hata kayıtlıdır: bir geliştirici, iOS 27.0'dan beri sıfır uzunluklu akışların boş nesne yazıldığını, Acrobat'ın sayfayı boş gösterdiğini ve bunun düzenleme yapılmadan da olduğunu yazıyor ([E2], okundu; Kasım 2026).
- Aynı listede ayrı kayıt hataları var: metin notundan sonra eksik `/Length` (yaklaşık iki haftalık), yarısı eksik 16 bitlik görsel (Ekim 2026), çalışmayan iç bağlantı (Eylül 2026) ([E2], okundu).
- Bağımsız bir açık kaynak proje, kaydın içindekileri ve bağlantıları yitirdiğini yazıp kendi çözümünü eklemiş ([K1], arama özeti).
- Sorunun varlığı iyi kanıtlıdır; **onarım için para ödemek isteyen kimse bulunamadı**. Etkilenen uygulama sayısı **ölçülemedi**. Not bu yüzden zayıftır.

### Rekabet: zayıf
- Aynı işi yapan Swift paketi aramalarda çıkmadı (bölüm 2). Bu, olmadığını kanıtlamaz.
- Asıl rakip geliştiricinin kendisidir: yukarıdaki proje sorunu kendi koduyla aşmış ([K1], arama özeti).
- PDFKit'i bütünüyle değiştiren ticari yol Nutrient'tir ([K2], arama özeti).

### Fiyat: zayıf
- Doğrudan benzer ürünün fiyatı bulunamadı: **ölçülemedi**.
- Komşu fiyat: Nutrient için kullanıcı başına yılda 5.000 avro başlangıç ([K2], arama özeti, 22 Aralık 2026). Tam bir PDF ürününe aittir; onarım paketine tavan ya da taban sayılamaz.

### Dağıtım: zayıf
- Sorunu yaşayanlar Apple forumunun PDFKit etiketinde yazıyor ([E2], okundu). Orada ürün tanıtmanın kurala uygunluğu ve satış getirip getirmeyeceği **ölçülemedi**.
- Kapalı kaynak Swift paketini iki depoyla satmayı anlatan bir konuşma var ([K3], arama özeti); satış sayısı yazmıyor.

### Maliyet: zayıf
- Sunucu gerekmez; belge cihazdan çıkmaz (varsayım). Satış kesintisi ilk belgededir ([1l]).
- Onarımı denemek iOS 27 ve macOS'ta Xcode ister (varsayım). Kurucunun Mac'i olup olmadığı bu belgede bilinmiyor; yoksa ek gider doğar.
- Her iOS güncellemesinde yeniden deneme gerekir (varsayım).

### Risk: zayıf (adayın aleyhine)
- iOS 27, 27.2 ve 27.3 sürüm notlarında "PDF" sözcüğü geçmiyor ([K4], okundu). Yani düzeltme duyurulmamış; sessizce düzeltilip düzeltilmediği bilinmiyor.
- Onarım yanlış yapılırsa müşterinin belgesi bozulur (varsayım). Yarısı yazılmamış görsel verisi sonradan geri getirilemez (çıkarım); paket her hatayı çözemez.
- 7–17 Ocak'a yalnız iki onarım ve bir denetimle sığabilir (varsayım).

**En güçlü "yapma" nedeni:** ürün, Apple'ın bir hatasına bağlıdır. Apple düzeltince yeni satış biter; düzeltene dek de geliştirici çözümü kendisi yazabiliyor.

**Karardan önce kapanacak tek belirsizlik:** hata güncel iOS 27 sürümünde hâlâ var mı?

## 4. Yan yana

5. ve 10. fırsatın sütunları [derin incelemeden](2026-12-22-derin-inceleme.md) değiştirilmeden alındı (orada 2. ve 3. aday).

| | iOS 27 PDF onarımı (yeni) | 5. Sohbet dışa aktarma eklentisi | 10. Ajan çalışma düzeni kiti |
|---|---|---|---|
| Talep | zayıf | zayıf | zayıf |
| Rekabet | zayıf | zayıf | zayıf |
| Fiyat | zayıf | zayıf | zayıf |
| Dağıtım | zayıf | zayıf | yok |
| Maliyet | zayıf | zayıf | zayıf |
| Risk | zayıf (adayın aleyhine) | **güçlü** (adayın aleyhine) | zayıf |
| En güçlü "yapma" nedeni | Apple hatayı düzeltince ürünün nedeni kalmaz. | Pazar kalabalık ve ucuz; iki hizmetin koşullarında da otomatik veri çekmeyi sınırlayan madde var. | Sağlayıcı, yola göre onay ve birleştirme denetimini kendi ürünü olarak sunuyor. |
| Karardan önce kapanacak tek belirsizlik | Hata güncel iOS 27 sürümünde hâlâ var mı? | Kullanıcının kendi açtığı sohbeti kaydeden eklenti bu maddelere giriyor mu? | Sağlayıcının ürününü alamayan bireysel kullanıcı bu düzene para öder mi? |

Üçünde de lehte güçlü kanıt yok. Yeni aday üçüncü yeri biçimsel olarak doldurur; öteki ikisinden daha kısa ömürlü olabilir (çıkarım).

İkinci aday neden çıkmadı: düşen altı fikrin altısının da ücretsiz karşılığı var. Geliştirici aracında ölçüt "ücretsiz karşılığı olmasın" kaldıkça sonucun değişmesi zor görünüyor (çıkarım). Ölçüt "ücretsizi var ama kurulumu zor" diye gevşerse 3. ve 5. fikir yeniden bakılabilir; ikisinin de zorluğu bu işte ölçülmedi.

## Kurucunun elle bakması gerekenler

1. Apple forumunda 852756 numaralı yazıyı ([E9]) açıp Apple'ın yanıtı ya da "düzeldi" diyen biri olup olmadığına bakmak. Düzeldiyse kalan aday da düşer.
2. App Store'da Plutus sayfasını ([R12]) açıp fiyatını okumak. Bir kez 20 doların altındaysa fikir 8 düşer.
3. iOS 27 yüklü bir cihaza ve Xcode çalıştıran bir Mac'e erişimi olup olmadığını not etmek. Yoksa kalan aday 7–17 Ocak'ta denenemez.

## Sınırlar

- Apple forumunda etiket listeleri açıldı; tek tek yazı sayfaları otomatik erişim doğrulaması istedi. Doğrulama aşılmaya çalışılmadı, yanıtlar okunmadı.
- App Store, GitHub ve satıcı siteleri açılmadı; bilgileri arama özetidir. Hiçbir paket çalıştırılmadı, kimseyle görüşülmedi.
- Paketlerin gerçekte iyi çalışıp çalışmadığı **ölçülemedi**; "düşer" hükmü özelliğin sunulduğuna dayanır.

## Kaynaklar

Okundu: [E1]–[E4], [E6], [E7], [R1], [R2], [R4]–[R8], [R10], [R11], [R13], [K4]. Paketlerde bağlantı paket sayfasınadır; okunan, aynı paketin dizin kaydı ve (R2, R8 ve R13 dışında) arşivi ya da README'sidir. Arama özeti: [E5], [E8], [R3], [R9], [R12], [K1]–[K3]. [E9], liste sayfasında okunan yazının kendi adresidir. `[1l]` ilk belgenin kaynağıdır.

[E1]: https://pub.dev/packages/payv
[E2]: https://developer.apple.com/forums/tags/pdfkit
[E3]: https://developer.apple.com/forums/tags/icon-composer
[E4]: https://developer.apple.com/forums/tags/localization
[E5]: https://blog.lulu.com/the-european-accessibility-act-and-your-ebooks/
[E6]: https://pub.dev/packages?q=resource+timeline+scheduler
[E7]: https://www.npmjs.com/package/zpl-renderer-js
[E8]: https://developer.apple.com/forums/thread/720187
[E9]: https://developer.apple.com/forums/thread/852756
[R1]: https://pub.dev/packages/pdf_document
[R2]: https://pypi.org/project/pikepdf/
[R3]: https://github.com/vyshnav-meridian/PDFAnnotator
[R4]: https://www.npmjs.com/package/icon-composer-mcp
[R5]: https://pypi.org/project/iconmage/
[R6]: https://www.npmjs.com/package/@shipi18n/cli
[R7]: https://www.npmjs.com/package/@stringlane/cli
[R8]: https://www.npmjs.com/package/@daisy/ace-cli
[R9]: https://github.com/kevinhendricks/Access-Aide
[R10]: https://pub.dev/packages/legacy_gantt_chart
[R11]: https://www.npmjs.com/package/zplr
[R12]: https://apps.apple.com/app/id6499082870
[R13]: https://www.npmjs.com/package/@peculiar/pdf-repair
[K1]: https://github.com/Algorythmos-AI/pdf-algo-pro/issues/307
[K2]: https://www.capterra.com/p/171174/PSPDFKit-SDK/pricing/
[K3]: https://danielsaidi.com/talks/2025/05/12/distribute-and-monetize-closed-source-sdks-with-the-swift-package-manager
[K4]: https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27_3-release-notes
