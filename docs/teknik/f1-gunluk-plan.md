# F1 günlük plan: tasarım kaydı

İş: #366. Kanıt tabanı: `main` `b9ffac8` (tam SHA `b9ffac8e551665d493a665dacc914b8c33be2fe6`). Aşağıdaki her `dosya:satır` bu SHA'dadır. Belge kod yazmaz; uygulama 5. bölümdeki dilimlerle açılır.

Çıkış noktası:

- Planlayıcı saf bir işlevdir: girdi hedefler, portföy, fırsat ve deney kuyruğu, bakım işleri, bütçeler, bekleyen kararlar ve saat; çıktı sıralı iş listesi, her işin akış türü, ayrılan bütçe ve neyi beklediği (`docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md:174`). Asgari veri `goals`, `work_items`, `schedules`; `projects`, `jobs`, `features` değişmez (aynı dosya `:178`). Bugün sekmesi "Senden beklenen", günlük plan ve özetle yönetim paneline döner (`:179`). F1'in ilk dilimi: hedef kaydı, karar kuyruğu ucu, günlük plan ucu ve özet (`:181`).
- Köprü aynı anda tek iş koşar (`bridge/src/FounderOs.Bridge/Application/JobWorker.cs:10`, `bridge/src/FounderOs.Bridge/Application/JobQueue.cs:5`). Aktif proje sınırı 2'dir (`bridge/src/FounderOs.Bridge/Domain/Project.cs:10`).
- Bugün D1 şu sırayla çizilir: ofis kartı, "Son 24 saat" kartı, ("Yeni proje" düğmesi), "Senden beklenen", "Aktif projeler" küçük kartları, "Hedefler" (`mobile/lib/presentation/today/today_screen.dart:182-237`).

Bu kaydın tanımı: **günlük plan, ekibin bugün kurucu kararı beklemeden yürüttüğü ve yürüteceği işlerin sıralı listesidir.** Kurucunun kararını bekleyen her şey karar kuyruğundadır; sayımlar özettedir; hedefler Hedefler bölümündedir. Plan bunları yinelemez.

## 1. Kalemler

Plana aday kalem türleri ve bugünkü kod karşılığı:

| # | Kalem | Kodda karşılığı | Ayırt eden alan |
|---|---|---|---|
| P1 | Koşan iş | Var. İş durumu `Running` (`mobile/lib/domain/team/team_job.dart:23-34`); köprüde aynı anda en çok bir tane (`JobWorker.cs:10`). Proje evresi `Working` (`Project.cs:36`). | Ayrıntıda son işin `status = running` (`team_job.dart:59`; işler eski → yeni, `mobile/lib/domain/team/team_project.dart:99-100`). Özette iş durumu yok; yalnız evre ve aşama (`team_project.dart:47-48`). |
| P2 | Sıradaki iş | Var. `Queued` iş, evre `Working` (`Project.cs:36`). Köprü kuyruğu sınırsız, tek okuyuculu bir kanaldır ve eklenme sırasıyla okunur (`JobQueue.cs:8`, `:13`, `:29`); açılışta bekleyen işler `created_at` sırasıyla yeniden eklenir (`JobWorker.cs:113-116`, `bridge/src/FounderOs.Bridge/Infrastructure/SqliteJobStore.cs:376-379`). Kuyruk sırasının her durumda `createdAt` sırasına eşit olduğu ölçülmedi. | Ayrıntıda son işin `status = queued`; bekleme başlangıcı işin `createdAt`'ı (`team_job.dart:63`). |
| P3 | Ara an (sıradaki iş henüz oluşmadı) | Var. Son iş `Done`/`Approved`/`Revised` ve zincir bir adım veriyorsa evre `Working` (`Project.cs:31`, `:36`, `:41-42`; `bridge/src/FounderOs.Bridge/Domain/Pipeline.cs:16`). `Revised` kapıdan düzeltmeye dönen iştir; kendisi koşmaz, zincir aynı aşamada yeni iş açar (`bridge/src/FounderOs.Bridge/Domain/JobTransitions.cs:15`, `Pipeline.cs:11-13`). | Evre `working`, son iş `done`/`approved`/`revised`. Ayrıntısız `working` proje de bu türe düşer (P1 ile P2 ayrımı ayrıntı ister). |
| P4 | Projenin süren ve sıradaki yol haritası maddesi | Var. Özette süren madde ve sayılar (`roadmap.current`, `total`, `merged`; `mobile/lib/domain/team/roadmap.dart:8-30`, `team_project.dart:62`); ayrıntıda maddeler ve durumları (`pending`, `active`, …; `roadmap.dart:5`, `:33-51`, `team_project.dart:102-103`). | Ayrı kalem değildir: P1–P3 kaleminin ikinci satırıdır (4. bölüm). |
| P5 | Bugünün hedefleri (ufku gün) | Var. `GoalHorizon.Day` (`bridge/src/FounderOs.Bridge/Domain/Goal.cs:6`), ufuk başına en çok 3 etkin hedef (`Goal.cs:27`); mobilde `goal.dart:3`, gruplama `goal.dart:61-71`. | Plana girmez: Hedefler bölümü gösterir (örtüşme tablosu). |
| P6 | Hedefe bağlı sıradaki adım | Kodda yok. Hedef kaydında proje ya da iş bağı yoktur (`Goal.cs:13`); projede hedef bağı yoktur (`Project.cs:4-5`). | — |
| P7 | Fırsat ve deney kuyruğu, bakım işi (`work_items`) | Kodda yok. Köprüde iş yalnız proje ve zincir üzerinden doğar (`bridge/src/FounderOs.Bridge/Api/JobEndpoints.cs:20-22`). | — |
| P8 | Zamanlanmış iş (`schedules`), ayrılan bütçe | Kodda yok. Zamanlayıcı servisi ve bütçe havuzu yoktur; köprüde tek arka plan işleyicisi `JobWorker`'dır (`JobWorker.cs:9-13`). | — |

Karar kuyruğu ve özetle örtüşen ve plana girmeyen kalemler:

| Kalem | Gösterildiği yer | Plandaki karşılığı |
|---|---|---|
| Kapıdaki iş (kapsam, plan, birleştirme, kalite eşiği) | Karar kuyruğu K1–K4 (`mobile/lib/domain/team/decision_queue.dart:44-83`, `:85-113`) | Yok. Evresi `awaitingDecision` olan proje plana girmez. |
| Düşen ve durdurulan iş | Karar kuyruğu K5–K6 (`decision_queue.dart:115-131`) | Yok. Evresi `failed` olan proje plana girmez. |
| Biten, kapıda, düşen iş ve etkin proje sayıları | Özet (`bridge/src/FounderOs.Bridge/Domain/DigestBuilder.cs:7-8`, `:63-90`; `mobile/lib/domain/team/digest.dart:6-39`) | Yok. Plan sayı göstermez, iş gösterir. |
| Etkin hedefler | Hedefler bölümü (`mobile/lib/presentation/today/widgets/goals_section.dart:14-16`); özette ufuk sayıları (`DigestBuilder.cs:82-88`) | Yok (P5). |
| Çalışan proje kartı | "Aktif projeler" (`today_screen.dart:178-181`, `:218-225`) | Plan bu kartların yerini alır (4. bölüm); aynı proje iki bölümde görünmez. |

Ofis kartının durum satırı odak projeyi anlatır (`docs/flutter/D-EKRANLAR.md:108`, `:119-127`); kalem listesi değildir, yerinde kalır.

Sonuç: ilk sürümde plan P1–P3'ü, P4'ü kalemin ikinci satırı olarak gösterir. P6–P8'in verisi yoktur; plan onları uydurmaz. Plan, evresi `working` olan arşivsiz projelerden proje başına en çok bir kalem üretir: projenin son işi tektir ve evre ondan türer (`Project.cs:25-44`).

## 2. Hazır seçenekler

Sınıflar `.github/kapi/yollar.yml` ile bu SHA'da okundu. Bir yol birden çok sınıfa düşerse yüksek olan geçerlidir (`yollar.yml:8`); `bridge/src/**` R2'dir (`yollar.yml:69`), bu yüzden R1 listesindeki `bridge/src/**/Domain/**` (`yollar.yml:94`) dahil `bridge/src/` altındaki her dosya R2'dir. `mobile/lib/**` ve `mobile/test/**` R1'dir (`yollar.yml:98-99`); `mobile/lib/data/**` ve `mobile/lib/domain/team/{merge_gate,team_gateway,team_decoding}.dart` R2'dir (`yollar.yml:76`, `:80`); `mobile/test/goldens/**` altında değişen dosya R2'dir (`yollar.yml:14`, `:112-113`).

### (a) Mevcut uçlarla istemcide saf işlev

- Veri: `GET /api/projects` (özet: evre, aşama, süren madde, son etkinlik) ve `working` projeler için `GET /api/projects/{id}` (işler ve maddeler). Bugün ekran ayrıntıyı odak proje ve karar bekleyenler için okur (`mobile/lib/presentation/today/today_notifier.dart:182-192`); odak proje önce `working` olandır (`D-EKRANLAR.md:108`). Aktif proje sınırı 2 olduğundan ek okuma çoğunlukla bir projedir; gerçek istek sayısı ve süresi ölçülmedi.
- Dokunduğu dosyalar: yeni `mobile/lib/domain/team/daily_plan.dart` ve testi (R1); ekranda `today_notifier.dart`, `today_screen.dart`, kart bileşeni, `app_tr.arb` (R1); D1 altın görselleri değişeceği için ekran dilimi R2.
- Ağ geçidi (`team_gateway.dart`, R2) ve çözücü (`team_decoding.dart`, R2) değişmez: gereken alanlar mobil modelde var (`team_job.dart:56-78`, `team_project.dart:43-66`, `roadmap.dart:33-51`).
- Köprü değişikliği: yok. Yeni tablo: yok.
- Test yükü: mobilde tablo güdümlü birim testleri; ekran diliminde widget ve altın testleri.

### (b) Köprüde tek salt okunur uç ve saf `Planner`

- Örnek: `GET /api/plan`; saf `Planner.Build(projects, jobs, features, now)` köprünün `Domain` klasöründe, uç `IJobStore.ListProjectsAsync`, `ListAsync`, `ListFeaturesAsync` ile okur (`DigestEndpoints.cs:30-42` aynı döngüyü kurar).
- Dokunduğu dosyalar: `bridge/src/FounderOs.Bridge/Domain/Planner.cs`, yeni uç dosyası ve kaydı (`bridge/src/FounderOs.Bridge/Api/PlanEndpoints.cs`, `Program.cs`), `Contracts.cs`, köprü testleri (`bridge/tests/**`, R1); mobilde `team_gateway.dart`, `mobile/lib/data/team/http_team_gateway.dart`, `team_decoding.dart`.
- Sınıf: **R2** (köprü kaynağı ve mobil veri katmanı).
- Köprü değişikliği: var; eski köprüde 404 dalı gerekir (hedef ve özette olduğu gibi, `today_screen.dart:191`, `:226`).
- Test yükü: köprüde `Planner` ve uç testleri, mobilde çözücü testi.
- Kazanç: tek istek; spec'teki "günlük plan ucu" ifadesine harfiyen uyar; P7–P8 doğduğunda verinin doğal yeri olur.

### Seçim

**(a) seçildi.** Gerekçe: P1–P4'ün verisi bugünkü iki uçta tamdır; ilk dilim köprüye dokunmadan R1 olarak birleşebilir; Yerel Kapı kapalıyken (`docs/yonetim/ISLETIM.md` 5. bölüm madde 3) köprü değişikliği kurucunun makinesinde denenemez. Karar kuyruğu da aynı yolu seçti (`docs/teknik/f1-karar-kuyrugu.md` 2. bölüm); iki bölüm aynı ayrıntı okumasını paylaşır. Planı kuran mantık saf işlevde durduğu için (b)'ye geçişte ekran değişmez, yalnız veri kaynağı değişir. (b), P7 ya da P8'in verisi doğduğunda açılır. Bu seçim spec'teki "günlük plan ucu" ifadesinden ilk sürüm için sapmadır; 6. bölümde soru 1.

`work_items` ve `schedules` ilk sürüme gerekmez. Gerekçe: P1–P4 mevcut `jobs` ve `features` kayıtlarından türer; `work_items`'ın taşıyacağı fırsat, deney ve bakım işi bugün yoktur (P7) ve onu yazacak akış da yoktur; `schedules` bir zamanlayıcı servisi ister (P8), o da bu işin kapsamı dışındadır. İkisi de köprüde yeni şema demektir (R2) ve boş tablo olarak eklenmeleri plana bir şey katmaz. İlk kayıt doğduğunda ayrı işle açılır (6. bölüm soru 3).

Yeni tablo, yeni paket, yeni servis, model çağrısı ve ücretli API önerilmez.

## 3. Sıralama, sınır ve boş durum

Sıra (saf işlevde; aynı girdi aynı sırayı verir):

1. Önce koşan iş (P1), sonra sıradaki iş (P2), sonra ara an ve ayrıntısız `working` proje (P3). Gerekçe: köprünün yürütme sırasıdır; tek yuva önce koşanı bitirir, sonra kuyruğu okur.
2. P2 içinde işin `createdAt`'ı eski olan önce (köprünün kuyruğa ekleme sırası; 1. bölüm P2 notu). P3 içinde projenin `lastEventAt`'ı eski olan önce, o yoksa `createdAt`.
3. Eşitlikte proje kimliği (artan).
4. Arşivli proje ve evresi `working` olmayan proje plana girmez (1. bölüm örtüşme tablosu).

Sınır: en çok 5 kalem. Aktif proje sınırı 2 olduğundan plan çoğunlukla 1–2 kalemdir; sınır gerekçeyle aşılabildiği için (`bridge/src/FounderOs.Bridge/Api/ProjectEndpoints.cs:39-40`) üst sınır konur. Fazlası için listenin altında tek satır: "+<k> proje daha" → Projeler (D2).

Boş durum: kalem yoksa bölüm gösterilmez. Gerekçe: ofis kartı aynı durumu "Ekip boşta" ile anlatır (`D-EKRANLAR.md:127`) ve odak proje yokken "Yeni proje" düğmesi zaten görünür (`today_screen.dart:196-202`); karar kuyruğunun boş kuralı da aynıdır (`D-EKRANLAR.md:145`).

## 4. Ekran (taslak)

Bu bölüm taslaktır. Ekran uygulaması kurucunun ekran onayından sonra başlar.

**Yer: D1'de "Senden beklenen"in hemen altında, "Aktif projeler" küçük kartlarının yerinde; ayrı ekran yok.** Karar kuyruğu tasarımından sonra "Aktif projeler" yalnız `working` evresini gösterir (`D-EKRANLAR.md:166`); plan tam olarak bu projeleri sıralı ve açıklamalı gösterdiği için iki bölüm birleşir. Sıra: ofis, "Son 24 saat", "Senden beklenen", "Bugünün planı", "Hedefler". Spec'teki sıra "Senden beklenen", günlük plan, özettir (`2026-11-26-revizyon-kararlari-design.md:179`); özetin yeri değişmez, 6. bölümde soru 2.

Ölçüler `D-EKRANLAR.md` "Ortak ölçüler"dendir (`D-EKRANLAR.md:22`): D1'de bölümler arası 16; bölüm başlığı mevcut `_SectionTitle` (kart başlığı stili ve `StatusTag` sayı, `today_screen.dart:333-357`); kalemler arası mevcut iç aralık; kart mevcut `ActiveProjectCard` (ad, etiket, aşama çubuğu; `mobile/lib/presentation/today/widgets/active_project_card.dart:10`) ve altına gövde 13/18 tek cümle, alt yazı 11/14 `textMuted` ikinci satır. Etiket tonları "Etiket metinleri" tablosundadır (`D-EKRANLAR.md:39-45`). Yeni ölçü, renk, bileşen paketi ya da animasyon yok.

Bölüm başlığı: "Bugünün planı" ve kalem sayısı (yeni metin).

Kalem başına kart metni (tam):

| Kalem | Etiket (ton) | Cümle | İkinci satır |
|---|---|---|---|
| P1 koşan, ajan aşaması | aşamanın adı (`research`; `D-EKRANLAR.md:41`) | "<Rol> çalışıyor: <süren madde>." Süren madde yoksa "<Rol> çalışıyor." (yeni metin) | P4 satırı |
| P1 koşan, köprü aşaması (doğrulama, birleştirme) | aşamanın adı (`research`) | "Köprü çalışıyor: <süren madde>." Süren madde yoksa "Köprü çalışıyor." (`D-EKRANLAR.md:124` başlığı) | P4 satırı |
| P2 sıradaki | "Sırada" (`neutral`; `D-EKRANLAR.md:225` "Sırada" etiketi) | "Önceki iş bitince <rol> başlar." (yeni metin) | P4 satırı |
| P3 ara an ya da ayrıntısız | aşamanın adı (`research`) | "<Aşama> sürüyor." (`D-EKRANLAR.md:41` detay etiketi) | P4 satırı |

P4 satırı (ikinci satır): yol haritası varsa "<birleşen>/<toplam> iş birleşti" (`roadmap.dart:22-26`); ayrıntıda bekleyen madde varsa sonuna " · Sırada: <ilk bekleyen maddenin başlığı>" eklenir; yol haritası yoksa ikinci satır yoktur. Rol, aşamadan bugünkü eşlemeyle çıkar (`D-EKRANLAR.md:108`; `mobile/lib/domain/team/office_state.dart:59`).

Karta dokununca proje detayı açılır (bugünkü `ActiveProjectCard` davranışı, `today_screen.dart:223`). Ekran okuyucu etiketi: "<Proje adı>, <etiket>, <cümle>, <ikinci satır>". Kartta düğme yoktur; plan hiçbir işi başlatmaz, durdurmaz, sırasını değiştirmez (K7 ürün kuralı: ajan önerir, kurucu karar verir).

## 5. Uygulama dilimleri

Üç iş; sıralı ve her biri tek başına birleşebilir. Dilim 3, karar kuyruğunun ekran dilimiyle (`f1-karar-kuyrugu.md` 5. bölüm Dilim 3) aynı dosyalara yazar; o iş birleşmeden açılmaz (tek yazan).

### Dilim 1: plan işlevi (R1)

- Amaç: kalemleri ve sırayı kuran saf işlev. Ekran ve ağ değişmez.
- İzinli dosya kapsamı: `mobile/lib/domain/team/daily_plan.dart` (yeni), `mobile/test/domain/team/daily_plan_test.dart` (yeni).
- Sınıf: R1 (`mobile/lib/**` ve yeni dosya olarak `mobile/test/**`).
- Girdi ve çıktı: `List<TeamProjectSummary>`, `Map<String, TeamProject>` (ayrıntılar), `DateTime now` → en çok 5 kalemlik sıralı `List<DailyPlanItem>` ve kesilen kalem sayısı; kalem türü `running`, `queued`, `idle`; aşama; süren madde başlığı; `merged`/`total`; ilk bekleyen madde başlığı. `merge_gate.dart` ve `decision_queue.dart` değişmez.
- Kabul ölçütleri: P1–P3'ün her biri doğru türle çıkar; 3. bölümdeki sıra; arşivli proje ve `awaitingDecision`/`failed`/`stopped`/`merged`/`unknown` evresi plana girmez; proje başına en çok bir kalem; ayrıntısız `working` proje `idle` olur; 5'ten çok kalemde ilk 5 ve kesilen sayı döner; son işi `revised` olan proje `idle` olur.
- Birim testleri (tablo güdümlü): üç türün her biri; koşan iş sıradakinin önünde; iki sıradaki iş `createdAt`'a göre; eşit zamanda kimlik sırası; ayrıntısız proje; yol haritası yok, var, bekleyen maddeli; altı proje ile sınır.
- Negatif test: `awaitingDecision` ve `failed` proje plan çıktısında yok (karar kuyruğuyla örtüşmez); arşivli `working` proje yok; boş girdi boş liste ve sıfır kesilen döner.

### Dilim 2: ekran belgesi (R0)

- Amaç: 4. bölümü kurucu onayına sunulacak ekran belgesine çevirmek; Figma çerçevesi kurucunun işidir.
- İzinli dosya kapsamı: `docs/flutter/D-EKRANLAR.md`.
- Sınıf: R0 (`docs/**`).
- Kabul ölçütleri: D1'de "Bugünün planı" paragrafı 4. bölüme göre yazılı ve "Aktif projeler" paragrafının yerini alıyor; kart metinleri tam; yeni ölçü yok; paragraf "taslak" işaretli ve kurucu onayı satırı boş.
- Test: yok (belge). Negatif test: `git diff --name-only origin/main...HEAD` tek satır `docs/flutter/D-EKRANLAR.md` döner.

### Dilim 3: D1 bölümü (R2)

- Ön koşul: Dilim 1 birleşmiş; Dilim 2'deki ekran kurucu tarafından onaylanmış; karar kuyruğu ekran dilimi birleşmiş.
- Amaç: "Aktif projeler" kartlarını plan işleviyle çizilen "Bugünün planı" bölümüyle değiştirmek.
- İzinli dosya kapsamı: `mobile/lib/presentation/today/today_screen.dart`, `mobile/lib/presentation/today/today_notifier.dart`, `mobile/lib/presentation/today/widgets/active_project_card.dart`, `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_localizations.dart`, `mobile/lib/l10n/app_localizations_tr.dart`, `mobile/test/presentation/today/today_screen_test.dart`, `mobile/test/goldens/screens_golden_test.dart`, `mobile/test/goldens/D1-plan.png` (yeni) ve `working` proje gösteren mevcut D1 altın görselleri (dosya adları dilim açılırken `mobile/test/goldens/` listesinden yazılır).
- Sınıf: R2. Kod yolları R1'dir; değişen altın görsel ve `screens_golden_test.dart` `altin` desenindedir (`yollar.yml:112-113`). Kurucu onayıyla birleşir.
- Kabul ölçütleri: 4. bölümdeki başlık, kart metinleri ve sıra; `today_notifier.dart` ayrıntıyı `working` evreli arşivsiz projeler için de okur; ayrıntısı okunamayan proje kalemi düşürmez (`idle`); "Aktif projeler" kartları ve başlığı kalkar; kalem yoksa bölüm yok; 5'i aşan kalemde "+<k> proje daha" satırı Projeler'e gider; ekran okuyucu etiketi 4. bölümdeki gibi.
- Testler: widget testi (koşan ve sıradaki iki kalem, sıra ve metinler; yol haritalı ikinci satır); altın `D1-plan.png` (koşan + sıradaki); güncellenen D1 altın görselleri.
- Negatif test: plan boşken bölüm başlığı yok; `awaitingDecision` proje plan bölümünde yok, yalnız "Senden beklenen"de; kartta düğme yok.

## 6. Açık sorular

1. İlk sürüm spec'teki "günlük plan ucu" yerine mevcut iki uçla mı okunsun? Öneri: evet; köprü ucu P7 ya da P8'in verisi doğduğunda açılır.
2. D1 sırası spec'teki gibi "Senden beklenen, plan, özet" olsun mu (özet karttan aşağı iner)? Öneri: şimdi hayır; özet yerinde kalır, altın görsel değişikliği küçük tutulur.
3. `work_items` ve `schedules` tabloları şimdi açılsın mı? Öneri: hayır; ilk fırsat, deney ya da bakım işi kaydı ve zamanlayıcı kararıyla ayrı işte.
4. Hedef ile proje arasında bağ (P6) kurulsun mu? Öneri: şimdi hayır; plan hedef göstermez, bağ köprü şeması ister (R2) ve ayrı karar kartıyla açılır.
5. Plan "Aktif projeler" kartlarının yerini alsın mı? Öneri: evet; aynı proje iki bölümde görünmez.
