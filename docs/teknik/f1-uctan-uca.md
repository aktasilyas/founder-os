# F1 ana akış: uçtan uca boşluk kaydı

İş: #397. Kanıt tabanı: `main` `d24d3cf` (tam SHA `d24d3cf8f71012e19948694d82d76990bf01e454`); aşağıdaki her `dosya:satır` bu SHA'dadır. Belge kod yazmaz. Bulgular koddan okundu: köprü çalıştırılmadı, test koşulmadı; bir durumun ne sıklıkta çıktığı ölçülmedi.

## Durum (26 Aralık 2026, `main` `a88973d`)

Aşağıdaki sonuç, tablolar ve dilim tarifleri `d24d3cf` tabanlı kayıttır; sonradan değiştirilmedi. O günden beri değişenler:

- **Kapanan:** B1 → #402 (PR #405), B2 → #403 (PR #406), B5 → #404 (PR #407).
- **Açık:** B3 ve B4; nedenleri 3. bölümün sonundadır.
- **Eklenen köprü testleri:** O2, O3, O18, O19 → #408 (PR #410). #408 yalnız test ekledi: B4 kapanmadı, bugünkü davranış sabitlendi.
- **Eksik test:** O15'in telefon testi hâlâ yok (#411).
- **Gerçek telefon ve gerçek köprüyle:** üç dilim denenmedi; deneme kaydı yok.

**Sonuç.** Fikirden bitmiş projeye giden olağan yolun her adımı telefondan yürür. Yol, bir madde takılınca kopar: kurucu maddeyi atlayamaz, geliştiriciye yeni yönerge veremez; elinde aynı koşuyu yinelemek ya da bütün projeyi kaldırmak kalır. Beş boşluk (3. bölüm), üç dilim (4. bölüm).

Dosya adlarının yolları:

- Köprü, `bridge/src/FounderOs.Bridge/` altında: `Domain/` → `Pipeline.cs`, `Project.cs`, `StageProfile.cs`, `FixBudget.cs`; `Application/` → `JobWorker.cs`, `PipelineService.cs`, `Verifier.cs`, `FailureMessages.cs`; `Api/` → `ProjectEndpoints.cs`, `JobEndpoints.cs`, `Contracts.cs`; `Infrastructure/` → `SqliteJobStore.cs`, `GitCliClient.cs`.
- Köprü testleri, `bridge/tests/FounderOs.Bridge.Tests/` altında: `Domain/`, `Application/`, `Api/`, `Infrastructure/` içindeki `*Tests.cs`.
- Mobil, `mobile/lib/presentation/` altında: `ideas/`, `brief/`, `today/`, `team/` ve `team/widgets/`; saf kurallar `mobile/lib/domain/team/`. Mobil testler `mobile/test/` altında aynı ağaçtadır (`*_test.dart`).

## 1. Akış

| # | Geçiş | Başlatan | Köprüdeki yer | Telefondaki ekran ve eylem | Sınayan test |
|---|---|---|---|---|---|
| A1 | Fikir → araştırmada | Kurucu | kodda yok (fikir telefondadır) | Fikir detayı "Araştırmaya al" `idea_detail_screen.dart:274-279` | `idea_detail_screen_test.dart:96` |
| A2 | Araştırma dosyası → kabul | Kurucu | kodda yok | Fikir detayı, dosya eylemleri `idea_detail_screen.dart:286-289` | `brief_summary_card_test.dart:133` |
| A3 | Fikir → Go kararı | Kurucu | kodda yok | Karar ekranı `decision_screen.dart:113` | `decision_screen_test.dart:69` |
| A4 | Go → proje taslağı | Kurucu | kodda yok (yalnız form dolar) | "Projeye dönüştür" `idea_detail_screen.dart:321-327`, `:356-361` | `convert_to_project_test.dart:85` |
| A5 | Taslak → proje ve ilk iş | Kurucu | `ProjectEndpoints.cs:42-160` | Yeni proje sayfası `new_project_sheet.dart:120-148` | `ProjectEndpointsTests.cs:211`, `new_project_sheet_test.dart:83` |
| A6 | Araştırma bitti → kapsam koşusu | Köprü | `Pipeline.cs:63`, `JobWorker.cs:373-376` | "Şu an" kartı `project_detail_screen.dart:519-529` | `JobWorkerTests.cs:154`, `project_detail_screen_test.dart:83` |
| A7 | Kapsam yazıldı → kapı | Köprü | `StageProfile.cs:35`, `JobWorker.cs:368-371` | Bugün kartı `today_screen.dart:201-214`; karar kartı `project_detail_screen.dart:464-479` | `JobWorkerTests.cs:154`, `today_screen_test.dart:203`, `project_detail_screen_test.dart:223` |
| A8 | Kapsam onayı → plan koşusu | Kurucu | `JobEndpoints.cs:67-70`, `:107`; `Pipeline.cs:64` | "Onayla" `project_detail_screen.dart:379-383` | `PipelineTests.cs:72`, `project_detail_screen_test.dart:318` |
| A9 | Plan yazıldı → kapı, yol haritası kaydı | Köprü | `JobWorker.cs:327-342`, `:368-371` | Plan kartı `team/widgets/decision_card.dart:117-126` | `JobWorkerTests.cs:1129`, `project_detail_screen_test.dart:1016` |
| A10 | Plan onayı → ilk maddenin görev tanımı | Kurucu | `Pipeline.cs:66`, `:79-80` | "Onayla" `project_detail_screen.dart:379-383` | `JobWorkerTests.cs:1210`, `project_detail_screen_test.dart:1033` |
| A11 | Görev tanımı → geliştirme | Köprü | `Pipeline.cs:30-31`, `JobWorker.cs:343-358` | Yol haritası kartı `project_detail_screen.dart:531-533` | `PipelineTests.cs:100`, `project_detail_screen_test.dart:680` |
| A12 | Geliştirme → doğrulama | Köprü | `Pipeline.cs:32-33`, `JobWorker.cs:301-326` | "Şu an" kartı `project_detail_screen.dart:519-529` | `PipelineTests.cs:106`, `project_detail_screen_test.dart:106` |
| A13 | Doğrulama geçti → inceleme | Köprü | `Pipeline.cs:34-35`, `JobWorker.cs:542-546` | "Şu an" kartı `project_detail_screen.dart:519-529` | `JobWorkerTests.cs:461`, `project_detail_screen_test.dart:83` |
| A14 | İnceleme eşiği geçti → otomatik birleştirme | Köprü | `FixBudget.cs:24-27`, `JobWorker.cs:448-452` | Akış satırı `feed_highlights.dart:36-39` | `JobWorkerFeatureLoopTests.cs:96`, `project_detail_screen_test.dart:777` |
| A15 | Birleştirme kapısı onayı → birleştirme | Kurucu | `Pipeline.cs:49-50`, `JobWorker.cs:459-478` | "Birleştir" `project_detail_screen.dart:379-383` | `JobWorkerFeatureLoopTests.cs:522`, `project_detail_screen_test.dart:379` |
| A16 | Birleşti → sıradaki madde | Köprü | `Pipeline.cs:53-54`, `JobWorker.cs:474-477` | Yol haritası satırları `feature_progress.dart:70-97` | `PipelineTests.cs:199`, `project_detail_screen_test.dart:706` |
| A17 | Bütün maddeler birleşti → proje bitti | Köprü | `Project.cs:40` | Sonuç kartı `result_card.dart:36-38`; "Tamamlanan" grubu `projects_screen.dart:256-261` | `ProjectPhasesTests.cs:63`, `project_detail_screen_test.dart:1572` |
| A18 | Bitmiş proje → yeni istek ya da düzeltme | Kurucu | `ProjectEndpoints.cs:217-299` | "İstek ekle", "Düzeltme iste" `roadmap_screen.dart:79-126` | `ProjectEndpointsTests.cs:1370`, `:1394`; `roadmap_screen_test.dart:356`, `:421` |

## 2. Olumsuz yollar

| # | Durum | Başlatan | Köprüdeki yer | Telefondaki ekran ve eylem | Sınayan test |
|---|---|---|---|---|---|
| O1 | Kapsamı reddetme → proje durur | Kurucu | `JobEndpoints.cs:71-78`, `Project.cs:38` | "Reddet ve durdur" `project_detail_screen.dart:390-393`; sonuç `result_card.dart:40-51` | `ProjectEndpointsTests.cs:924`, `project_detail_screen_test.dart:347`, `:1624` |
| O2 | Planı reddetme → proje durur | Kurucu | `JobEndpoints.cs:71-78`, `Project.cs:38` | "Projeyi durdur" `project_detail_screen.dart:390-393` | uçtan plan reddi: test yok; evre tablosu `ProjectPhasesTests.cs:34`, telefon `project_detail_screen_test.dart:1042` |
| O3 | Birleştirmeyi reddetme → proje durur | Kurucu | `JobEndpoints.cs:71-78`, `Project.cs:38` | "Projeyi durdur" `project_detail_screen.dart:390-393`; maddesiz eski işte "Reddet" `:394-399` | uçtan birleştirme reddi: test yok; evre `ProjectPhasesTests.cs:43`, telefon `project_detail_screen_test.dart:414` |
| O4 | Kapsamda düzeltme isteme | Kurucu | `JobEndpoints.cs:79-91`, `Pipeline.cs:65` | "Düzelt" ve not `project_detail_screen.dart:132-176` | `JobEndpointsTests.cs:398`, `project_detail_screen_test.dart:1374` |
| O5 | Planda düzeltme isteme | Kurucu | `JobEndpoints.cs:79-91`, `Pipeline.cs:65` | "Düzelt" ve not `project_detail_screen.dart:132-176` | `PipelineServiceTests.cs:207`, `project_detail_screen_test.dart:1347` |
| O6 | Birleştirmede düzeltme isteme | Kurucu | `Pipeline.cs:51-52` | "Düzelt" ve not `project_detail_screen.dart:132-176` | `JobWorkerFeatureLoopTests.cs:490`, `project_detail_screen_test.dart:1374` |
| O7 | Aşama düştü → aynı aşamayı yeniden deneme | Kurucu | `JobWorker.cs:773-779`, `JobEndpoints.cs:126-159` | Takıldı kartı `project_detail_screen.dart:481-500`; "Yeniden dene" `:406-413` | `ProjectEndpointsTests.cs:955`, `project_detail_screen_test.dart:432` |
| O8 | Doğrulama ilk kez düştü → düzeltme turu | Köprü | `Pipeline.cs:36-39`, `JobWorker.cs:535-540` | "Şu an" kartı `project_detail_screen.dart:519-529` | `JobWorkerFeatureLoopTests.cs:149`, `project_detail_screen_test.dart:83` |
| O9 | Doğrulama düzeltme hakkı bitti | Kurucu | `FixBudget.cs:35-39`, `PipelineService.cs:87-92` | "Geliştiriciye geri gönder", isteğe bağlı not `project_detail_screen.dart:184-218` | `JobWorkerFeatureLoopTests.cs:261`, `RetryEndpointTests.cs:86`, `project_detail_screen_test.dart:541` |
| O10 | İnceleme düzeltme hakkı bitti → birleştirme kapısı | Köprü | `FixBudget.cs:28`, `JobWorker.cs:443-447` | Eşiği geçemeyenler ve karar `team/widgets/decision_card.dart:161-169` | `JobWorkerFeatureLoopTests.cs:284`, `project_detail_screen_test.dart:1098` |
| O11 | Geliştirici değişiklik yapmadı | Kurucu | `JobWorker.cs:304-310`; yinelemede not yok sayılır `PipelineService.cs:93-96` | Yalnız notsuz "Yeniden dene" `project_detail_notifier.dart:322`, `:413-417` | `JobWorkerFeatureLoopTests.cs:214`, `PipelineServiceTests.cs:333`, `project_detail_screen_test.dart:527` |
| O12 | Takılan maddeyi atlayıp sıradakine geçme | Kurucu | kodda yok: işi olan madde çıkarılamaz `SqliteJobStore.cs:274-276`, `ProjectEndpoints.cs:338-340` | kodda yok: "Çıkar" yalnız bekleyende `roadmap_screen.dart:374` | reddi `ProjectEndpointsTests.cs:1563`, `roadmap_screen_test.dart:161` |
| O13 | Koşan işi durdurma | Kurucu | `JobEndpoints.cs:195-219`, `JobWorker.cs:259-267` | Menü "İşi iptal et" `project_detail_screen.dart:248-260` | `JobWorkerTests.cs:856`, `stop_confirmation_test.dart:124` |
| O14 | Durdurulan işi yeniden deneme | Kurucu | `JobEndpoints.cs:138-156` | "Yeniden dene" `project_detail_screen.dart:413` | `ProjectEndpointsTests.cs:1021`, `project_detail_screen_test.dart:527` (yalnız düğme) |
| O15 | Köprü yeniden başladı, koşan iş yarım kaldı | Köprü | `JobWorker.cs:105-112` | Takıldı kartı ve "Yeniden dene" `project_detail_screen.dart:481-500`, `:413` | `JobWorkerTests.cs:892`, `:961`; bu iletiyle telefon ekranı: test yok |
| O16 | Köprü yeniden başladı, sıradaki iş ya da açılmamış adım | Köprü | `JobWorker.cs:113-121` | Eylem gerekmez; ekran durumu yeniden okur `project_detail_notifier.dart:186-194` | `JobWorkerTests.cs:892`, `:916`, `:936`; `project_detail_notifier_test.dart:96` |
| O17 | Proje klasöründe commit edilmemiş değişiklik kaldı | Kurucu | Yeniden deneme 409 `JobEndpoints.cs:146-149`, ileti `Contracts.cs:196` | Ret metni kartta `failure_card.dart:98-108`; çözecek eylem kodda yok | `ProjectEndpointsTests.cs:1050`, `project_detail_screen_test.dart:584` |
| O18 | Birleştirme adımı git hatasıyla düştü | Köprü | `JobWorker.cs:280-291`, geri alma `GitCliClient.cs:374-388` | Takıldı kartı ve "Yeniden dene" `project_detail_screen.dart:481-500`, `:413` | geri alma `GitCliClientTests.cs:146`; işin `failed` olması: test yok |
| O19 | Sıradaki iş açılırken köprüde hata | Köprü | Yalnız günlüğe yazılır `JobWorker.cs:754-764`, `JobEndpoints.cs:112-115` | Proje "Çalışıyor" görünür (`Project.cs:31`); ilerletecek eylem kodda yok | test yok |
| O20 | Projeyi kaldırma (arşiv) | Kurucu | `ProjectEndpoints.cs:181-190` | "Projeyi kaldır" `project_detail_screen.dart:222-241`; arşiv satırı açılmaz `archived_projects_screen.dart:73-117` | `ProjectEndpointsTests.cs:696`, `project_detail_screen_test.dart:472`, `archived_projects_screen_test.dart:117` |

## 3. Boşluklar

Etkisi büyük olandan küçüğe:

| # | Ne olur | Kanıt | Kurucuya etkisi |
|---|---|---|---|
| B1 | Bir madde takılınca bekleyen bütün maddeler durur; kurucu o maddeyi atlayamaz. İstek eklemek de zinciri ilerletmez. Kalan tek çıkış projeyi kaldırmaktır; aynı fikirden açılan yeni proje boş şablondan başlar, birleşmiş maddeler eski klasörde kalır. | O12; düşen iş için adım yok `Pipeline.cs:36-39`, `:55-56`; arşivli projede iş açılmaz `SqliteJobStore.cs:150`; şablon `ProjectEndpoints.cs:112` | **Akış durur** |
| B2 | Geliştirme işi düşünce kurucu yönerge ekleyemez; aynı neden ve aynı notla yinelenir. "Değişiklik yapmadı" sonucunda girdi değişmediği için aynı sonuç yinelenebilir (sıklığı ölçülmedi). | O11; `PipelineService.cs:96` | **Akış durur** (yineleme sonuç vermezse) |
| B3 | Klasörde commit edilmemiş değişiklik kalınca "Yeniden dene" reddedilir; metin klasörü temizlemeyi söyler, bu yalnız bilgisayarda yapılır. Örnek: çıktı yazıldıktan sonra commit'in düşmesi. | O17; `JobWorker.cs:363-364`, `:209-213` | **Elle iş gerekir** |
| B4 | Karar ya da biten iş kaydolur ama sıradaki iş açılamazsa proje "Çalışıyor" görünür, koşan iş yoktur. Köprü yeniden başlayınca ilerler; plan onaylıysa "İstek ekle" de zinciri ilerletir. | O19; `JobWorker.cs:117-121`, `ProjectEndpoints.cs:284` | **Elle iş gerekir** (dar durum) |
| B5 | Kaldırılan projenin sonucu, belgeleri ve ret nedeni telefondan açılamaz; köprü bu ayrıntıyı vermeyi sürdürür. | O20; `ProjectEndpoints.cs:205-209`, `ProjectEndpointsTests.cs:696` | **Yalnız görünmez** |

Boşluk sayılmayanlar: reddin bütün projeyi durdurması (düğme metni bunu söyler, yeni proje yolu yazılıdır, `result_card.dart:50`); eski maddelerin belgeleri ("Tüm adımlar"dan açılır, `all_steps_screen.dart:254-262`); kapı bildirimi (kapsam dışı yeni özellik, `docs/flutter/KAPSAM.md:93`).

B3 ve B4 dilim olmadı. B3'ün düzeltmesi köprünün kurucu klasöründe dosya silmesini ya da saklamasını gerektirir; `docs/yonetim/P0.md` B4 maddesindeki git adımlarına dokunur, ayrı güvenlik kararı ister. B4'ün gerçekte çıktığı ölçülmedi.

## 4. Uygulama dilimleri

Sıralıdır; her biri tek başına birleşebilir. Hiçbiri yeni tablo, paket, servis ya da ücretli API istemez. Sınıflar `.github/kapi/yollar.yml`'den okundu.

### Dilim 1: takılan maddeyi atlama (R2; B1)

- **Amaç:** kurucu, takılmış projede son işi düşmüş ya da durdurulmuş maddeyi yol haritasından çıkarır; zincir sıradaki bekleyen maddeye geçer. Karar yalnız kurucunun onaylı dokunuşudur.
- **İzinli dosyalar:** `bridge/src/FounderOs.Bridge/Domain/Pipeline.cs`, `bridge/src/FounderOs.Bridge/Domain/Project.cs`, `bridge/src/FounderOs.Bridge/Application/IJobStore.cs`, `bridge/src/FounderOs.Bridge/Application/JobWorker.cs`, `bridge/src/FounderOs.Bridge/Infrastructure/SqliteJobStore.cs`, `bridge/src/FounderOs.Bridge/Api/ProjectEndpoints.cs`, `bridge/tests/FounderOs.Bridge.Tests/Domain/PipelineTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Domain/ProjectPhasesTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Infrastructure/SqliteJobStoreTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerFeatureLoopTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Api/ProjectEndpointsTests.cs`, `mobile/lib/presentation/team/roadmap_screen.dart`, `mobile/test/presentation/team/roadmap_screen_test.dart`.
- **Sınıf:** R2 (`bridge/src/**`).
- **Kabul ölçütleri:** mevcut `DELETE …/features/{seq}` ucu, projenin son işi o maddenin `failed` ya da `cancelled` işiyse 204 döner ve zinciri ilerletir; koşul ve yazma tek SQL güncellemesindedir. Bekleyen madde yoksa evre, birleşmiş madde varsa `merged`, yoksa `failed` kalır. "Çıkar" takılan satırda yalnız proje `failed` evresindeyken görünür, mevcut onay sayfasını kullanır. Atlanan maddenin dalı silinmez, `main`'e birleşmez.
- **Risk:** atlanan dalda eklenen `.gitignore`'un yok saydığı üretilmiş dosyalar `main`'de izlenmeyen kalır (`JobWorker.cs:482-484`) ve sonraki görev tanımının commit'ine girebilir (`JobWorker.cs:357`). Dilim bunu gerçek git testiyle ölçer ve commit'i engeller; engellemek dosya silmeyi gerektirirse iş engelli olur.
- **Test:** iki maddeli projede ilk madde takılır, çıkarılır, ikincinin görev tanımı açılır; tek maddeli ve bütün maddeleri biten projede evre; telefonda takılan satırda tek istek.
- **Negatif test:** koşan, kapıdaki ve birleşmiş madde yine 409; atlanan maddenin işi yeniden denenince 409; eşzamanlı yeniden deneme ve çıkarmada yalnız biri geçer; durdurulmuş projede "Çıkar" yok.

### Dilim 2: düşen geliştirmeye not (R2; B2)

- **Amaç:** kurucu, düşen maddeli geliştirme işini isteğe bağlı notla geri gönderir; not verilirse iş aynı dalda kurucu düzeltmesi (`UserFix`) olarak açılır.
- **İzinli dosyalar:** `bridge/src/FounderOs.Bridge/Application/PipelineService.cs`, `bridge/src/FounderOs.Bridge/Application/JobWorker.cs`, `bridge/src/FounderOs.Bridge/Api/Contracts.cs`, `bridge/src/FounderOs.Bridge/Api/JobEndpoints.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/PipelineServiceTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerFeatureLoopTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Api/RetryEndpointTests.cs`, `mobile/lib/presentation/team/project_detail_notifier.dart`, `mobile/lib/presentation/team/project_detail_screen.dart`, `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_localizations.dart`, `mobile/lib/l10n/app_localizations_tr.dart`, `mobile/test/presentation/team/project_detail_notifier_test.dart`, `mobile/test/presentation/team/project_detail_screen_test.dart`.
- **Sınıf:** R2 (`bridge/src/**`; `Develop_retry_ignores_the_note` testi bilerek değişir).
- **Kabul ölçütleri:** notsuz yeniden deneme bugünküyle aynıdır (neden, not, dal kuralı). Notlu denemede neden `UserFix`, dal düşen işin dalı, not kırpılmış ve en çok 2000 karakterdir. Dalı kayıtta ya da depoda olmayan işte not dal uydurmaz, bugünkü yol sürer. Telefondaki metin "Doğrulama iki kez düştü" demez; "gönderildi" iletisi dönen işin nedeni `userFix` ise çıkar, eski köprüde "Yeniden sıraya kondu" çıkar.
- **Test:** üç geliştirme nedeni için notlu ve notsuz tablo; ucun 201 yanıtı; telefonda notlu ve notsuz gönderim, eski köprü iletisi.
- **Negatif test:** durdurulan, maddesiz ve geliştirme ya da düzeltilebilir doğrulama dışındaki işlerde not yok sayılır; 2001 karakter 400 döner, iş açılmaz; çift dokunuşta tek istek.

### Dilim 3: arşivdeki projeyi salt okunur açma (R2; B5)

- **Amaç:** arşiv satırına dokununca mevcut proje detayı salt okunur açılır.
- **İzinli dosyalar:** `mobile/lib/presentation/team/archived_projects_screen.dart`, `mobile/lib/presentation/team/project_detail_screen.dart`, `mobile/test/presentation/team/archived_projects_screen_test.dart`, `mobile/test/presentation/team/project_detail_screen_test.dart`.
- **Sınıf:** yollar R1'dir (`mobile/lib/**`, `mobile/test/**`); "satıra dokunmak bir şey yapmaz" testi (`archived_projects_screen_test.dart:117`) değişeceği için R2 beklenir.
- **Kabul ölçütleri:** arşivli projede evre, sonuç, belgeler ve akış görünür; eylem çubuğu, "İşi iptal et", "Projeyi kaldır" ve "İstek ekle" yoktur; geri dönünce arşiv listesi açılır. Köprü ve ağ katmanı değişmez.
- **Test:** satırdan detaya geçiş ve geri dönüş; bitmiş ve durdurulmuş arşivli projede sonuç kartı ve belge açma.
- **Negatif test:** kapıda ya da takılmışken arşivlenen projede hiçbir karar ya da yeniden deneme düğmesi yok; ekran açıkken köprüye yazma isteği gitmez.

## 5. Dışarıda kalan

Yerel Kapı'ya ya da açık P0 maddelerine (N1, yerel F0-2b, A54) bağlı olanlar; dilim değildir:

- **Ürünü telefonda görme.** Bitmiş projede telefon yalnız kodun bilgisayardaki klasörünü söyler (`mobile/lib/l10n/app_tr.arb:1997`). Doğrulama hata ayıklama APK'sı derler (`Verifier.cs:92`) ama telefona taşıyan uç kodda yok. Ajanın yazdığı kodu çalıştırmak Yerel Kapı kararına bağlıdır. Etki: elle iş gerekir.
- **Köprünün gözetimsiz ilerlemesi.** Köprü yalnız kurucu başındayken çalışır (`docs/yonetim/ISLETIM.md` 5.4); bilgisayar ve köprü açık değilse telefondan karar verilemez, iş ilerlemez. Etki: akış durur.
- **Düşen Claude girişi.** İleti bilgisayarda yeniden giriş ister (`FailureMessages.cs:6`). Hesap girişi kurucunundur, telefona taşınmaz. Etki: elle iş gerekir.
