# İlk üç adayın derin incelemesi: karar kartına girecek kanıt

Tarih: 22 Aralık 2026. Hazırlayan: Yürütücü (iş #379). Belge öneridir; ürün seçmez, karar yazmaz. Değerlendirme Lider'in, karar kurucunundur. Önceki belgeler: [on ürün fırsatı](2026-12-22-on-firsat.md) (kısaca "ilk belge") ve [ucuz sınama](2026-12-22-ucuz-sinama.md).

## Kısa sonuç

| | 1. Flutter kalem ve PDF kiti | 2. Sohbet dışa aktarma eklentisi | 3. Ajan çalışma düzeni kiti |
|---|---|---|---|
| Talep | zayıf | zayıf | zayıf |
| Rekabet | **güçlü** (adayın aleyhine) | zayıf | zayıf |
| Fiyat | zayıf | zayıf | zayıf |
| Dağıtım | zayıf | zayıf | yok |
| Maliyet | zayıf | zayıf | zayıf |
| Risk | **güçlü** (adayın aleyhine) | **güçlü** (adayın aleyhine) | zayıf |
| En güçlü "yapma" nedeni | Ücretsiz `dart_pdf_editor` basınçlı kalemi, silgiyi, geri almayı ve standart kaydı birlikte veriyor. | Pazar kalabalık ve ucuz; iki hizmetin koşullarında da otomatik veri çekmeyi sınırlayan madde var. | Sağlayıcı, yola göre onay ve birleştirme denetimini kendi ürünü olarak sunuyor. |
| Karardan önce kapanacak tek belirsizlik | Hazır motor bu paketten gözle görülür biçimde iyi mi? | Kullanıcının kendi açtığı sohbeti kaydeden eklenti bu maddelere giriyor mu? | Sağlayıcının ürününü alamayan bireysel kullanıcı bu düzene para öder mi? |

- **1. adayın önceki hükmü değişti.** #377 "kalır" demişti; o işte okunmayan bir paket, oradaki düşme ölçütünü karşılıyor. Aynı ölçütle hüküm artık **düşer** (bölüm 1, Rekabet).
- **Lehte güçlü kanıt hiçbir adayda yok**; üç **güçlü** bulgunun üçü de "yapma" yönündedir. **Satışa en yakın işaret 3. adayda.** Benzer bir kitin ödeme sağlayıcısına bağlı gelir kaydı var; yalnız arama özetinden görüldü.

## Okuma kuralları

- **okundu:** sayfa, resmî belge ya da yayımlanmış paket arşivi 22 Aralık 2026'da bu oturumda açıldı. Paketler kurulmadı, derlenmedi, çalıştırılmadı.
- **arama özeti:** sayfa açılamadı; bilgi arama sonucunun özetinden geldi. Özet eksik ya da yanlış olabilir.
- **satıcı iddiası:** bilgiyi ürünü ya da rakibini satan taraf yazıyor. **varsayım:** kaynağı olmayan tahmin.
- Kanıt gücü: **güçlü** yalnız okunmuş ve satıcıdan bağımsız kaynağa ya da kaynak kodun kendisine dayanır; gerisi en çok **zayıf**tır. Hiç kanıt bulunamadıysa **yok**.
- İndirme, beğeni ve kullanıcı sayısı ilgi işaretidir; ödeme kanıtı değildir.

## 1. Flutter kalem ve PDF kiti

### Talep: zayıf
- **22 Haziran 2026 sonrası: 0 istek bulundu.** Ücretli kalem ya da PDF çizim kiti arayan tarihli bir kayıt çıkmadı. Beş ayrı aramaya dayanır; Reddit ve Stack Overflow sonuç vermedi ve açılamadı. "İstek yok" değil, "bulunamadı" demektir.
- En yakın yeni kayıt Kasım 2026 tarihli: bir Flutter projesi kalem gecikmesini, basıncı ve avuç reddini kendisi deniyor ([A1], arama özeti). Kit aramıyor, bu yüzden sayılmadı.
- **Eski istekler, ayrı sayım: 4.** Hiçbirinde ödeme isteği görülmedi.
  - Syncfusion: 2021 çizim isteği ([A2]), 2024 çizim notlarının gösterilmesi ([A3]), yaklaşık 2025 ortası serbest çizim isteği ([A4]); üçü de arama özeti.
  - pdfrx kaydı 190: ilk belgede okundu ([ilk belge](2026-12-22-on-firsat.md), [1d]); tarihi orada yazılı değil.

### Rekabet: güçlü (adayın aleyhine)

pub.dev sayıları, 22 Aralık 2026 ([A5]–[A12], okundu). İndirme son 30 gündür.

| Paket | Sürüm | Lisans | İndirme | Beğeni | Kalem |
|---|---|---|---|---|---|
| `dart_pdf_editor` [A5] | 16.6.0 | Apache-2.0 | 8.470 | 28 | basınçlı; standart Ink kaydı |
| `paperlet` [A6] | 0.4.0 | MIT | 1.147 | 1 | basınçsız ([ucuz sınama](2026-12-22-ucuz-sinama.md)) |
| `flutter_pdf_annotations` [A7] | 1.3.0 | MIT | 167 | 2 | basınçsız ([ucuz sınama](2026-12-22-ucuz-sinama.md)) |
| `pdf_annotations` [A8] | 1.0.7 | BSD-3 | 635 | 1 | kaynakta `pressure` bulunamadı |
| `nutrient_flutter` [A9] | 6.1.0 | ticari | 12.048 | 6 | çizgi verisinde basınç alanı var; çizimde kullanımı ölçülemedi |
| `compdfkit_flutter` [A10] | 3.4.0 | ticari | 1.181 | 52 | ölçülemedi (`pressure` paket kaynağında yok) |
| `syncfusion_flutter_pdfviewer` [A11] | 36.1.28 | ticari ya da Community | 257.396 | 1.148 | serbest çizim yok ([ucuz sınama](2026-12-22-ucuz-sinama.md)) |
| `signature` [A12] | 6.4.0 | MIT | 374.039 | 663 | yalnız imza alanı; PDF kaydı incelenmedi |

**Basınçlı kalem ile PDF kaydını birlikte veren ücretsiz paket var mı? Var: `dart_pdf_editor` 16.6.0.** Paket ve kaydı yapan bağımlılığı `pdf_document` 16.6.0 ([A13]) kaynak arşivinden okundu; arşiv özetleri pub.dev kaydıyla eşleşti (SHA-256 ilk 12: `d65b418487e4`, `f17caeca794c`).

| #377 düşme ölçütü | Kaynaktaki yeri |
|---|---|
| Basınca duyarlı kalem | Basınç kalem olayından okunuyor (`lib/src/editing/editing_overlay.dart:1300`); kalınlık basınçla 0,4 ile 1,6 kat arasında değişiyor (`pdf_document`, `lib/src/annotation_editor.dart:3-8`) |
| Silgi | Çizgiyi değdiği yerden kesiyor, bütün notu silmiyor (`lib/src/editing/editing_controller.dart:7409`) |
| Geri alma | Geri al ve yinele (`editing_controller.dart:1206` ve `:1222`) |
| Standart kayıt | `Ink` notu ve `InkList` yazılıyor (`pdf_document`, `annotation_editor.dart:921-923`) |

- Dört parça da var; #377'nin ölçütüyle hüküm **kalır**dan **düşer**e döner. Paket #377'de okunan üç paketin arasında değildi.
- Çizgi yumuşatma da var ([A13], `annotation_editor.dart:11`). Sürüm geçmişine göre basınç, yumuşatma ve silgi ilk yayında, Haziran 2026'da vardı ([A5], `CHANGELOG.md`, 0.1.0).
- Sınır: değişken kalınlık notun görünümünde tutuluyor; `InkList` yalnız orta çizgiyi saklıyor ([A13], `annotation_editor.dart:878-882`). Akıcılık, gecikme ve kalem hissi **ölçülemedi**.

### Fiyat: zayıf
- Paperlet uygulama başına yılda 49 ya da 69 dolar; Nutrient için kullanıcı başına yılda 5.000 avro başlangıç ([ilk belge](2026-12-22-on-firsat.md), [1e] ve [1g]; arama özeti).
- Nutrient: bir satın alma sitesi ortanca alıcının yılda 31.000 dolar ödediğini yazıyor ([A14], arama özeti). Bütün ürünleri kapsar; Flutter'a özgü değildir.
- ComPDFKit: platform başına yılda yaklaşık 1.176–1.470 dolar ([A15], arama özeti; rakibinin yazısı). Satıcının paket sayfası fiyat yazmıyor, deneme ve kurumsal lisans diyor ([A10], okundu).
- Syncfusion: yıllık ciro 1 milyon doların ve ekip beş geliştiricinin altındaysa ücretsiz ([ilk belge](2026-12-22-on-firsat.md), [1i]).
- Lisans biçimleri: uygulama başına yıllık, bileşen başına teklif, platform başına yıllık, ciro eşiğiyle ücretsiz. Tek seferlik satılan benzer Flutter bileşeni bulunamadı.
- Çıkarım: ücretsiz tam paket varken 49 dolar bile tavan sayılamaz.

### Dağıtım: zayıf
- Kanal pub.dev. Aramada görünmek ödeme getirmiyor olabilir: `paperlet_pro` son 30 günde 1.120 indirme ve 0 beğeni gösteriyor ([A16], okundu). Satış sayısı **ölçülemedi**.

### Maliyet: zayıf
- Sunucu gerekmez (varsayım). Satış kesintisi ilk belgededir ([1l]). Yetişme yükü yüksek: `dart_pdf_editor` 12 Haziran'dan 19 Aralık'a 59 sürüm yayımladı ([A5], okundu). Tek kişinin aynı hızda bakım yapması zordur (varsayım).

### Risk: güçlü (adayın aleyhine)
- Ana ayrım ortadan kalktı: #377 "ayrımı taşıyan tek ölçüt basınç" demişti; o özellik ücretsiz ve ticari kullanıma açık lisansla var ([A5], [A13], okundu).
- **En güçlü "yapma" nedeni:** satılacak dört özelliğin dördü de ücretsiz bir pakette hazır.
- Ters yöndeki tek olasılık çizim niteliğidir; ancak cihazda ölçülür.

## 2. Sohbet dışa aktarma eklentisi

### Talep: zayıf
- OpenAI forumunda tek sohbeti dışa aktarma isteyen başlıklar var ([B1], [B2], arama özeti). Bir kullanıcı uzun sohbetin parça parça yüklendiğini, bu yüzden yazdırmanın yalnız bir bölümünü alabildiğini yazıyor (aynı aramanın özeti).
- **Yerleşik dışa aktarma bugün var mı?**

| Hizmet | Bütün hesap | Tek sohbet |
|---|---|---|
| Claude | Var: ayarlardan istenir, ZIP olarak gelir ([B3], okundu) | Aynı sayfada tek sohbet seçeneği yazmıyor ([B3], okundu) |
| ChatGPT | Var: ayarlardan istenir, bağlantı e-postayla gelir ([B4], arama özeti) | Çelişkili: rehberlerin çoğu yok diyor ([B5]); biri "Convert chat to PDF" düğmesinden söz ediyor ([B6]). Resmî sayfa açılamadı: **ölçülemedi** |

- GitHub kayıt sayımı bu işte yapılmadı; [ucuz sınama](2026-12-22-ucuz-sinama.md) belgesinin kurucu listesindedir.

### Rekabet: zayıf
- En büyük görünen rakip ChatGPT Exporter: yaklaşık 200 bin kullanıcı, 4,9 puan; değerlendirme sayısı görüntüye göre 2,7 bin ile 3,2 bin arasında ([B7], [B8], arama özeti; 2 Kasım 2026 ve sonrası).
- Öteki rakiplerin kullanıcı sayısı **ölçülemedi**. Kapaklı ve içindekiler listeli PDF'in rakiplerde olup olmadığı bu işte de ölçülemedi.

### Fiyat: zayıf

Hepsi arama özeti ve satıcı iddiasıdır, 22 Aralık 2026.

| Rakip | Ücretsiz sınır | Ücretli |
|---|---|---|
| ChatGPT Exporter [B9] | günde 3 PDF | 1,99 dolardan başlıyor |
| AI Chat Exporter [B10] | 5 dışa aktarma | bir kez 4,99 dolar |
| ChatGPT to PDF Extension [B11] | yazılmadı | yıllık ödemeyle ayda 3,99 dolar; ömür boyu 39,99 dolar |
| Claude Power Exporter [B12] | toplam 5 sohbet | bir kez 19 avro |

Permaclip fiyatı [ilk belgededir](2026-12-22-on-firsat.md) ([5f]). Tablodaki tek seferlik üç fiyat da 40 doların altındadır.

### Dağıtım: zayıf
- Kanal Chrome Web Store araması. Yeni eklentinin nasıl görüneceğine dair ölçüm bulunamadı; 200 bin kullanıcılı rakiple aynı sözcükte yarışır (çıkarım).
- Yinelenen içerik yasağı aynı yayıncının benzer eklentileri içindir; ilgisiz yayıncıların rakip eklentileri yinelenen sayılmıyor ([B13], arama özeti).

### Maliyet: zayıf
- Chrome kaydı bir kez 5 dolar ([ilk belge](2026-12-22-on-firsat.md), [5i]). Sunucu gerekmez (varsayım).
- Asıl maliyet bakımdır: iki hizmetin sayfa yapısı değiştikçe düzeltme gerekir (varsayım). Sıklığı **ölçülemedi**.

### Risk: güçlü (adayın aleyhine)

Yalnız madde ve bağlantı verilir; hukuki yorum yapılmaz. **Güçlü** olan yalnız okunan Anthropic maddeleridir.

| Kaynak | Madde | Durum |
|---|---|---|
| Anthropic tüketici koşulları, 3. bölüm [B14] | İzin verilenin dışında hizmetten veri taramayı, kazımayı ve toplamayı yasaklıyor. Ayrı madde, API anahtarı ya da açık izin dışında bot, betik ya da başka otomatik yolla erişimi yasaklıyor | okundu; yürürlük 8 Ekim 2025 |
| Anthropic tüketici koşulları, 4. bölüm [B14] | Çıktıdaki haklar, koşullara uymak şartıyla kullanıcıya devrediliyor | okundu |
| OpenAI kullanım koşulları, "What you cannot do" [B15] | Veriyi ya da çıktıyı otomatik ya da programla çekmek yasak sayılıyor | arama özeti; güncel sürüm doğrulanmadı |
| Chrome Web Store, Limited Use [B16] | Kullanıcı verisi yalnız açıklanan tek amaç için kullanılabilir; veri işleyen eklenti gizlilik politikası yayımlar | arama özeti |

- Mağaza kurallarında bu tür eklentiyi adıyla yasaklayan bir madde aramada görülmedi; benzerleri mağazada yayında.
- Anthropic koşullarında tarayıcı eklentisini adıyla anan madde görülmedi ([B14], okundu). Kullanıcının kendi açtığı sohbeti kaydetmenin yukarıdaki maddelere girip girmediği belirsizdir.
- **En güçlü "yapma" nedeni:** ucuz ve kalabalık bir pazarda, iki sağlayıcının tek kararıyla (yerleşik düğme ya da koşulların uygulanması) biten bir ürün.

## 3. Ajan çalışma düzeni kiti

### Talep: zayıf
- **Satıcıdan bağımsız satış kanıtı: zayıf bir işaret var.** TrustMRR, claudekit.cc için bugüne dek 83.281 dolar, son 30 günde 1.852 dolar gelir gösteriyor; gelirin ödeme sağlayıcısı anahtarıyla doğrulandığını yazıyor ([C1], arama özeti; kayıt 13 Kasım 2026). Sayfa açılamadı.
- Aynı kayıtta aylık yinelenen gelir 28 dolar, etkin abonelik 8. Gelirin neredeyse tamamı tek seferlik satıştan geliyor olmalı (çıkarım).
- Aynı adlı başka bir ürün de var ([C2]: son 30 günde 66 dolar); sayılar karıştırılmamalı.
- Bu gelir hazır ajan ve komut paketine aittir. Kilit, risk sınıfı ve kapı düzenine para ödendiğini göstermez.

### Rekabet: zayıf

Kanıt okunmuş resmî belgedir; ama sağlayıcının kendi ürünü hakkındaki anlatımı olduğundan **zayıf** sayıldı.

| Parça | Claude Code'da karşılığı | Hüküm |
|---|---|---|
| İş kilidi | Ajan takımında ortak iş listesi; üye sahipsiz işi kendisi alıyor. Deneysel, varsayılan kapalı; takım tek oturuma bağlı ([C3], okundu) | kısmen |
| Yola göre risk sınıfı | Claude Approvals: `.claude/approvals.yml` içinde yol başına kaç kişinin onaylayacağı; birden çok kural uyarsa en sıkısı geçerli ([C4], [C5], okundu) | var |
| Birleştirme kapısı | Aynı ürün PR'a denetim ekliyor; GitHub'da zorunlu yapılırsa birleştirmeyi engelliyor. CI sonucunu okumuyor, CI ayrı zorunlu denetim kalıyor ([C4], [C6], okundu) | var |
| Devir kaydı | Proje hafızası sonraki bulut oturumlarına taşınıyor ([C7]); yerel oturum sürdürülebiliyor ([C8]) (okundu). Beş satırlık, işe bağlı devir kaydı görülmedi | kısmen |

- Claude Approvals açık beta ve yalnız Team ve Enterprise planlarında; model koşuları kullanım kredisinden ücretleniyor ([C4], okundu). Başlangıç politikalarını zorlamadan önce yazma yetkili iki kişi istiyor ([C6], okundu).
- Dolayısıyla tek kişilik bireysel plan bugün bu ürünün dışındadır. Adayın kalan boşluğu budur ve sağlayıcı planı genişletirse kapanır (çıkarım).
- #377'deki "kalır" değişmez: oradaki ölçüt **ücretsiz** tek araçtı, Approvals ücretlidir.

### Fiyat: zayıf
- ClaudeKit için iki kaynak çelişiyor: bir kez 49 dolar ([ilk belge](2026-12-22-on-firsat.md), [10d]) ve bir kez 99 dolar ([C1]); ikisi de arama özeti.
- Başka bir kit ayda 14,99 dolar ([C9], arama özeti; satıcı iddiası). Ücretsiz seçenekler ilk belgededir ([10f], [10g]).

### Dağıtım: yok
- Bu düzeni arayan alıcının nereden geldiğini gösteren kanıt bulunamadı. GitHub'da ücretsiz çekirdek yolu varsayımdır.

### Maliyet: zayıf
- Sunucu gerekmez (varsayım). Sağlayıcının belge dizininde kapı, inceleme ve onay için ayrı sayfalar bulunuyor ([C10], okundu); alan hızlı değiştiğinden bakım sürekli olur (çıkarım).
- **Depoya özgü bilgi çıkarılınca kalan parçalar** (bu depodan okundu):

| Parça | Dosya | Çıkarılması gereken |
|---|---|---|
| Kapı betiği ve testi | `.github/kapi/kapi.py`, `test_kapi.py`, `fixtures/` | `kopru` ve `mobil` grup adları |
| Yol sınıfları | `.github/kapi/yollar.yml` | desenlerin çoğu bu depoya özgü; biçim kalır |
| Ayar | `.github/kapi/ayar.json` | hesap adları, kimlikler, iş adları |
| Kapı ve onay akışları | `.github/workflows/kapi.yml`, `onay.yml` | ortam ve uygulama kurulumu |
| İş akışı ve talimat denetimi | `.github/ci/bekci.py`, `talimat.py` | kapı istisnaları, dosya listeleri |
| Kilit ve devir | `.claude/skills/fos-yurut/SKILL.md`, `fos-lider/SKILL.md` | rol adları, dil, kurucu kuralları |
| İşletim kuralları | `docs/yonetim/ISLETIM.md` | büyük bölümü; geriye boş şablon kalır |

`sayim.py`, `kopru.ps1` ve `mobil.sh` bu deponun dillerine bağlıdır; kitte yer almaz. İş kilidi bugün kod değil, skill metnindeki git adımlarıdır.

### Risk: zayıf
- Kurulum GitHub Uygulaması, ortam sırrı ve kural kümesi ister (bu depodaki kurulum). Yabancının bunu kaç dakikada bitireceği **ölçülemedi**.
- **En güçlü "yapma" nedeni:** dört parçanın ikisini sağlayıcı resmî ürün olarak veriyor. Kit, sağlayıcının bir plan kararıyla değerini yitirebilir.

## Kurucunun elle bakması gerekenler

[Ucuz sınama](2026-12-22-ucuz-sinama.md) listesindeki beş madde orada geçerlidir. Yeni maddeler, her biri tek adım:

1. **Aday 1.** Kalemli tablette `dart_pdf_editor` canlı tanıtımını ([A17]) açıp çizim hissini hazır motorla karşılaştırmak. Fark görülmezse aday 1 için soru kalmaz.
2. **Aday 2.** ChatGPT'de bir sohbetin menüsünde PDF ya da dışa aktarma seçeneği olup olmadığına bakmak.
3. **Aday 2.** OpenAI koşullarının güncel sayfasında ([B15]) "What you cannot do" listesini okumak.
4. **Aday 3.** TrustMRR'deki ClaudeKit sayfasını ([C1]) açıp geliri ve doğrulama notunu görmek.
5. **Aday 3.** Claude hesabının planına bakmak: bireysel plansa Claude Approvals kullanılamaz.

## Sınırlar

- Bulut ağından pub.dev, Claude Code belgeleri, Claude yardım sayfası ve Anthropic koşulları açıldı. OpenAI, Chrome Web Store, TrustMRR, Paperlet, Paddle, Reddit ve Stack Overflow açılamadı.
- Oturumun GitHub erişimi yalnız bu depoyu kapsıyor; başka depo ve kayıt okunmadı. Müşteriyle görüşülmedi, hiçbir ürün denenmedi.

## Kaynaklar

Okundu: [A5]–[A13], [A16], [B3], [B14], [C3]–[C8], [C10]. Arama özeti: [A1]–[A4], [A14], [A15], [B1], [B2], [B4]–[B13], [B15], [B16], [C1], [C2], [C9]. Bu işte açılmadı, adresi paketin README dosyasından: [A17].

[A1]: https://github.com/Frerol/doxa-pdf/issues/6
[A2]: https://www.syncfusion.com/forums/166334/add-textbox-drawing-and-or-highlighting
[A3]: https://www.syncfusion.com/feedback/58046/render-the-unsupported-annotations
[A4]: https://www.syncfusion.com/forums/196958/live-edits-to-pdf
[A5]: https://pub.dev/packages/dart_pdf_editor/versions/16.6.0
[A6]: https://pub.dev/packages/paperlet
[A7]: https://pub.dev/packages/flutter_pdf_annotations
[A8]: https://pub.dev/packages/pdf_annotations
[A9]: https://pub.dev/packages/nutrient_flutter
[A10]: https://pub.dev/packages/compdfkit_flutter
[A11]: https://pub.dev/packages/syncfusion_flutter_pdfviewer
[A12]: https://pub.dev/packages/signature
[A13]: https://pub.dev/packages/pdf_document/versions/16.6.0
[A14]: https://www.vendr.com/marketplace/pspdfkit
[A15]: https://medium.com/@kiranbjm/paperlet-90fc23558498
[A16]: https://pub.dev/packages/paperlet_pro
[A17]: https://dart-pdf-demo.web.app
[B1]: https://community.openai.com/t/export-an-individual-chatgpt-conversation/1388626
[B2]: https://community.openai.com/t/exporting-one-old-chat-now-requires-exporting-my-300-conversations/1400758
[B3]: https://support.claude.com/en/articles/9450526-how-can-i-export-my-claude-data
[B4]: https://help.openai.com/en/articles/7260999-how-do-i-export-my-chatgpt-hi
[B5]: https://clicktab.io/guides/export-chatgpt-to-pdf
[B6]: https://tactiq.io/learn/export-chatgpt-conversation
[B7]: https://chromewebstore.google.com/detail/chatgpt-exporter-chatgpt/ilmdofdhpnhffldihboadndccenlnfll
[B8]: https://chrome-stats.com/d/ilmdofdhpnhffldihboadndccenlnfll
[B9]: https://www.superchargebrowser.com/library/best-chatgpt-chrome-extensions-2026/
[B10]: https://chromewebstore.google.com/detail/ai-chat-exporter/ommhdalgmeblbobfapgeomipinhieifo
[B11]: https://chatgpttopdfextension.com/pricing/
[B12]: https://chromewebstore.google.com/detail/claude-power-exporter/igonahlocjaagmdbapibkobhnhobekih
[B13]: https://developer.chrome.com/webstore/spam-faq
[B14]: https://www.anthropic.com/legal/consumer-terms
[B15]: https://openai.com/policies/row-terms-of-use/
[B16]: https://developer.chrome.com/docs/webstore/program-policies/limited-use
[C1]: https://trustmrr.com/startup/claudekit
[C2]: https://trustmrr.com/startup/claudekit-1
[C3]: https://code.claude.com/docs/en/agent-teams
[C4]: https://code.claude.com/docs/en/approvals
[C5]: https://code.claude.com/docs/en/approvals-policy
[C6]: https://code.claude.com/docs/en/approvals-setup
[C7]: https://code.claude.com/docs/en/claude-projects
[C8]: https://code.claude.com/docs/en/sessions
[C9]: https://theclaudekit.com/blog/claude-code-kits-vs-free-prompt-packs
[C10]: https://code.claude.com/docs/llms.txt
