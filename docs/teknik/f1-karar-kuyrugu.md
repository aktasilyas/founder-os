# F1 karar kuyruğu: tasarım kaydı

İş: #360. Kanıt tabanı: `main` `080d62d` (tam SHA `080d62d540c046a5cb031eb26a5fd21f54cc5065`). Aşağıdaki her `dosya:satır` bu SHA'dadır. Belge kod yazmaz; uygulama 5. bölümdeki dilimlerle açılır.

Çıkış noktası:

- Karar kuyruğu ilk hâlinde yeni tablo istemez; kapıda bekleyen işler, düşmüş ve takılmış işler ve politika istisnası istekleri tek uçtan okunur (`docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md:177`). F1'in ilk dilimi hedef kaydı, karar kuyruğu ucu, günlük plan ucu ve özettir (aynı dosya `:181`). Telefonda Bugün sekmesi "Senden beklenen", günlük plan ve özetle yönetim paneline döner (aynı dosya `:179`).
- "Ayna" aşaması telefonda Günlük Özet'i ve karar kuyruğunu gösterir (`docs/reference/2026-12-02-nihai-isletim-modeli-arastirma-raporu.md:981`).
- Bugün D1'de "Senden beklenen" bölümü vardır: yalnız evresi `awaitingDecision` olan projeler (`docs/flutter/D-EKRANLAR.md:131`, `mobile/lib/presentation/today/today_screen.dart:174-177`, `:203-217`).

## 1. Kalemler

Kuyruğa giren kalem türleri ve bugünkü kod karşılığı:

| # | Kalem | Kodda karşılığı | Ayırt eden alan |
|---|---|---|---|
| K1 | Kapsam kapısı | Var. `Scope` aşamasının kapısı `kapsam` (`bridge/src/FounderOs.Bridge/Domain/StageProfile.cs:35`); iş `Running → WaitingGate` geçer (`bridge/src/FounderOs.Bridge/Application/JobWorker.cs:368-371`). | Son iş `Status = WaitingGate`, `Stage = Scope`; özetteki `Gate = "kapsam"` (`bridge/src/FounderOs.Bridge/Api/Contracts.cs:109`). |
| K2 | Plan kapısı | Var. `Plan` aşamasının kapısı `plan` (`StageProfile.cs:38`); aynı geçiş (`JobWorker.cs:368-371`). | `Status = WaitingGate`, `Stage = Plan`, `Gate = "plan"`. |
| K3 | Birleştirme kapısı (maddesiz, eski K4) | Var. `Review` aşamasının kapısı `birlestirme` (`StageProfile.cs:48`); maddesiz incelemede her zaman kapıya gelir (`JobWorker.cs:368-371`). | `Status = WaitingGate`, `Stage = Review`, `FeatureSeq = null`, `Quality = null`. |
| K4 | Kalite eşiği kapısı | Var. Maddeli incelemede `FixBudget.Decide` `Gate` dönerse (eşik geçmedi ve düzeltme turu bitti ya da düzeltilemez) iş `birlestirme` kapısına gelir (`bridge/src/FounderOs.Bridge/Domain/FixBudget.cs:22-29`, `JobWorker.cs:441-446`). Eşik geçerse kapı yoktur, otomatik birleşir (`FixBudget.cs:24-27`). | `Status = WaitingGate`, `Stage = Review`, `FeatureSeq` dolu, `Quality.Passed = false`; nedenler `Quality.Issues` (`bridge/src/FounderOs.Bridge/Domain/QualityVerdict.cs:4`). |
| K5 | Düşen iş | Var. `Running → Failed` (`bridge/src/FounderOs.Bridge/Domain/JobTransitions.cs:11`); süre aşımında hata metni yazılır (`JobWorker.cs:593-595`). Proje evresi `Failed` (`bridge/src/FounderOs.Bridge/Domain/Project.cs:39`); yeniden deneme yalnız projenin son işi `Failed`/`Cancelled` iken (`bridge/src/FounderOs.Bridge/Api/JobEndpoints.cs:28`, `:120-138`). | Son iş `Status = Failed`; `Error`. |
| K6 | Durdurulan iş | Var. `Cancelled` da evreyi `Failed` yapar (`Project.cs:39`) ve aktif proje sınırına sayılır (`Project.cs:13`). | Son iş `Status = Cancelled`. |
| K7 | Takılan iş (koşuyor görünüp ilerlemeyen) | Kodda yok. Ayrı bir "takıldı" durumu ya da süre bekçisi yoktur. Koşu süre aşımında `Failed` olur (`JobWorker.cs:593-595`); köprü yeniden başlarsa yarıda kalan `Running` işler `Failed` yapılır (`JobWorker.cs:103-107`, ileti `JobWorker.cs:26`). Süre aşımının her durumda tetiklendiği ölçülmedi. | — |
| K8 | Politika istisnası isteği | Kodda yok. Bugünkü tek istisna aktif proje sınırının gerekçeyle aşılmasıdır; bu bir istek değil, kurucunun verdiği karardır ve ilk işe "Sınır aşıldı: …" olayı olarak yazılır (`bridge/src/FounderOs.Bridge/Api/ProjectEndpoints.cs:39-40`, `bridge/src/FounderOs.Bridge/Infrastructure/SqliteJobStore.cs:101`). Bekleyen istisna isteği kaydı yoktur; F0-4 onay modeliyle gelir (`2026-11-26-revizyon-kararlari-design.md:177`). | — |

Sonuç: ilk sürümde kuyruk K1–K6'yı gösterir. K7 ve K8'in verisi yoktur; kuyruk onları uydurmaz. İkisi veri doğduğunda (K7 için süre bekçisi, K8 için F0-4) ayrı işle eklenir.

Proje başına tek kalem vardır: projenin son işi ya kapıdadır ya düşmüştür; ikisi aynı anda olmaz (`Project.cs:34-44` son işin durumuna bakar).

## 2. Hazır seçenekler

Sınıflar `.github/kapi/yollar.yml` ile kapının kendi hesabıyla (`.github/kapi/kapi.py` `Harita.sinif`) bu SHA'da hesaplandı. Dikkat: `bridge/src/**` R2 desenidir ve bir yol birden çok sınıfa düşerse yüksek olan geçerlidir (`yollar.yml:8`); bu yüzden R1 listesindeki `bridge/src/**/Domain/**` ve `bridge/src/**/Api/{Digest,Goal,Job,Project}Endpoints.cs` dahil **`bridge/src/` altındaki her dosya bugün R2'dir**. Mobilde `mobile/lib/data/**`, `mobile/lib/domain/team/{merge_gate,team_gateway,team_decoding}.dart` R2, `mobile/lib/**`'un geri kalanı ve `mobile/test/**` R1'dir; `mobile/test/goldens/**` altında değişen dosya R2'dir.

### (a) Mevcut uçlarla istemcide birleştirme

- Veri: `GET /api/projects` (özet; evre, aşama, kapı adı, son olay zamanı; `ProjectEndpoints.cs:193-200`, `Contracts.cs:91-93`) ve kalem başına `GET /api/projects/{id}` (işler, `Quality`, `Error`, `UpdatedAt`). Bugün ekran bunu zaten yapar: karar bekleyen her proje için ayrıntı okunur (`mobile/lib/presentation/today/today_notifier.dart:180-187`). `GET /api/jobs` (`JobEndpoints.cs:23`, `:37-38`) ve `GET /api/digest` (`bridge/src/FounderOs.Bridge/Api/DigestEndpoints.cs:9`) gerekmez; özet sayımları kuyruğu değil kartı besler.
- Dokunduğu dosyalar: yeni saf işlev `mobile/lib/domain/team/decision_queue.dart` (R1), testi `mobile/test/domain/team/decision_queue_test.dart` (R1); ekranda `today_notifier.dart`, `today_screen.dart`, yeni bileşen dosyası ve `app_tr.arb` (R1); D1 altın görselleri değişirse R2.
- Ağ geçidi (`team_gateway.dart`, R2) ve çözücü (`team_decoding.dart`, R2) değişmez: gereken alanlar mobil modelde var (`mobile/lib/domain/team/team_job.dart:56-78`, `mobile/lib/domain/team/team_project.dart:43-66`).
- Köprü değişikliği: yok.
- Test yükü: mobilde tablo güdümlü birim testleri; köprüde yok.
- Bedel: K5/K6 için de ayrıntı okunur; aktif proje sınırı 2 olduğundan (`Project.cs:10`) okuma sayısı küçüktür ama sınır gerekçeyle aşılabilir. Gerçek istek sayısı ve süresi ölçülmedi.

### (b) Tek yeni salt okunur uç

- Örnek: `GET /api/decisions`; kalemleri köprü hesaplar, `IJobStore.ListByStatusAsync` (`bridge/src/FounderOs.Bridge/Application/IJobStore.cs:95`) ile `WaitingGate`, `Failed`, `Cancelled` okunur, projenin son işi olmayanlar elenir.
- Dokunduğu dosyalar: yeni uç dosyası ve kayıt (`bridge/src/FounderOs.Bridge/Api/*.cs`, `Program.cs`), sözleşme kaydı (`Contracts.cs`), köprü testleri (`bridge/tests/**`, R1); mobilde ağ geçidi, HTTP uygulaması ve çözücü (`team_gateway.dart`, `mobile/lib/data/team/http_team_gateway.dart`, `team_decoding.dart`).
- Sınıf: **R2** (köprü kaynağı ve mobil veri katmanı).
- Köprü değişikliği: var; ayrıca köprü sürümü eski olan telefonda 404 dalı gerekir (bugün hedef ve özet için yapıldığı gibi; `today_screen.dart` "Köprü özeti tanımıyorsa (404)").
- Test yükü: köprüde uç ve sözleşme testleri, mobilde çözücü testi.
- Kazanç: tek istek; spec'teki "tek uçtan okunur" ifadesine harfiyen uyar; K8 geldiğinde istisna isteklerinin doğal yeri olur.

### Seçim

**(a) seçildi.** Gerekçe: K1–K6'nın verisi bugünkü iki uçta tamdır; köprüye dokunmadan, ilk dilim R1 olarak ve kurucu onayı beklemeden birleşebilir; Yerel Kapı kapalıyken (`docs/yonetim/ISLETIM.md` 5. bölüm madde 3) köprü değişikliği kurucunun makinesinde denenemez. Kuyruğu kuran mantık saf bir işlevde durduğu için (b)'ye geçişte ekran değişmez, yalnız veri kaynağı değişir. (b), K8'in verisi F0-4 ile doğduğunda ya da (a)'nın istek sayısı ölçülüp sorun çıktığında açılır. Bu seçim spec'teki "tek uç" ifadesinden ilk sürüm için sapmadır; 6. bölümde soru 1.

Yeni tablo, yeni paket, yeni servis ve ücretli API önerilmez.

## 3. Sıralama ve boş durum

Sıra (saf işlevde, aynı girdi aynı sırayı verir):

1. Önce kapı kalemleri (K1–K4), sonra düşen ve durdurulan (K5, K6). Gerekçe: kapı kalemi zinciri tutan karardır; düşen işin sonraki adımı da kurucudadır ama zinciri kurucu kararı değil yeniden deneme açar.
2. Grup içinde en uzun bekleyen önce: bekleme başlangıcı son işin `updatedAt`'ıdır (kapıya ya da düşmeye geçtiği an; bugünkü kartın göreli zamanı da buna bakar, `mobile/lib/presentation/today/widgets/pending_decision_card.dart:62-73`). Ayrıntı okunamadıysa projenin `lastEventAt`'ı, o da yoksa `createdAt`.
3. Eşitlikte proje kimliği (artan).
4. Arşivli proje kuyruğa girmez (`today_notifier.dart:185` ile aynı kural).

Bugünkü sıra farklıdır: liste önce grup, sonra en yeni proje önce dizilir (`team_project.dart:138-152`). Kuyruk bu sıralamayı kullanmaz.

Boş durum: kalem yoksa bölüm gösterilmez; bugünkü D1 kuralıdır (`D-EKRANLAR.md:131`) ve altın görselleri korur. Boş satır ("Senden beklenen karar yok.") istenirse 6. bölümde soru 3.

## 4. Ekran (taslak)

Bu bölüm taslaktır. Ekran uygulaması kurucunun ekran onayından sonra başlar.

**Yer: D1 "Senden beklenen" bölümünün genişlemesi; ayrı ekran yok.** Gerekçe: spec Bugün sekmesini "Senden beklenen"le yönetim paneli yapar (`2026-11-26-revizyon-kararlari-design.md:179`); bölüm, kart ve "Kararı ver" akışı zaten var; aktif proje sınırı 2 olduğundan kuyruk kısa kalır ve ayrı ekran bir dokunuş ekler. Kalem sayısı 5'i geçerse ayrı ekran yeniden düşünülür (6. bölüm soru 4).

Değişiklikler:

- Bölüm K1–K6'yı 3. bölümdeki sırayla gösterir. Düşen ve durdurulan projeler "Aktif projeler" küçük kartından bu bölüme taşınır; "Aktif projeler" yalnız `working` evresini gösterir.
- Bölüm başlığı değişmez: "Senden beklenen" ve kalem sayısı (`mobile/lib/l10n/app_tr.arb:2299`, `today_screen.dart:205`).
- Ölçüler `D-EKRANLAR.md` "Ortak ölçüler"dendir (`D-EKRANLAR.md:22`): D1'de bölümler arası 16, kartlar arası mevcut iç aralık; kart zemini `bgCard`, köşe 24 ve iç boşluk 18 (karar kartı ölçüsü); kart başlığı 16/22 SemiBold, gövde 13/18, alt yazı 11/14 `textMuted`. Yeni ölçü yok.
- Bileşenler: mevcut `PendingDecisionCard` (`pending_decision_card.dart:77`) kapı kalemleri için aynen; düşen ve durdurulan için aynı kart iskeleti. Etiket mevcut `StatusTag` (`mobile/lib/presentation/common/status_tag.dart:6`), tonlar `D-EKRANLAR.md:41-43` tablosundaki gibi. Düğme mevcut birincil düğme. Yeni animasyon yok.

Kalem başına kart metni (tam):

| Kalem | Etiket (ton) | Cümle | Düğme → hedef |
|---|---|---|---|
| K1 Kapsam | "Kapsam kararı" (`hold`; `app_tr.arb:1698`) | "Şef kapsamı yazdı ve “<öneri>” öneriyor." ya da öneri okunamazsa "Şef kapsamı yazdı." (bugünkü cümle) | "Kararı ver" → proje detayı |
| K2 Plan | "Plan kararı" (`hold`; `app_tr.arb:2133`) | "Mimar · Planı yazdı" (bugünkü cümle, `pending_decision_card.dart:30-31`) | "Kararı ver" → proje detayı |
| K3 Birleştirme | "Birleştirme kararı" (`hold`; `app_tr.arb:1702`) | "İnceleyici incelemeyi yazdı ve “<öneri>” öneriyor." ya da "İnceleyici incelemeyi yazdı." (bugünkü cümle) | "Kararı ver" → proje detayı |
| K4 Kalite eşiği | "Birleştirme kararı" (`hold`) | "Kalite eşiği geçmedi: <ilk neden>." Neden yoksa "Kalite eşiği geçmedi." (yeni metin) | "Kararı ver" → proje detayı |
| K5 Düşen | "Takıldı" (`noGo`; `app_tr.arb:1323`) | "<Rol> takıldı: <hatanın ilk satırı>." Hata yoksa "<Rol> takıldı." (yeni metin) | "Ne yapacağını seç" → proje detayı |
| K6 Durdurulan | "Takıldı" (`noGo`) | "İşi durdurdun. Yeniden başlatabilir ya da arşivleyebilirsin." (yeni metin) | "Ne yapacağını seç" → proje detayı |

Her kartın ikinci satırı bugünkü gibi göreli zamandır ("3 dk önce"), bekleme başlangıcından (3. bölüm madde 2). Ekran okuyucu etiketi: "<Proje adı>, <etiket>, <cümle>, <göreli zaman>". Kartta karar verilmez; karar ve yeniden deneme proje detayındaki mevcut eylemlerle yapılır (K7 ürün kuralı: ajan önerir, kurucu karar verir). Kuyruk hiçbir kalemi kendisi kapatmaz.

## 5. Uygulama dilimleri

Üç iş; sıralı ve her biri tek başına birleşebilir.

### Dilim 1: kuyruk işlevi (R1)

- Amaç: kalemleri ve sırayı kuran saf işlev. Ekran ve ağ değişmez.
- İzinli dosya kapsamı: `mobile/lib/domain/team/decision_queue.dart` (yeni), `mobile/test/domain/team/decision_queue_test.dart` (yeni).
- Sınıf: R1 (iki yol da R1; `mobile/test/**` yeni dosya `testler` deseninde kalır).
- Girdi ve çıktı: `List<TeamProjectSummary>`, `Map<String, TeamProject>` (ayrıntılar), `DateTime now` → sıralı `List<DecisionQueueItem>`; kalem türü `scope`, `plan`, `merge`, `quality`, `failed`, `cancelled`; bekleme başlangıcı; K4 için ilk kalite nedeni, K5 için hatanın ilk satırı. Kapı ayrımı mevcut `isPlanGate`/`isMergeGate` (`mobile/lib/domain/team/merge_gate.dart:7-15`) ve `gateJob` (`mobile/lib/domain/team/team_board.dart:96`) ile yapılır; `merge_gate.dart` değişmez.
- Kabul ölçütleri: K1–K6'nın her biri doğru türle çıkar; 3. bölümdeki sıra; arşivli proje ve `working`/`merged`/`stopped`/`unknown` evresi kuyruğa girmez; proje başına en çok bir kalem; ayrıntı yoksa kalem yine çıkar, bekleme başlangıcı `lastEventAt` ya da `createdAt` olur.
- Birim testleri (tablo güdümlü): altı türün her biri; iki kapı kalemi bekleme süresine göre; kapı kalemi düşen kalemin önünde; eşit zamanda kimlik sırası; ayrıntısız kalem; K4'te `Quality.Passed = false` ve neden listesi; K3'te `Quality = null`.
- Negatif test: `Quality.Passed = true` olan inceleme işi `quality` türü üretmez; arşivli `awaitingDecision` proje kuyrukta yok; boş girdi boş liste döner.

### Dilim 2: ekran belgesi (R0)

- Amaç: 4. bölümü kurucu onayına sunulacak ekran belgesine çevirmek; Figma çerçevesi kurucunun işidir.
- İzinli dosya kapsamı: `docs/flutter/D-EKRANLAR.md`.
- Sınıf: R0 (`docs/**`).
- Kabul ölçütleri: D1 "Senden beklenen" ve "Aktif projeler" paragrafları 4. bölüme göre yazılı; kart metinleri tam; yeni ölçü yok; bölüm "taslak" işaretli ve kurucu onayı satırı boş.
- Test: yok (belge). Negatif test: `git diff --name-only origin/main...HEAD` tek satır `docs/flutter/D-EKRANLAR.md` döner.

### Dilim 3: D1 bölümü (R2)

- Ön koşul: Dilim 1 birleşmiş, Dilim 2'deki ekran kurucu tarafından onaylanmış.
- Amaç: D1 "Senden beklenen" bölümünü kuyruk işleviyle çizmek; düşen ve durdurulan projeleri bu bölüme taşımak.
- İzinli dosya kapsamı: `mobile/lib/presentation/today/today_screen.dart`, `mobile/lib/presentation/today/today_notifier.dart`, `mobile/lib/presentation/today/widgets/pending_decision_card.dart`, `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_localizations.dart`, `mobile/lib/l10n/app_localizations_tr.dart`, `mobile/test/presentation/today/today_screen_test.dart`, `mobile/test/goldens/screens_golden_test.dart`, `mobile/test/goldens/D1-karar-bekliyor.png`, `mobile/test/goldens/D1-takildi.png`, `mobile/test/goldens/D1-kuyruk.png` (yeni).
- Sınıf: R2. Kod yolları R1'dir; fakat `D1-karar-bekliyor.png` ve `D1-takildi.png` değişir (düşen proje bölüm değiştirir) ve `screens_golden_test.dart` `altin` desenindedir (`yollar.yml` `altin`). Kurucu onayıyla birleşir.
- Kabul ölçütleri: 4. bölümdeki kart metinleri ve sırası; `today_notifier.dart` ayrıntıyı `awaitingDecision` ile birlikte `failed` evreli projeler için de okur; "Aktif projeler" yalnız `working`; kalem yoksa bölüm yok; ekran okuyucu etiketi 4. bölümdeki gibi.
- Testler: widget testi (iki kapı kalemi ve bir düşen kalem, sıra ve metinler); altın `D1-kuyruk.png` (kapsam, kalite eşiği, düşen birlikte); güncellenen `D1-karar-bekliyor.png`, `D1-takildi.png`.
- Negatif test: kuyruk boşken bölüm başlığı yok; arşivli proje kartı yok; kartta onay ya da red düğmesi yok (karar yalnız detayda).

## 6. Açık sorular

1. İlk sürüm spec'teki "tek uç" yerine mevcut iki uçla mı okunsun? Öneri: evet; tek uç K8 (F0-4) ile açılır.
2. Durdurulan iş (K6) kuyruğa girsin mi? Öneri: evet; aktif proje sınırına sayıldığı için karar ister.
3. Kuyruk boşken bölüm yerine "Senden beklenen karar yok." satırı görünsün mü? Öneri: hayır; bugünkü D1 kuralı ve altın görseller korunur.
4. Kalem sayısı 5'i geçerse ayrı "Karar kuyruğu" ekranı açılsın mı? Öneri: şimdi hayır; sınır gerekçeyle aşılıp kuyruk uzarsa ayrı işle.
5. Takılan iş (K7) için süre bekçisi yazılsın mı? Öneri: şimdi hayır; süre aşımı ve yeniden başlatma kurtarması işi zaten `Failed` yapıyor, ihtiyaç ölçülünce ayrı iş.
