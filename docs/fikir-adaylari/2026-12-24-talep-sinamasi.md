# Talep sınaması: üç aday, dört kanıt

Tarih: 24 Aralık 2026. Hazırlayan: Yürütücü (iş #396). Belge öneridir; ürün seçmez, karar yazmaz. Değerlendirme Lider'in, karar kurucunundur. Önceki belgeler: [on ürün fırsatı](2026-12-22-on-firsat.md) ("ilk belge"), [ucuz sınama](2026-12-22-ucuz-sinama.md), [derin inceleme](2026-12-22-derin-inceleme.md), [saha raporu incelemesi](2026-12-22-saha-raporu-inceleme.md), [ikinci tur](2026-12-22-ikinci-tur.md).

## Kısa sonuç

- **Hiçbir adayda güçlü kanıt yok.** Üçünde de dört kanıtın üçü zayıf, biri "bulunamadı".
- Eksik kanıt adaydan adaya değişiyor: 1. ve 10. adayda ölçülmüş kazanç, 8. adayda ücretsiz ve izinli dağıtım yolu bulunamadı.
- Yeni ölçüt (#327) 1. ve 8. adayı yalnız "ücretsiz ya da ucuz rakip var" diye düşürmez. Bu okuma ikisinin lehine güçlü kanıt da getirmedi.

## Okuma kuralları

- **okundu:** sayfa bu oturumda açıldı. **arama özeti:** sayfa açılmadı ya da ağ izninde kapalıydı; bilgi arama sonucunun özetinden geldi, eksik ya da yanlış olabilir. **satıcı iddiası:** bilgiyi ürünü ya da rakibini satan yazıyor. **varsayım:** kaynağı olmayan tahmin. **çıkarım:** kaynaklardan çıkarılan yorum.
- Kanıt gücü: **güçlü** yalnız okunmuş ve satıcıdan bağımsız kaynağa dayanır; yalnız arama özeti en çok **zayıf**tır. En az iki sorgudan sonra kanıt çıkmadıysa **bulunamadı** yazılır; "yok" demek değildir.
- Yeni kaynakların okuma tarihi 24 Aralık 2026'dır. Önceki belgeden alınan bulgu 22 Aralık tarihlidir ve o belgeye bağlanır.
- İndirme, yıldız ve beğeni ödeme kanıtı sayılmadı.

## Aday 1. Flutter kalem ve PDF kiti

| Kanıt | Bulgu | Durum | Güç |
|---|---|---|---|
| Belirli müşteri kesimi | PDF üstüne elle çizim isteyen Flutter uygulaması yaptıran küçük iş sahipleri. Bulundukları yer: serbest iş siteleri. İki ilan görüldü: Android ve iPad için, yerel PDF'e çizip kopyasını kaydeden uygulama ([F1]); elle çizimle PDF düzenleyip kaydeden uygulama ([F2]; yalnız başlığı görüldü). İlan sahiplerinin küçük işletme olduğu çıkarımdır | arama özeti | zayıf |
| Ölçülebilir kazanç | Bu özelliği elle yazmanın aldığı süreyi ya da parayı ölçen kaynak çıkmadı (sorgu S1, S2) | — | **bulunamadı** |
| Dağıtım yolu | pub.dev. Dizinde ticari lisanslı paket yayında: Nutrient'in paketi kullanım için lisans istiyor ([F3], okundu). pub.dev politikasında ticari paketi yasaklayan madde görülmedi ([F4], okundu). Kesimin orada kit aradığı ise çıkarımdır | okundu; çıkarım | zayıf |
| Ödeme isteği işareti | [F1] ilanına 25 teklif gelmiş, ortalaması 6.558 Hindistan rupisi; bu istenen ücrettir, ödenen değil. Nutrient için Capterra'da "Overpriced and Multi-Year Lock-in Required" başlıklı, 1/5 puanlı bir değerlendirme var ([F5]) | arama özeti | zayıf |

- **Ücretsiz rakibe karşı neden ödenir:** Alıcı, ücretsiz `dart_pdf_editor`'dan ([derin inceleme](2026-12-22-derin-inceleme.md), [A5]) belirgin biçimde iyi bir çizim hissi ya da garantili destek için öder (varsayım; kaynak bulunamadı).
- Teklif veren geliştirici ücretsiz paketi kullanıp işi bitirebilir. İlan, uygulamaya para ayrıldığını gösterir; kite para ödeneceğini göstermez (çıkarım).
- [F5] iki yönlü okunur: pahalı kitten yakınan biri vardır, ama kesimi eğitim yönetimi olarak yazılıdır ve Flutter kullandığı görülmedi.
- **Sonuç:** güçlü 0, zayıf 3, bulunamadı 1.
- **En güçlü "yapma" nedeni:** satılacak dört özelliğin dördü de ücretsiz bir pakette hazır ([derin inceleme](2026-12-22-derin-inceleme.md), okundu) ve ona rağmen ödeyecek alıcı bulunamadı.
- **Eski hükümle fark:** derin inceleme "düşer" demişti; ölçütü ücretsiz bir paketin dört özelliği birlikte vermesiydi. #327 ile bu tek başına ret nedeni olmaktan çıktı. Değişen ölçüttür; rakip bulgusu değişmedi.

## Aday 8. Saha fotoğraf raporu

| Kanıt | Bulgu | Durum | Güç |
|---|---|---|---|
| Belirli müşteri kesimi | CompanyCam'i pahalı bulan küçük yükleniciler. Bulundukları yer: Capterra değerlendirmeleri ([ilk belge](2026-12-22-on-firsat.md), [8a]) ve Jobber topluluğu; orada bir kullanıcı CompanyCam'i pahalı ve gereksiz buluyor ([G1]) | arama özeti | zayıf |
| Ölçülebilir kazanç | Para: CompanyCam'in giriş planı yıllık ödemeyle ayda 63 dolar ([G2]), yani yılda 756 dolar (hesap); Provaro bir kez yaklaşık 10 dolar ([saha incelemesi](2026-12-22-saha-raporu-inceleme.md), [D1]). Süre: CompanyCam'in müşteri öyküsünde haftada 2–4 saat ([G3]) | arama özeti; süre satıcı iddiası | zayıf |
| Dağıtım yolu | Bu kesime ulaşan, ücretsiz ve tanıtıma izin veren kanal çıkmadı (sorgu S3, S4). Bakılan bir meslek forumu tanıtım yazısını yasaklıyor, çünkü reklam verenler yer için ödüyor ([G4], arama özeti) | — | **bulunamadı** |
| Ödeme isteği işareti | Bir CompanyCam kullanıcısı ayda yaklaşık 100 dolar ödediğini ve bunun bütçesine fazla geldiğini yazıyor ([ilk belge](2026-12-22-on-firsat.md), [8a]). Bir SiteCam değerlendirmesi abonelik yerine tek seferlik satın alma istiyor ([G5]) | arama özeti | zayıf |

- **Ücretsiz rakibe karşı neden ödenir:** Alıcı, abonelikten kurtulmak için tek seferlik öder ([G5], arama özeti); aynı sözü bugün Provaro da veriyor.
- Para kazancı bu ürüne özgü değildir: aynı tasarrufu Provaro da sağlar (çıkarım). CompanyCam fiyat listeleri birbirini tutmuyor ([G2]; [ilk belge](2026-12-22-on-firsat.md), [8b]).
- Uygulama mağazası bir satış yeridir; Apple kaydı yılda 99 dolar olduğu için "ücretsiz" ölçütünü karşılamaz ([saha incelemesi](2026-12-22-saha-raporu-inceleme.md), [D11], okundu).
- **Sonuç:** güçlü 0, zayıf 3, bulunamadı 1.
- **En güçlü "yapma" nedeni:** aynı dilim, aynı satış biçimiyle zaten satılıyor ve yeni ürünü kesime duyuracak ücretsiz bir yol bulunamadı.
- **Eski hükümle fark:** saha incelemesi "düşer" demişti; ölçütü ucuz ve hazır bir rakibin dört özelliği birlikte vermesiydi. #327 ücretsiz rakibi tek başına ret nedeni saymıyor; Provaro ücretli olduğu için kural burada benzetmeyle uygulandı (çıkarım). O belgede atlanan talep, fiyat ve dağıtım burada kısmen dolduruldu.

## Aday 10. Ajan çalışma düzeni kiti

| Kanıt | Bulgu | Durum | Güç |
|---|---|---|---|
| Belirli müşteri kesimi | Aynı depoda birden çok Claude Code oturumu koşturan tek kurucular. Bulundukları yer: Medium, DEV ve Hacker News. Biri, bir oturumun öbürünün kaydedilmemiş işini süpürdüğünü yazıyor ([H1]); biri, ajanların iş yerine birbirine durum raporu ürettiğini ([H2]) | arama özeti | zayıf |
| Ölçülebilir kazanç | Çakışma ya da devir yüzünden yitirilen süreyi ölçen kaynak çıkmadı (sorgu S5, S6). İnceleme yükü anketleri var, ama bu düzenin kazancını ölçmüyor | — | **bulunamadı** |
| Dağıtım yolu | İki yol: kendi eklenti pazarını açmak; Anthropic'in dizinine başvurmak. Dizindeki eklenti Claude Code kullanıcısına da ulaşıyor; başvuru ücretli claude.ai planı istiyor ([H3], okundu). Ücretli kite izin verilip verilmediği okunan sayfada görülmedi | okundu; eksik | zayıf |
| Ödeme isteği işareti | Benzer bir kit için ödeme sağlayıcısına bağlı gelir kaydı: toplam 83.281 dolar ([derin inceleme](2026-12-22-derin-inceleme.md), [C1]). Ters yönde: bir yazı, Gumroad'da başlangıç kitlerinin neredeyse hiç satmadığını öne sürüyor ([H4]); dayandığı veri kümesinde ürünlerin yalnız %8,9'unun satış sayısı var ([H5]) | arama özeti | zayıf |

- **Ücretsiz rakibe karşı neden ödenir:** Alıcı, dört parçayı kendisi birleştirip sınamak yerine hazır kurulu ve denenmiş düzene öder (varsayım; kaynak bulunamadı).
- [C1] geliri hazır ajan ve komut paketine aittir; kilit, risk sınıfı ve kapıya ödendiğini göstermez ([derin inceleme](2026-12-22-derin-inceleme.md)).
- Claude Approvals bugün de yalnız Team ve Enterprise planlarında ve açık betada ([H6], okundu). Bireysel plan boşluğu sürüyor. Oturumları ayrı çalışma kopyasına ayırma ise üründe hazır ([H7], okundu); bu, kilit parçasının değerini azaltır (çıkarım).
- **Sonuç:** güçlü 0, zayıf 3, bulunamadı 1.
- **En güçlü "yapma" nedeni:** dört parçanın ikisini sağlayıcı kendi ürünü olarak veriyor ([derin inceleme](2026-12-22-derin-inceleme.md)); kalan parçaların kazandırdığı süreyi gösteren hiçbir ölçüm bulunamadı.
- **Eski hükümle fark:** derin inceleme dağıtıma "yok" demişti; orada aranan, alıcının nereden geldiğini gösteren kanıttı. Burada ölçüt, kesime ulaşan ücretsiz ve izinli bir kanaldır; [H3] bunun bir bölümünü gösteriyor. Alıcının o kanaldan geldiğine dair kanıt hâlâ yoktur.

## Yan yana

| | 1. Kalem ve PDF kiti | 8. Saha fotoğraf raporu | 10. Ajan düzeni kiti |
|---|---|---|---|
| Belirli müşteri kesimi | zayıf | zayıf | zayıf |
| Ölçülebilir kazanç | bulunamadı | zayıf | bulunamadı |
| Dağıtım yolu | zayıf | bulunamadı | zayıf |
| Ödeme isteği işareti | zayıf | zayıf | zayıf |
| Güçlü / zayıf / bulunamadı | 0 / 3 / 1 | 0 / 3 / 1 | 0 / 3 / 1 |
| Ücretsiz rakibe karşı neden | varsayım | arama özeti | varsayım |
| Eski hüküm | düşer | düşer | kalır |

Dışarıda kalan iki aday yeniden okunmadı; eski hükümleriyle:

| Aday | Eski hüküm | Neden dışarıda |
|---|---|---|
| 5. Sohbet dışa aktarma eklentisi | düşme sınaması ölçülemedi ([ucuz sınama](2026-12-22-ucuz-sinama.md)); risk **güçlü**, adayın aleyhine ([derin inceleme](2026-12-22-derin-inceleme.md)) | hizmet koşulu riski |
| iOS 27 PDF onarımı | kalır; altı başlığın altısı da zayıf ([ikinci tur](2026-12-22-ikinci-tur.md)) | #327'deki öncelik kuralı |

**Okuma:**

1. Sayıca önde olan aday yok; üçü de 0 / 3 / 1.
2. Para farkını sayıyla gösterebilen tek aday 8'dir, ama aynı farkı bugün bir rakip de sunuyor.
3. Benzer ürüne toplu ödeme kaydı olan tek aday 10'dur; kayıt arama özetidir ve başka tür bir kite aittir.
4. Aradaki farklar güvenilir değildir: ödeme satırlarının tümü arama özetine dayanıyor; tek sayfanın okunması tabloyu değiştirebilir.

## Kurucunun elle bakması gerekenler

1. **Aday 1.** [F1] ilanını açıp bütçeye ve işin birine verilip verilmediğine bakmak. İş verilmişse ödeme satırı güçlenebilir; verilmemişse yalnız istek olarak kalır.
2. **Aday 8.** Jobber topluluğundaki başlığı ([G1]) açıp yanıtlarda tek seferlik ödemeye razı olduğunu yazan bir yüklenici olup olmadığına bakmak. Yoksa ödeme satırı iki tekil yoruma dayalı kalır.

## Sorgular

Yalnız "bulunamadı" satırlarının sorguları numaralıdır.

- **S1 (aday 1, kazanç):** `how long to implement PDF annotation drawing in Flutter app weeks developer blog custom ink pdf build vs buy`
- **S2 (aday 1, kazanç):** `Flutter note taking app developer built own ink engine months handwriting latency PDF annotation package missing`
- **S3 (aday 8, dağıtım):** `contractor forum self promotion rules app developer post ContractorTalk OR InterNACHI forum vendor announcement free`
- **S4 (aday 8, dağıtım):** `snagging inspector OR small builder community where to share new app free listing forum Facebook group rules tradespeople app launch`
- **S5 (aday 10, kazanç):** `multiple coding agents parallel overwrite each other's work merge conflicts hours lost solo developer Claude Code`
- **S6 (aday 10, kazanç):** `indie hackers solo founder running several Claude Code sessions lost work handoff agents broke main branch hours per week coordination`

Öteki sorgular:

- **Aday 1:** `Flutter developer hire PDF annotation stylus handwriting freelance job budget Upwork`; `Flutter app PDF annotation drawing handwriting project budget freelancer.com "PDF" "annotate" Flutter tablet stylus client looking for developer`; `Flutter-Based PDF Annotation App freelancer.com project budget Android iPad draw write local PDF save annotated copy`; `تطبيق Flutter للتعديل على ملفات ال Pdf عن طريق الرسم باليد مستقل ميزانية`; `"Flutter" PDF ink annotation commercial SDK we pay license PSPDFKit Nutrient cost too high indie developer`; `PSPDFKit Nutrient customer review Flutter license price paid "per year" small company annotation SDK switched because cost`; `Capterra Nutrient SDK review "Overpriced and Multi-Year Lock-in Required" small company B2B product`; `Reddit r/FlutterDev rules promote paid package OR library post allowed`.
- **Aday 8:** `contractor photo documentation time saved per week hours daily report survey construction field crews photo reports`; `snagging surveyor forum time writing up inspection report photos hours per report Word study site inspection report preparation time measured`; `reddit CompanyCam too expensive alternative small contractor would pay one-time photo report app`; `CompanyCam reviews "I" pay solo contractor cost per month one man operation inspector photo report hours write up reports at night`; `forum home inspector OR handyman OR roofer "photo report" takes hours Word document photos looking for app no subscription willing to pay`; `one-person contractor inspector paid for photo report app review "one time purchase" saves hours reports App Store user review SiteCam OR "Site Report" OR Timemark`.
- **Aday 10:** `bought Claude Code kit paid worth it review workflow template purchase solo developer`; `"I paid" OR "I bought" OR "I purchased" ClaudeKit OR "Claude Code" starter kit subagents workflow honest experience reddit`; `Gumroad Claude Code templates sales revenue indie hacker sold copies agent workflow kit customers paid`; `Gumroad products analyzed boilerplates starter kits almost zero sales 146k products dev.to`; `hire freelancer set up Claude Code workflow hooks subagents guardrails CI for my repository Upwork job budget`; `r/ClaudeAI self-promotion rules OR "Show HN" guidelines OR awesome-claude-code submit resource paid product allowed`; `survey developers time spent reviewing fixing AI agent generated code hours per week 2026 parallel agents handoff context loss`.

Kit satın almış bağımsız bir kullanıcının deneyim yazısı ve bu düzeni kurdurmak isteyen bir ilan çıkmadı.

## Sınırlar

- Açılan alan adları: `pub.dev` ve `code.claude.com`. Capterra, Freelancer, Mostaql, Jobber, App Store, CompanyCam, HeatingHelp, DEV, Medium, Hacker News ve TrustMRR ağ izninde kapalıydı; aşılmaya çalışılmadı.
- Hiçbir ürün denenmedi, kimseyle görüşülmedi, kayıt açılmadı.

## Kaynaklar

Okundu: [F3], [F4], [H3], [H6], [H7]. Arama özeti: [F1], [F2], [F5], [G1]–[G5], [H1], [H2], [H4], [H5]; bunlardan [G3] satıcı iddiasıdır. [A5] ve [C1] derin incelemenin, [D1] ve [D11] saha incelemesinin, [8a] ve [8b] ilk belgenin kaynaklarıdır.

[F1]: https://www.tr.freelancer.com/projects/flutter/Flutter-Based-PDF-Annotation-App.html
[F2]: https://mostaql.com/project/1004623
[F3]: https://pub.dev/packages/nutrient_flutter/license
[F4]: https://pub.dev/policy
[F5]: https://www.capterra.com.au/software/171174/pspdfkit-sdk
[G1]: https://community.getjobber.com/discussions/integrations/is-companycam-worth-it-if-you-already-use-jobber-for-job-photos-and-documentatio/14760
[G2]: https://www.capterra.com/p/171143/CompanyCam/pricing/
[G3]: https://companycam.com/case-studies/nolan-painting
[G4]: https://forum.heatinghelp.com/discussion/130036/rules
[G5]: https://apps.apple.com/us/app/sitecam-construction-photo-app/id1496710535?see-all=reviews&platform=iphone
[H1]: https://medium.com/@tejas-sharma/multiple-claude-code-sessions-in-one-folder-the-rules-i-wrote-f8e25b9d5104
[H2]: https://news.ycombinator.com/item?id=47245373
[H3]: https://code.claude.com/docs/en/plugins/publish
[H4]: https://dev.to/solobillions/i-analyzed-146k-gumroad-products-heres-what-actually-makes-money-5e8i
[H5]: https://insightraider.com/en/state-of-gumroad-2026
[H6]: https://code.claude.com/docs/en/approvals
[H7]: https://code.claude.com/docs/en/worktrees
[A5]: https://pub.dev/packages/dart_pdf_editor/versions/16.6.0
[C1]: https://trustmrr.com/startup/claudekit
[D1]: https://apps.apple.com/cl/app/provaro-job-photo-reports/id6800068309?l=en-GB
[D11]: https://developer.apple.com/programs/enroll/
[8a]: https://www.capterra.com/p/171143/CompanyCam/reviews/
[8b]: https://www.softwareadvice.com/field-service/companycam-profile/
