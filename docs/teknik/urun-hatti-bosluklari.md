# Ürün hattı ve hafıza: boşluk kaydı

İş: #413. Kanıt tabanı: `main` `cfc471d` (tam SHA `cfc471dd027285f4dbc92f2b420dae9a48324f5c`); aşağıdaki her `dosya:satır` bu SHA'dadır. Belge kod yazmaz ve ürün adayı önermez (o karar #400'dedir). Bulgular koddan okundu: köprü çalıştırılmadı, test ve `flutter` komutu koşulmadı.

**Sonuç.** Hat bugün tek ürün türünü uçtan uca doğrular: kökünde `pubspec.yaml` ve Android klasörü olan Flutter uygulaması. Flutter paketinin APK adımında takılması beklenir (ölçülmedi). Flutter dışı ürün yazılabilir ama derlenmez, testi koşmaz ve her maddede kurucuya gelir; telefon bu durumda doğrulamayı yanlışlıkla "Geçti" gösterir. Hafıza yalnız sabit cümleler taşır; kurucunun düzelttiği ya da reddettiği inceleme derse sayılmaz. Yedi boşluk (4. bölüm), üç dilim (5. bölüm).

Dosya adlarının yolları:

- Köprü, `bridge/src/FounderOs.Bridge/` altında: `Domain/` → `StageProfile.cs`, `QualityGate.cs`, `Pipeline.cs`, `FixBudget.cs`, `CompanyMemory.cs`, `LessonCategories.cs`, `DecisionLog.cs`; `Domain/Docs/` → `TestCount.cs`; `Application/` → `Verifier.cs`, `ProjectScaffolder.cs`, `JobWorker.cs`, `PromptBuilder.cs`, `PipelineService.cs`.
- Roller `bridge/roles/`, şablon `bridge/templates/proje/`. Köprü testleri `bridge/tests/FounderOs.Bridge.Tests/` altında aynı ağaçta (`*Tests.cs`).
- Mobil: `mobile/lib/domain/team/team_board.dart`; `mobile/lib/presentation/team/widgets/` → `decision_card.dart`, `result_card.dart`; metinler `mobile/lib/l10n/app_tr.arb`. Testler `mobile/test/` altında aynı ağaçta.

## 1. Ürün türü tablosu

| Ürün türü | Şablon | Geliştiricinin komutları | Doğrulama | Kalite kapısı (test ve paket sayımı) | Teslim çıktısı |
|---|---|---|---|---|---|
| Flutter uygulaması | **Çalışır.** Şablon belge ve git ayarıdır, kod iskeletini geliştirici kurar: `ProjectScaffolder.cs:39-41`, `gelistirici.md:8`, `.gitignore:4-10` | **Çalışır.** `flutter` ve `dart`: `StageProfile.cs:25-26` | **Çalışır.** Dört adım: `Verifier.cs:87-93` | **Çalışır.** Test: `TestCount.cs:14`, `:23-28`; paket: `QualityGate.cs:110-130` | **Kısmen.** Yalnız klasör adı söylenir: `result_card.dart:38`, `app_tr.arb:1997`; APK `build/` altında kalır: `Verifier.cs:92`, `.gitignore:6` |
| Flutter/Dart paketi | **Çalışır.** Aynı şablon; `.gitignore:4-10` paketi de kapsar | **Çalışır.** `StageProfile.cs:25-26`; `pub publish` yasak: `:27-28` | **Çalışmaz** (beklenen; ölçülmedi). Kökte `pubspec.yaml` varsa APK adımı koşulsuzdur: `Verifier.cs:113`, `:118`, `:92`; uygulaması olmayan pakette derlenecek APK yoktur. Saf Dart paketinde `flutter test` de ölçülmedi | **Çalışır.** Aynı ölçümler: `TestCount.cs:14`, `QualityGate.cs:110-130`. Kapıya ancak doğrulama geçerse gelinir: `Pipeline.cs:41-46` | **Çalışmaz.** Doğrulama düştükçe madde birleşmez: `Pipeline.cs:43-46`. Geçseydi yalnız klasör adı: `result_card.dart:38` |
| Web uygulaması | **Kısmen.** Şablon tür bilmez, yok sayma listesi yalnız Flutter'dır: `.gitignore:4-10` | Flutter web: **çalışır** (`StageProfile.cs:26`). Başka teknoloji: **çalışmaz**, `npm` ve benzeri izinli değil: `StageProfile.cs:25-26`, `gelistirici.md:20` | Flutter web: **kısmen**, web derlemesi adımlarda yok: `Verifier.cs:87-93`. Başka teknoloji: **çalışmaz**, hiçbir komut koşmaz: `Verifier.cs:113-116` | Flutter web: **çalışır**. Başka teknoloji: **çalışmaz**; test yalnız `test/…_test.dart` sayılır (`TestCount.cs:23-28`), paket denetimi atlanır (`QualityGate.cs:110`) | **Kısmen.** Klasör adı; derlenmiş web çıktısı üretilmez: `result_card.dart:38`, `Verifier.cs:87-93` |
| Komut satırı aracı ya da betik kiti | **Kısmen.** `.gitignore:4-10` | Dart aracı: **çalışır**. Başka dil: **çalışmaz**: `StageProfile.cs:25-26` | Dart aracı: **çalışmaz** (beklenen; paket satırıyla aynı neden, ölçülmedi). Başka dil: **çalışmaz**: `Verifier.cs:113-116` | Dart aracı: **çalışır**. Başka dil: **çalışmaz**: `TestCount.cs:23-28`, `QualityGate.cs:110` | **Kısmen.** Klasör adı: `result_card.dart:38`; başka dilde ürün kurucunun elle onayıyla birleşir (2. bölüm). Dart aracı paket gibi takılır: `Pipeline.cs:43-46` |

Şef başka platform seçebilir (`sef.md:16`), mimar bu seçimi izler (`mimar-plan.md:12`), ama görev tanımının ölçütleri `flutter`/`dart` ile ya da bir testle doğrulanabilir olmalıdır (`mimar-gorev.md:15`). Roller Flutter dışı ürünü yasaklamaz, onu doğrulayacak yolu da vermez.

## 2. Doğrulaması tanımsız proje

Kökte `pubspec.yaml` yokken bir maddenin yolu (alt klasördeki `pubspec.yaml` de görülmez, `Verifier.cs:113`):

| # | Adım | Ne olur | Kanıt | Sınayan test |
|---|---|---|---|---|
| D1 | Geliştirme | `flutter`/`dart` dışındaki komut reddedilir; geliştirici durup nedenini yazmalıdır. Dosya değiştiyse iş yine tamamlanır | `StageProfile.cs:25-26`, `gelistirici.md:20-22`, `JobWorker.cs:316-337` | izin listesi `Domain/StageProfilesTests.cs`; bu yol için test yok |
| D2 | Doğrulama | Komut koşmaz, rapor `Ran: false`. İş düşmez, `done` olur; olay "Doğrulama atlandı." | `Verifier.cs:113-116`, `JobWorker.cs:521-524`, `:554-555` | `Application/VerifierTests.cs:93`, `Application/JobWorkerTests.cs:588` (maddesiz iş) |
| D3 | İnceleme | Olağan koşar. İnceleyiciye doğrulamanın koşmadığı istemde söylenmez; rolü "onu köprü ayrıca koşar" der | `Pipeline.cs:41-42`, `PromptBuilder.cs:80-89`, `inceleyici.md:33` | test yok |
| D4 | Kalite kapısı | "Doğrulama koşulmadı." eklenir, tek başına düzeltilemez sayılır; iş birleştirme kapısında bekler | `JobWorker.cs:440`, `QualityGate.cs:75-78`, `:137`, `FixBudget.cs:28` | `Domain/QualityGateTests.cs:39`; maddeli işte uçtan uca: test yok |
| D5 | Başka bulgu da varsa | Önce en çok iki düzeltme turu, sonra yine kapı | `QualityGate.cs:81-108`, `FixBudget.cs:8`, `:28` | genel tur `Application/JobWorkerFeatureLoopTests.cs:319`; bu durumla: test yok |
| D6 | Telefondaki karar kartı | Doğrulama satırı yeşil **"Geçti"**; altındaki "Eşiği geçemeyen" kutusunda "Doğrulama koşulmadı." Aynı kart çelişir, çünkü telefon yalnız işin `done` olduğuna bakar | `team_board.dart:103-110`, `decision_card.dart:151-168`, `app_tr.arb:1940`, `:2137` | bugünkü kural `domain/team/team_board_test.dart:368`; çelişki için test yok |
| D7 | Kurucu "Birleştir" der | Madde `main`'e girer, sıradaki madde başlar; D1–D6 her maddede yinelenir | `Pipeline.cs:56-57`, `:60-61` | kapıdan birleştirme `Application/JobWorkerFeatureLoopTests.cs:557` |
| D8 | Bütün maddeler bitti | "Geliştirme tamamlandı"; hiç test koşmadığı sonuç kartında yazmaz | `result_card.dart:36-38`, `app_tr.arb:1997` | kart `presentation/team/project_detail_screen_test.dart:1755`; bu durum için test yok |

Kapı kapalı yönde çalışır: doğrulanmamış ürün kendiliğinden birleşmez. Eksik olan, kurucunun önündeki bilginin doğruluğudur.

## 3. Hafıza tablosu

| # | Kaynak | Hangi koşulla sayılır | Hangi isteme girer | Kaynağı (proje, madde) | Derse dönüşür mü |
|---|---|---|---|---|---|
| H1 | Kalite kapısının bulgusu (`QualityGate.cs:72-135`) | İnceleme işi `Done` ya da `Approved` (`JobWorker.cs:706`); sabit önekle eşleşir (`LessonCategories.cs:6-16`); en az iki ayrı proje-madde çifti (`CompanyMemory.cs:9`, `:26`, `:31`); en çok beş ders (`:7`, `:35`) | Görev tanımı ve ilk geliştirme (`PromptBuilder.cs:93-102`); arşivdeki projeler dahil (`JobWorker.cs:698-701`) | Sayılırken bilinir (`JobWorker.cs:712`), sonuç yalnız metin olduğu için kaybolur (`CompanyMemory.cs:36-38`); istemde, olayda ve telefonda görünmez | Evet, sabit cümle olarak |
| H2 | Kurucunun "Düzelt" dediği ya da reddettiği incelemenin bulguları | Sayılmaz: `Revised` ve `Rejected` süzgeçte elenir (`JobWorker.cs:706`) | Yalnız aynı maddenin düzeltmesine not ve rapor yolu (`PromptBuilder.cs:68-74`) | İş kaydında durur (`JobWorker.cs:454`) | Hayır; test yok |
| H3 | Düşen doğrulama (analiz, test, derleme) | Sayılmaz: yalnız inceleme aşaması okunur (`JobWorker.cs:706`); bulgusu kayıtta vardır (`:547-548`), önekin karşılığı yoktur (`LessonCategories.cs:6-16`) | Yalnız aynı maddenin düzeltmesine rapor yolu (`PromptBuilder.cs:58-61`) | İş kaydında durur | Hayır; test yok |
| H4 | İnceleyicinin bulgu metni | Yalnız sayısı ölçülür (`QualityGate.cs:91-94`) | Aynı projede sonraki görev tanımına son birleşen maddenin rapor yolu (`PromptBuilder.cs:47`, `JobWorker.cs:684-689`) | Dosyada görünür (`JobWorker.cs:407`) | Hayır; metin yerine genel cümle (`LessonCategories.cs:10`) |
| H5 | Kurucunun kapıdaki düzeltme notu | Projenin karar günlüğüne yazılır (`DecisionLog.cs:20-22`) | Notun açtığı koşu (`PromptBuilder.cs:29`, `:32`, `:70`); aynı projede mimar günlüğü okur (`mimar-gorev.md:5`) | Günlükte tarih ve kapı var, madde numarası yok (`DecisionLog.cs:22`) | Hayır; başka projeye geçmez |
| H6 | Kurucunun yeniden deneme notu | Karar notu alanına değil iş notuna yazılır (`PipelineService.cs:99-105`); günlük yalnız karar notunu okur (`DecisionLog.cs:21`) | Yalnız o koşu (`PromptBuilder.cs:68-73`) | Yalnız iş kaydında | Hayır; test yok |
| H7 | Ret nedeni | Proje durur; günlük yalnız plan ve görev tanımı bitince yazılır (`JobWorker.cs:350`, `:368`), retten sonra ikisi de koşmaz | Hiçbiri; aynı fikrin yeni projesi yalnız fikir metnini alır (`PromptBuilder.cs:37`) | Telefonda o projenin sonuç kartında (`result_card.dart:49`) | Hayır; notun günlük metni sınanır (`Domain/DecisionLogTests.cs:26`), yeni projeye geçmesi için test yok |
| H8 | Mimarın kararları | Geçerli plan ve görev tanımından toplanır (`DecisionLog.cs:32-43`) | Aynı projede mimarın sonraki görevi (`mimar-gorev.md:5`) | Günlükte görev adıyla (`DecisionLog.cs:40-43`) | Hayır; başka projeye geçmez |

Sınayan testler: H1 `Application/JobWorkerPromptTests.cs:15`, `Domain/CompanyMemoryTests.cs:19`, `:28`, `Domain/LessonCategoriesTests.cs:20`; H5 ve H8 `Domain/DecisionLogTests.cs:26`. Serbest metnin derse girmemesi bilerek konmuş bir engeldir: test, bulgudaki yabancı yönergenin istemde çıkmadığını denetler (`Application/JobWorkerPromptTests.cs:20`, `:42`).

## 4. Boşluklar

Etkisi büyük olandan küçüğe:

| # | Ne olur | Kanıt | Etkisi |
|---|---|---|---|
| U1 | Paket ve Dart aracı doğrulamayı geçemez: APK adımı koşulsuzdur. Bir düzeltme turundan sonra proje takılır; adım koddadır, kurucunun notu onu kaldıramaz; geçmenin yolu pakete gereksiz bir Android uygulaması eklemektir. (Komutun pakette düştüğü ölçülmedi) | `Verifier.cs:92`, `:113-118`; `Pipeline.cs:43-46` | **Ürün teslim edilemez** |
| U2 | Flutter dışı üründe hiçbir komut koşmaz; derleme ve testi her maddede kurucu kendisi yapmak zorundadır | D1–D4, D7 | **Elle iş gerekir** |
| U3 | Telefon koşmamış doğrulamayı "Geçti" gösterir; kurucu birleştirme kararını yanlış etiketle verir | D6 | **Elle iş gerekir** (kutudaki satırı ve raporu ayrıca okumalı) |
| U4 | Kurucunun düzelttiği ya da reddettiği incelemeler ve düşen doğrulamalar derse sayılmaz; en güçlü iki işaret kaybolur, aynı hata sonraki projede yinelenebilir (sıklığı ölçülmedi) | H2, H3 | **Elle iş gerekir** |
| U5 | Kurucunun notu ve ret nedeni sonraki projeye geçmez; aynı tercih yeniden yazılır | H5, H6, H7 | **Elle iş gerekir** |
| U6 | Dersin hangi proje ve maddeden geldiği, hangi koşuya verildiği görünmez | H1 | **Yalnız görünmez** |
| U7 | Biten projenin sonuç kartı testlerin hiç koşmadığını söylemez | D8 | **Yalnız görünmez** |

U2 güvenlik kararına bağlıdır (6. bölüm). U5 dilim olmadı: notu taşımak serbest metin engelini kaldırır, hangi notun genel olduğuna kurucunun karar vermesi gerekir. U6 ve U7 işi durdurmaz; üç dilimlik sınırda geride kaldı.

## 5. Uygulama dilimleri

Sıralıdır; her biri tek başına birleşebilir ve ürün farkı 400 satırın altında beklenir. Hiçbiri yeni tablo, paket, servis, ücretli API ya da komut izni istemez.

### Dilim 1: APK adımı yalnız Android uygulamasında (R2; U1)

- **Amaç:** kökünde `pubspec.yaml` olan ama Android klasörü olmayan proje, kalan üç adımla doğrulanır; atlanan adım gizlenmez.
- **İzinli dosyalar:** `bridge/src/FounderOs.Bridge/Application/Verifier.cs`, `bridge/src/FounderOs.Bridge/Application/JobWorker.cs`, `bridge/src/FounderOs.Bridge/Domain/QualityGate.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/VerifierTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerFeatureLoopTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Domain/QualityGateTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Api/ProjectEndpointsTests.cs`.
- **Sınıf:** R2 (`bridge/src/**`).
- **Ön ölçüm:** bulut oturumunda boş bir pakette `flutter build apk --debug` ve saf Dart paketinde `flutter test` bir kez koşulur, çıkış kodları PR'a yazılır. APK komutu pakette geçiyorsa dilim gereksizdir, iş engelli yapılır. Saf Dart paketinde `flutter test` düşüyorsa dilim yalnız Flutter paketini kapsar.
- **Kabul ölçütleri:** `android/` klasörü varsa bugünkü dört adım aynen koşar. Yoksa ilk üç adım koşar, rapor "APK adımı atlandı: `android/` klasörü yok." yazar. Kapı bu durumu, `main`'de henüz `pubspec.yaml` yokken düzeltilemez bulgu sayar: ilk maddede karar kurucunundur, onaydan sonra yeniden sorulmaz (`BasePubspec` ile aynı kural, `QualityGate.cs:45-48`). `main`'de `android/` varken dalda kaldırılmışsa adım atlanmaz, koşar.
- **Test:** paket projesi iki maddeyle: birincisi kapıda bekler, onaydan sonra ikincisi kendiliğinden birleşir; uygulama projesinde adım listesi değişmez.
- **Negatif test:** `android/` dalda silinirse doğrulama geçmez; paket projesinde sıfır test, kapatılmış test ve düşen analiz yine düşürür; `pubspec.yaml` yoksa bugünkü "koşulmadı" yolu değişmez.

### Dilim 2: koşmamış doğrulama "Geçti" görünmesin (R1; U3)

- **Amaç:** karar kartı, komut koşmadan biten doğrulamayı "Koşulmadı" gösterir. Etiket ve metin vardır (`decision_card.dart:158`, `app_tr.arb:1944`).
- **İzinli dosyalar:** `mobile/lib/domain/team/team_board.dart`, `mobile/test/domain/team/team_board_test.dart`, `mobile/test/presentation/team/project_detail_screen_test.dart`, `mobile/test/support/team_details.dart`.
- **Sınıf:** R1 (`mobile/lib/**`, `mobile/test/**`); test satırı silinirse R2 olur.
- **Kabul ölçütleri:** son doğrulama işi `done` ve sonucu köprünün sabit cümlesini (`Verifier.cs:82`) taşıyorsa `verifyPassed` null döner; öteki durumlar değişmez. Köprü sözleşmesi değişmez.
- **Test:** kural testi ve karar kartında "Koşulmadı" etiketi ile "Doğrulama koşulmadı." satırının birlikte görünmesi.
- **Negatif test:** geçen rapor "Geçti", düşen iş "kaldı" kalır; sonucu boş `done` iş bugünküyle aynıdır; önceki tur koşmamış, sonuncusu geçmişse "Geçti".

### Dilim 3: kurucunun düzelttiği iş ve düşen doğrulama derse sayılsın (R2; U4)

- **Amaç:** ders sayımı, kurucunun geri çevirdiği incelemeleri ve düşen doğrulamaları da okur; istem yine yalnız sabit cümle taşır.
- **İzinli dosyalar:** `bridge/src/FounderOs.Bridge/Application/JobWorker.cs`, `bridge/src/FounderOs.Bridge/Domain/LessonCategories.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerPromptTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Domain/LessonCategoriesTests.cs`.
- **Sınıf:** R2 (`bridge/src/**`).
- **Kabul ölçütleri:** `Revised` ve `Rejected` incelemeler `Done` ve `Approved` gibi sayılır. `Failed` doğrulama, kayıtlı bulgusu varsa (`JobWorker.cs:547`) sayılır; "Doğrulama başarısız:" öneki tek sabit cümleye çevrilir: "Teslimden önce analiz ve test komutlarını koş." İki ayrı madde eşiği, beş ders sınırı ve istem biçimi değişmez.
- **Test:** iki projede düzeltilen ya da reddedilen incelemeden ders; iki maddede düşen doğrulamadan ders; aynı maddenin hem doğrulaması hem incelemesi aynı dersi verirse bir kez sayılır.
- **Negatif test:** kurucunun notu, komut çıktısı ve dosya adı istemde çıkmaz; bulgusuz (yarıda kesilen) doğrulama ve iptal edilen iş sayılmaz; tek maddede yinelenen düşüş ders olmaz.

## 6. Dışarıda kalan

- **Flutter dışı ürünü derlemek ve sınamak (U2).** İki ayrı güvenlik kararı ister: geliştiricinin komut iznini genişletmek (`StageProfile.cs:25-28`) ve doğrulamanın yeni komutlar koşturması (`Verifier.cs:87-93`). İkisi de ajanın yazdığı kodu kurucunun hesabında daha geniş çalıştırır; Yerel Kapı'ya ve `docs/yonetim/P0.md` içindeki N1 ile yerel F0-2b'ye bağlıdır.
- **Hangi türün destekleneceği.** Ürün GO kararına bağlıdır (#400, KR-034). Seçilen ürün Flutter uygulaması değilse bu tablodaki eksikler geliştirmeden önce okunmalıdır.
- **Ürünü telefona ya da mağazaya taşımak.** APK bilgisayarda kalır; kayıt `docs/teknik/f1-uctan-uca.md` 5. bölümdedir. Paket ve mağaza yayını ayrı kurucu kararıdır (`ISLETIM.md` 5.7).
- **Rol metinleri.** Şefin desteklenmeyen platformu seçmesini önlemek ya da inceleyiciye doğrulamanın koşmadığını söylemek `bridge/roles/**` değişikliğidir (R3); U2 kararıyla birlikte ele alınmalıdır.
