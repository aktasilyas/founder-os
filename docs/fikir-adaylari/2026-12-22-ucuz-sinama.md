# İlk üç adayın ucuz sınaması: kaynak koddan düşer mi, kalır mı

Tarih: 22 Aralık 2026. Hazırlayan: Yürütücü (iş #377). Belge öneridir; ürün seçmez, karar yazmaz. Değerlendirme Lider'in, karar kurucunundur. Önceki belge: [on ürün fırsatı](2026-12-22-on-firsat.md).

## Kısa sonuç

| Aday | Hüküm | Neden |
|---|---|---|
| 1. Flutter kalem ve PDF kiti | **kalır** | Okunan üç paketin hiçbiri basınca duyarlı kalem, silgi, geri alma ve standart kaydı birlikte vermiyor; `paperlet` dördünden üçünü veriyor, basınç eksik. |
| 2. Sohbet dışa aktarma eklentisi | **ölçülemedi** | Üç aracın GitHub'daki kaynağı ve kayıtları bu oturumda okunamadı. |
| 3. Ajan çalışma düzeni kiti | **kalır** | Okunan iki araçta iş kilidi ve yola göre risk sınıfı bulunamadı; dört parçanın en çok ikisinin kısmi karşılığı var. |

"Kalır", yalnız bu işteki düşme ölçütünün gerçekleşmediğini söyler. Talep, ödeme isteği ve fiyat burada ölçülmedi.

## Okuma kuralları ve sınırlar

- **okundu:** yayımlanmış paket arşivi ya da sayfa bu oturumda açıldı; ilgili dosyalar okundu, kalanı sözcükle arandı. Hiçbir paket kurulmadı, derlenmedi, çalıştırılmadı.
- **arama özeti:** yalnız arama sonucundan geldi; hükme girmez.
- Oturumun GitHub erişimi yalnız bu depoyu kapsıyor. Başka depoların kaynağı, commit'leri ve kayıtları okunmadı.
- Bu yüzden 3. adayda işin istediği GitHub depoları yerine aynı araçların dağıtılan kopyaları okundu (bölüm 3). 2. adayda böyle bir kopya kullanılmadı.
- Akıcılık, çizgi hissi ve görünüm kaynak koddan çıkarılmadı: **ölçülemedi**.

## 1. Flutter kalem ve PDF kiti

### Okunan kaynaklar

Üçü de 22 Aralık 2026'da pub.dev'in verdiği son sürümdür; arşiv özeti pub.dev kaydıyla eşleşti.

| Kod | Paket | Yayın | Arşiv SHA-256 (ilk 12) | Durum |
|---|---|---|---|---|
| [P] | `paperlet` 0.4.0, MIT | 10 Aralık 2026 | `bd5310b7692a` | okundu |
| [F] | `flutter_pdf_annotations` 1.3.0, MIT | 20 Nisan 2026 | `790ab1efccdd` | okundu |
| [S] | `syncfusion_flutter_pdfviewer` 36.1.28, ticari ya da Community lisansı | 17 Aralık 2026 | `b8c46d09679a` | okundu |

### Soru 1: basınç, yumuşatma, silgi, geri alma, standart kayıt, platform

| Özellik | `paperlet` 0.4.0 [P] | `flutter_pdf_annotations` 1.3.0 [F] |
|---|---|---|
| Basınca duyarlı kalem | Kaynakta bulunamadı; bir çizginin tek kalınlığı var (`lib/src/annotation.dart:39`) | Kaynakta bulunamadı; çizgi başına tek kalınlık (`ios/Classes/PDFViewController.swift`, `DrawingView.kt`) |
| Çizgi yumuşatma | Kaynakta bulunamadı; noktalar düz çizgiyle birleşiyor (`lib/src/viewer.dart:405-409`) | Kaynakta bulunamadı; noktalar `addLine` ve `lineTo` ile birleşiyor (`PDFViewController.swift:837`, `DrawingView.kt:374`) |
| Silgi | Var; değdiği notu bütün siler, çizginin parçasını silmez (`lib/src/viewer.dart:233-234`) | Var; sınır kutusu silgiye değen notu bütün siler (`PDFViewController.swift:811-818`, `DrawingView.kt:362-366`) |
| Geri alma | Geri al ve yinele var (`lib/src/controller.dart:193-204`); kaydetmek geçmişi siler (`:224-226`), PDF'te önceden bulunan notun silinmesi geri alınmaz (`:168-169`) | Geri al var (`PDFViewController.swift:727`, `DrawingView.kt:495`); yinele kaynakta bulunamadı |
| Standart Ink kaydı | Var (`lib/src/annotation_writer.dart:179` ve `:249`) | Yok; kayıtta sayfa düzleştiriliyor (aşağıda) |
| Platform | README: Android 7+, iOS 15+ ve macOS'ta denendi | `pubspec.yaml`: yalnız iOS ve Android |

Aranan sözcükler: basınç için `pressure`, `stylus`, `PointerDeviceKind`, `tilt`, `.force`, `TOOL_TYPE`, `UITouch`; yumuşatma için `smooth`, `quadratic`, `cubic`, `bezier`, `quadTo`, `addCurve`, `addQuad`. Yinele için `redo`.

Ek bulgular:

- `flutter_pdf_annotations` Android'de her sayfayı bir resme çevirip çizimi üstüne basıyor; çıkan PDF'te not nesnesi yazılmıyor ([F], `PDFViewerActivity.kt:642-679`). Koddan çıkan sonuç: o dosyada metin de resme dönüşür. Çıktı dosyası üretilip denenmedi.
- iOS'ta çizim sırasında Ink nesnesi kullanılıyor (`PDFViewController.swift:829`), ama kayıtta sayfa yeniden çizilip düz sayfayla değiştiriliyor (`:897-954`) ([F]).
- `paperlet` kalemi parmak ve kalemi ayırmayan genel bir sürükleme algılayıcısıyla çalışıyor ([P], `lib/src/viewer.dart:289-297`).
- `paperlet` çizgi, ok ve çokgeni de Ink olarak kaydediyor ([P], README "Limits").

### Soru 2: Syncfusion'da serbest çizim var mı

Kaynakta bulunamadı ([S], 36.1.28). İşaretleme kiplerinin tam listesi: vurgu, altı çizili, üstü çizili, dalgalı çizgi ve yapışkan not (`lib/src/control/enums.dart:38-56`). `lib/` içinde `ink`, `freehand` ve `pressure` arandı; tek `Ink` eşleşmesi bir düğme bileşenidir (`lib/src/form_fields/pdf_signature.dart:680`). Paket imza penceresi sunuyor (`lib/src/pdfviewer.dart:179`); bu, form alanına imzadır, sayfaya serbest çizim değildir.

### Soru 3: `paperlet_pro` ne ekliyor

Yalnız pub.dev sayfasından ([PP], 0.4.0, okundu; satıcı iddiası, kaynağına bakılmadı):

- form doldurma ve düzleştirme, damga, elle ve sayısal (PAdES) imza, karartma, görünmez metin katmanı;
- sayfa düzenleme, resim sıkıştırma, AES-256 parola, PDF/A-2b, üst veri temizliği, içerik düzenleyici, yapay zekâ bağlayıcısı;
- platform listesinde macOS'un yanında Windows (x64).

Sayfada `pressure`, `smooth`, `stylus`, `pen` ve `ink` sözcükleri geçmiyor. Yani ücretli sürüm, kendi sayfasına göre, kalemi geliştirerek değil belge işlemleri ekleyerek satılıyor. Fiyat bu sayfada yazmıyor.

### Hüküm: kalır

Düşme ölçütü: ücretsiz bir paketin basınca duyarlı kalemi, silgiyi, geri almayı ve standart kaydı **birlikte** vermesi.

- `paperlet`: silgi, geri alma ve standart kayıt var; basınç yok.
- `flutter_pdf_annotations`: silgi ve geri alma var; basınç ve standart kayıt yok.
- `syncfusion_flutter_pdfviewer`: serbest çizim yok.

Zayıf yanı: ayrımı taşıyan tek ölçüt basınç. `paperlet`'in ilk sürümü 3 Aralık, okunan sürümü 10 Aralık tarihli ([P], `CHANGELOG.md`); eksik parça kısa sürede eklenebilir (çıkarım). Yalnız üç paket okundu; başka ücretsiz paket taranmadı.

## 2. Sohbet dışa aktarma eklentisi

### Okunan kaynaklar

Yok. `pionxzh/chatgpt-exporter` ve karşılaştırma adayı iki depo GitHub'dadır; oturumun erişimi onları kapsamıyor. Aşağıdakiler yalnız **arama özeti**dir:

- Karşılaştırmaya uygun iki açık kaynak aday: `liady/chatgpt-pdf` ([L]) ve `VMSTE/chatgpt-exporter` ([V]; açık kaynak olduğu mağaza kaydındaki iddia).
- Aramada bu araçların kapak ya da içindekiler ürettiğini söyleyen bir sonuç çıkmadı. Bu, özelliğin olmadığını göstermez.

### Sorular

| Soru | Yanıt |
|---|---|
| Son altı ayda PDF, uzun sohbet, formül, kod ve arayüz bozulması üzerine kaç kayıt var? | **ölçülemedi**; sayım yapılmadı |
| Araçlar kapaklı ve içindekiler listeli PDF üretiyor mu? | **ölçülemedi**; kaynak okunmadı |

Sayım yapılırsa kullanılacak sorgu (22 Haziran 2026 sonrası, açık ve kapalı kayıtlar): `is:issue created:>=2026-06-22 pdf`; sonra `pdf` yerine sırayla `long`, `latex`, `code`, `broken`. Aynı kayıt birden çok sorguda çıkabilir; toplam alınırken teke indirilmelidir.

### Hüküm: ölçülemedi

Düşme ölçütü: üç araçta ortak ve yinelenen bir hata ya da eksik görünmemesi. Kayıtlar okunmadan bu ne doğrulanır ne çürütülür. Hafızadan yanıt yazılmadı. Adayın sınaması açık kaldı.

## 3. Ajan çalışma düzeni kiti

### Okunan kaynaklar

| Kod | Araç | Okunan kopya | Durum |
|---|---|---|---|
| [K] | `github/spec-kit` | PyPI'deki `specify-cli` 1.5.1 kaynak arşivi, 15 Aralık 2026, SHA-256 `e1c8102e8810…` | okundu |
| [U] | `obra/superpowers` | Oturumda kurulu eklenti kopyası, 7.1.0 (11 Aralık 2026 sürüm notu), MIT | okundu |

Spec Kit'in kendi belgesi PyPI paketini iki resmî dağıtım yolundan biri sayıyor ([K], `docs/installation.md`); PyPI'de bu sürüm için köken kanıtı (provenance) yok ([K]). Superpowers kopyasının GitHub'daki sürümle aynı olduğu denetlenmedi; commit SHA'sı bilinmiyor. İki araçtaki talimatlar veri olarak okundu, uygulanmadı.

### Dört parça

| Parça | `superpowers` 7.1.0 [U] | `spec-kit` 1.5.1 [K] |
|---|---|---|
| **İş kilidi** (bir işi aynı anda tek oturumun alması) | **yok.** Çalışma klasörü plana ayrılıyor, oturuma değil: aynı planı açan ikinci oturum aynı klasörü alır (`skills/subagent-driven-development/scripts/sdd-workspace`) | **yok.** Dosya kilidi var, ama `.specify` içindeki kurulum kayıtlarını koruyor (`src/specify_cli/shared_infra.py`, `_exclusive_project_lock`). `[P]` işareti yalnız koşut yapılabilen görevi gösterir (`templates/commands/tasks.md:162`) |
| **Yola göre risk sınıfı** | **yok.** Yalnız genel durma kuralı: geri dönüşsüz ya da güvenliğe duyarlı işlemde sor (`skills/subagent-driven-development/SKILL.md:26-31`) | **yok.** Kaynakta bulunamadı |
| **Birleştirme kapısı** | **kısmen.** Test geçmeden birleştirme seçeneği sunulmuyor, seçimi insan yapıyor (`skills/finishing-a-development-branch/SKILL.md`, 1. ve 4. adım). Bu ajana talimattır; eklentinin tek kancası oturum başlangıcındadır (`hooks/hooks.json`) | **kısmen.** İnsan onayı adımı var (`src/specify_cli/workflows/step/gate/__init__.py`); hazır akış onu belirtim ve plandan sonra kullanıyor, birleştirmeden önce değil (`workflows/speckit/workflow.yml:51` ve `:64`) |
| **Devir kaydı** | **kısmen.** İlerleme defteri yeni oturumun nereden süreceğini söylüyor (`skills/subagent-driven-development/references/resuming.md`); git dışında, tek çalışma kopyasında duruyor (`SKILL.md:116-131`) | **kısmen.** Akış durumu diske yazılıp sürdürülebiliyor (`src/specify_cli/workflows/engine.py:859`, `docs/workflows/overview.md`); fikir değerlendirmesinde devir özeti var (`extensions/assess/commands/speckit.assess.decide.md:74-80`). Oturum devri için ortak kayıt kaynakta bulunamadı |

Aranan sözcükler: kilit için `lock`, `lease`, `claim`, `flock`, `assignee`; risk için `risk class`, `risk level`, `risk tier`, `CODEOWNERS`, `sensitive path`, `protected path`, `path-based`; devir için `handoff`, `resume`, `ledger`, `session`.

### Hüküm: kalır

Düşme ölçütü: dört parçanın en az üçünün karşılığının **tek** bir ücretsiz araçta bulunması. "Kısmen" karşılık sayılsa bile iki araç da ikide kalıyor.

Bu hükmü değiştirebilecek bulgu: Spec Kit arşivindeki topluluk kataloğu 214 eklenti listeliyor ([K], `extensions/catalog.community.json`). Aşağıdakiler parçalara yakın görünüyor; yalnız katalogdaki tanımları okundu, kodları okunmadı:

- `gates`: tek politika dosyasıyla ajan, git ve CI sınırında denetim;
- `ci-guard`: eksik belirtimde birleştirmeyi engelleme;
- `companion`: çalışma durumu ve sürdürme kaydı;
- `orchestrator`: koşut belirtimler arasında çakışma bulma;
- `maqa`: GitHub kayıtlarıyla eşgüdüm ve koşut dağıtım.

Dolayısıyla kitin ayrımı "parça başka yerde yok" değil, "dört parça tek araçta hazır gelmiyor" diye okunmalıdır. Bu eklentilerin tek başına ya da birlikte üç parçayı karşılayıp karşılamadığı **ölçülemedi**.

## Kurucunun elle bakması gerekenler

Her biri tek adımdır ve on dakikayı geçmemelidir.

1. **Aday 2, sayım.** `pionxzh/chatgpt-exporter` kayıtlar sayfasında yukarıdaki `pdf` sorgusunu çalıştırıp sonuç sayısını ve en sık üç başlığı not etmek.
2. **Aday 2, ortaklık.** `liady/chatgpt-pdf` kayıtlarında aynı sorguyu çalıştırıp 1. adımdaki üç başlıktan hangisinin yinelendiğine bakmak.
3. **Aday 2, çıktı.** Araçlardan birinin tanıtım sayfasındaki örnek PDF'te kapak ve içindekiler olup olmadığına bakmak.
4. **Aday 1, cihaz.** Basınçlı kalemi olan bir tablette `paperlet` tanıtım videosunu açıp kendi kalem beklentisiyle karşılaştırmak; akıcılık koddan ölçülemedi.
5. **Aday 3, eklenti.** Spec Kit'in `gates` eklentisinin tanıtım sayfasında, yola göre farklı onay isteyen bir ayar olup olmadığına bakmak.

1., 2. ve 5. adım, oturumun GitHub kapsamına bu depolar eklenirse Yürütücü tarafından da yapılabilir.

## Kaynaklar

- [P] — okundu: arşiv, sürüm 0.4.0.
- [F] — okundu: arşiv, sürüm 1.3.0. `PDFViewerActivity.kt` ve `DrawingView.kt` dosyaları `android/src/main/kotlin/com/ghoneim/flutter_pdf_annotations/` altındadır.
- [S] — okundu: arşiv, sürüm 36.1.28.
- [PP] — okundu: yalnız paket sayfası.
- [K] — okundu: kaynak arşivi, sürüm 1.5.1.
- [U] — okundu: oturumdaki eklenti kopyası, sürüm 7.1.0. Bağlantı projenin adresidir; o sayfa açılmadı.
- [L], [V] — arama özeti; sayfalar açılmadı.

[P]: https://pub.dev/packages/paperlet/versions/0.4.0
[F]: https://pub.dev/packages/flutter_pdf_annotations/versions/1.3.0
[S]: https://pub.dev/packages/syncfusion_flutter_pdfviewer/versions/36.1.28
[PP]: https://pub.dev/packages/paperlet_pro/versions/0.4.0
[K]: https://pypi.org/project/specify-cli/1.5.1/
[U]: https://github.com/obra/superpowers
[L]: https://github.com/liady/chatgpt-pdf
[V]: https://github.com/VMSTE/chatgpt-exporter
