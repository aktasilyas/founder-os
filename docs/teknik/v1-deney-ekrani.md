# V1 deney ekranı: tasarım kaydı

## Durum: 29 Aralık 2026 (`main` `dad1c39`)

**Kurucu bu ekranı 28 Aralık'ta onayladı ([#433](https://github.com/aktasilyas/founder-os/issues/433#issuecomment-8144420616)); kodu birleşti.** 8. bölümdeki üç öneri olduğu gibi geçerlidir. Gerçek telefonda denenmedi (#422); gerçek bir deney yapılmadı.

| Parça (7. bölüm) | Birleşen PR |
|---|---|
| Tasarım (bu belge) | #438 |
| 1a hipotez bölümü ve sayfası | #445, #446, #447 |
| 1b deney açma | #451, #452, #453 |
| 1c "Deney" ekranı | #455 |
| 2a sonuç | #458, #459 |
| 2b kanıtsız üç karar | #462, #463, #466, #467 |
| 2c "Devam" ve kanıt seçimi | #470, #472 |
| "Deney" ekranında "Karar ver" düğmesi | #474 |
| 3 uyarı | #476, #478, #480 |
| Okuma hatasının hemen görünmesi | #481 |
| Uçtan uca test | #484 |

Aşağısı 27 Aralık'taki tasarım kaydıdır; yalnız giriş cümlesi geçmiş zamana çevrildi. Kayıttaki "bugün" ve her `dosya:satır` `c69078d` içindir. Kodla satır satır yeniden karşılaştırılmadı.

## Tasarım kaydı: 27 Aralık 2026 (`main` `c69078d`)

Bu kayıt yazıldığında ekran onay bekliyordu; onay gelmeden kod yazılmadı. Onaya sunulanlar 8. bölümdedir.

İş: #436. Kanıt tabanı: `main` `c69078d` (tam SHA `c69078d13730a213bff3a8feb2bfbf164de7a7a4`); her `dosya:satır` bu SHA'dadır. Kurucu kararı (#433, A): deney fikrin GO'sundan sonra yapılır; başarısız deney fikri düşürmez, uyarır. Bulgular koddan okundu, test koşulmadı. Veri katmanı, veritabanı ve karar kuralı değişmez; yeni depo yöntemi, paket ve renk yoktur.

**Lider'in bilmesi gereken:** iş üç dilime bölündü, ama tahminime göre hiçbiri tek PR'a sığmaz. `kapi` 400 ürün satırını geçen PR'ı kırmızı yapar (`.github/kapi/kapi.py:647-661`, `.github/kapi/ayar.json` `boyut`). Bölme noktaları 7. bölümdedir.

Yol kısaltmaları, `mobile/lib/` altında: `experiment.dart`, `decision.dart`, `experiment_repository.dart` → `domain/experiments/`; `drift_experiment_repository.dart` → `data/experiments/`; `experiment_providers.dart` → `presentation/experiments/`; `evidence_section.dart`, `evidence_sheet.dart` → `presentation/evidence/`; `idea_detail_screen.dart`, `decision_screen.dart`, `event_text.dart` → `presentation/ideas/`; `action_error.dart`, `info_row.dart`, `status_tag.dart` → `presentation/common/`.

## 1. Akış

Fikir GO olur → hipotez yazılır → deney açılır → sonuç yazılır → deney kararı verilir. Kayıtlar değişmez ve silinmez (`mobile/lib/data/db/schema.drift:192-262`, `:293-301`); düzeltme yolu yeni hipotez ya da yeni deneydir. Bu yüzden her form, kaydetmeden önce bunu söyler. Her adımı kurucu dokunuşla yapar; ajan yazmaz (K7).

| Adım | Alanlar ve sınırlar | Depo | Kaynak |
|---|---|---|---|
| Hipotez | Tür (beş seçenek), cümle 1–280 | `addHypothesis` | `experiment.dart:12`, `:32-37`, `:109-116` |
| Deney | Yöntem 1–280, ölçüt 1–120, birim 1–40, yön, başarı eşiği, bırakma eşiği, son gün | `addExperiment` | `experiment.dart:15-21`, `:148-176` |
| Sonuç | Değer, kaynak türü (gerçek, sentetik, bilinmiyor), kaynak 1–500 (gerçekte zorunlu) | `recordResult` | `experiment.dart:24`, `:64-67`, `:193-215` |
| Karar | Karar, gerekçe 1–500; "Devam"da kanıt, "Pivot"ta yeni hipotez (tür ve cümle) | `decide` | `decision.dart:19`, `:64-66`; `experiment_repository.dart:49-63` |

Ekranın uyması gereken davranışlar:

- **Sayı.** Ondalık ayırıcı virgüldür. Nokta reddedilir: "1.000" bin mi, bir mi belli olmaz. Sınır ±10^15'tir (`experiment.dart:27`). Gösterim girilen ondalığı yuvarlamaz.
- **Eşik sırası.** Bırakma eşiği başarı eşiğinden kesin kötü olmalı; eşitlik reddedilir (`experiment.dart:158-162`). Depo bozuk değer ve yanlış sıra için aynı alan hatasını verir; form önce sayıyı çözer, kalan hatayı sıra hatası sayar.
- **Son gün.** Tarih seçiciyle, UTC gün başı olarak yazılır (`evidence_sheet.dart:84-94` kalıbı). İlk seçilebilir gün, yerel bugün ile `utcDay(now)`'dan sonraki olandır (`experiment.dart:163-166`); son seçilebilir gün bir yıl sonrasıdır (seçici sınır ister, kuralda üst sınır yoktur). Süre UTC gününe göre geçer (`experiment.dart:286-291`): Türkiye'de son günün ertesi sabahı 03.00'te.
- **Boş kaynak.** Gerçek olmayan sonuçta kaynak boşsa depoya boş metin değil `null` verilir; boş metin reddedilir (`experiment.dart:202-208`).
- **Ön seçim.** Tür, yön, kaynak türü, karar ve kanıt seçilmemiş gelir. Zorunlu alan eksikken kaydet düğmesi pasiftir.
- **Tek karar.** Deney başına bir karar vardır. "Riskle ilerle" sonuç yokken de verilir (`decision.dart:185`) ve kararı tüketir: sonuç sonradan başarılı çıksa da o deneyde "Devam" verilemez, yeni deney gerekir. Ekran bunu seçenek altında yazar.

Hata ve boş durum:

| Durum | Ne görünür |
|---|---|
| Hipotez yok | Bölümde boş metin (6. bölüm, M2) |
| Hipotezin deneyi yok | "Bu hipotez henüz denenmedi." ve "Deney aç" |
| Yükleniyor | Kanıt bölümündeki gösterge (`evidence_section.dart:127-134`) |
| Okuma hatası | `LoadFailure` ve "Yenile"; kod `experiment-load` |
| Alan hatası (`ValidationError`) | Metin alanın altında; girilenler silinmez |
| Fikir artık GO değil (`HypothesisStateError`) | `StaleNotice`. Bugünkü eşleme bunu tanımaz ve beklenmeyen hata sayar (`action_error.dart:54-61`); dilim 1 ekler |
| Sonuç ya da karar zaten yazılmış (`ExperimentStateError`) | "Bu deneyin sonucu zaten yazılmış." / "Bu deneyin kararı zaten verilmiş."; ekran güncel kaydı gösterir |
| Karar kuralı izin vermedi (`DecisionGateError`) | "Bu karar şu an verilemiyor." Yazılanlar kalır, seçenekler yeniden hesaplanır |
| Kayıt yok (`NotFoundError`) | Bugünkü kural: `/fikirler`'e dönülür |

## 2. Yer

- **Bölüm:** "Deney" kartı, fikir detayında "Kanıt"ın hemen altında, "Geçmiş"in üstündedir (`idea_detail_screen.dart:160`, `:170-173`). Yalnız `go` durumundaki fikirde görünür; depo başka durumda yazdırmaz (`drift_experiment_repository.dart:336-347`). Gerekçe: deney kanıta dayanır ve "Projeye dönüştür" aynı ekrandadır.
- **Bölümün içi:** hipotezler yeniden eskiye; altında deneyleri yeniden eskiye. Deney satırı: durum etiketi, ölçüt, son gün. Başlığın yanında "Hipotez ekle", her hipotezin altında "Deney aç". İkisi alt sayfa açar.
- **Ayrı ekran 1, "Deney":** `/fikir/:id/deney/:hipotezId/:deneyId`. Gerekçe: yöntem, eşikler, sonuç ve karar satıra sığmaz. Yolda hipotez kimliği vardır, çünkü depo deneyleri hipoteze göre okur (`experiment_repository.dart:16`); böylece yeni okuma yöntemi gerekmez. Sonuç alt sayfayla yazılır.
- **Ayrı ekran 2, "Deney kararı":** aynı yolun altında `/karar`. Gerekçe: karar, gerekçe ve kanıt listesi alt sayfaya sığmaz; fikir kararı da ayrı ekrandır (`mobile/lib/app/router.dart:107-111`).
- **"Deney" ekranının alt çubuğu:** sonuç ve karar yoksa "Karar ver" (ikincil) ve "Sonucu yaz" (birincil); sonuç var, karar yoksa yalnız "Karar ver"; "Riskle ilerle" verilmiş ve sonuç yoksa yalnız "Sonucu yaz"; öteki hâllerde çubuk yok.

Deney etiketi, yukarıdan aşağı ilk uyan. Durum `experimentState` ve `resultOutcome` ile okunur, yeniden yazılmaz:

| Hâl | Etiket (ton) |
|---|---|
| Karar var | "Devam" (`go`), "Pivot" (`neutral`), "Bırak" (`noGo`), "Riskle ilerle" (`hold`) |
| Eşik karşılandı, sonuç gerçek | "Başarılı" (`go`) |
| Eşik karşılandı, sonuç gerçek değil | "Başarılı, gerçek değil" ya da "Başarılı, kaynağı bilinmiyor" (`neutral`; yeşil yanıltır) |
| Bırakma eşiğine değdi | "Başarısız" (`noGo`) |
| Arada | "Belirsiz" (`hold`) |
| Sonuç yok, süre geçti | "Süresi geçti" (`hold`) |
| Sonuç yok, süre var | "Sürüyor" (`research`) |

## 3. "Projeye dönüştür"den önce uyarı

**Biçim:** alt çubukta, düğmenin üstünde tek `InfoRow` (`info_row.dart:8`). Ek dokunuş ve onay sayfası yoktur. **Düğme her hâlde etkindir**; uyarı yüklenirken yer tutmaz, yüklenemezse tek cümle yazar.

**Hangi sonuç:** her deney ve deneyi olmayan her hipotez bir kayıttır. Kayıtlar aşağıdaki sırayla dizilir, eşitlikte yeni olan öndedir (`createdAt`, sonra kimlik). Yalnız en üstteki kayıt yazılır; başka kayıt varsa sonuna "Deney bölümünde <n> kayıt daha var." eklenir. Tam liste Deney bölümündedir. En kötü haber önde durduğu için başarılı bir deney başarısızı gizleyemez.

| Sıra | Kayıt | Cümle | Ton |
|---|---|---|---|
| 1 | Karar "Bırak" | "Bu deneyde bırakma kararı verdin: “<hipotez>”." | `noGo` |
| 2 | Başarısız, karar yok | "Deney başarısız: “<hipotez>”." | `noGo` |
| 3 | Belirsiz, karar yok | "Deneyin sonucu belirsiz: “<hipotez>”." | `hold` |
| 4 | Süresi geçti, karar yok | "Deneyin süresi geçti, sonucu yazılmadı: “<hipotez>”." | `hold` |
| 5 | Eşik karşılandı ama sonuç gerçek değil ya da kaynağı bilinmiyor, karar yok | "Deney eşiği geçti ama sonucun gerçek olduğu yazılmadı: “<hipotez>”." | `hold` |
| 6 | Karar "Riskle ilerle" | "Riskle ilerleme kararı verdin; hipotez doğrulanmadı: “<hipotez>”." Sonuç başarısızsa sonuna "Sonuç başarısız." | `hold` |
| 7 | Hipotez var, deneyi yok | "Bu hipotez henüz denenmedi: “<hipotez>”." | `hold` |
| 8 | Sürüyor | "Deney sürüyor, son gün <tarih>: “<hipotez>”." | `research` |
| 9 | Gerçek ve başarılı, karar yok | "Deney başarılı, kararını bekliyor: “<hipotez>”." | `research` |
| 10 | Karar "Pivot" | "Pivot kararı verdin: “<hipotez>”." | `neutral` |
| 11 | Karar "Devam" | "Deney hipotezi destekledi, devam kararı verdin: “<hipotez>”." | `go` |
| — | Hiç hipotez yok | "Bu fikir için deney yapılmadı." | `hold` |
| — | Okunamadı | "Deneyler yüklenemedi; sonucu görmeden ilerliyorsun." | `hold` |

Hipotez 60 karaktere kırpılır (`clipText`, `mobile/lib/domain/ideas/project_seed.dart:90`). "Pivot" altta durur, çünkü açtığı yeni hipotez denenmediyse 7. sıradan zaten görünür.

**Proje açılmışsa** düğme "Projeye git"tir (`idea_detail_screen.dart:308-321`) ve uyarı **görünmez**: uyarının önleyeceği karar verilmiştir. Deney bölümü ve etiketleri kalır, yeni deney yazılabilir. Köprü listesi okunamıyorsa düğme "Projeye dönüştür" kaldığı için (`:306-311`) uyarı da kalır.

## 4. Deney kararı ekranı

Üstte hipotez, ölçüt, eşikler ve sonuç; altta dört seçenek, gerekçe ve seçime göre ek alan. Seçeneğin açık olup olmadığını yalnız `allowedDecisions` söyler (`decision.dart:167-187`). Kapalı seçenek görünür ama pasiftir (fikir kararındaki pasif "Go" gibi, `mobile/lib/presentation/ideas/widgets/verdict_selector.dart:29`) ve nedeni altında yazar. **Gerekçeyle aşılmaz**; kural sayfası açılmaz.

| Seçenek | Açıklama | Kapalıyken neden |
|---|---|---|
| Devam (`go`) | "Gerçek sonuç eşiği geçti ve kanıtla destekleniyor." | İlk uyan: "Önce sonucu yaz." · "Sonuç başarı eşiğini karşılamıyor." · "Sonuç gerçek olarak işaretlenmemiş." · "Uygun kanıt yok." |
| Pivot (`pivot`) | "Bu hipotezi bırakıp yenisini yaz." | "Önce sonucu yaz." |
| Bırak (`stop`) | "Bu hipotezin peşini bırak. Fikir Go'da kalır." | "Sonuç yazılınca ya da son gün geçince açılır." |
| Riskle ilerle (`riskProceed`) | "Doğrulanmadan ilerle. Doğrulanmış sayılmaz; bu deneyde sonradan Devam seçilemez." | — |

Neden metni yalnız açıklamadır; seçimi açmaz. Saat deneyin kaydından geriyse kural hiçbir karara izin vermez (`decision.dart:169`): dördü de pasiftir ve "Telefonun saati deneyin kaydından geri. Saati düzelt." yazar. Sonucu olmayan deneyde "Devam" ve "Pivot" pasiftir; kaydet düğmesi onlarla çalışmaz ve depo da reddeder (`drift_experiment_repository.dart:287-289`).

**Kanıt seçimi ("Devam"):**

- Fikrin kanıtları `ideaEvidenceProvider`'dan gelir. Her kanıt için `allowedDecisions` o kanıtla çağrılır; sonuçta `go` varsa kanıt listelenir. Şart (elle girilmiş, destekleyen, en az orta güçte, gözlem anı geçmiş; `decision.dart:147-156`) ekranda yeniden yazılmaz.
- Kural sahip kimliği ister, ama `Evidence` ve `Experiment` onu taşımaz. Ekran iki tarafa aynı sabiti verir; depo okumaları zaten sahibe göre süzülür ve asıl denetim yazarken depodadır (`drift_experiment_repository.dart:263-289`).
- Sıra: güçlü, sonra orta; eşitlikte yeni gözlem önde. Satır kanıt bölümündeki satırdır (`evidence_section.dart:182`). Tek seçim yapılır; tek kanıt olsa da kurucu seçer.
- Sonuç uygun ama kanıt yoksa "Devam" pasiftir. Altında "Devam için elle girilmiş, destekleyen, en az orta güçte bir kanıt gerekir. Dosyadan aktarılan kanıt sayılmaz." yazar ve "Kanıt ekle" kanıt sayfasını açar (`evidence_sheet.dart:20`). Kaydedince liste kendiliğinden yenilenir.
- Bilinen kısıt: kanıt günü UTC gece yarısı yazılır (`evidence_sheet.dart:61-63`). Türkiye'de 00.00–03.00 arasında bugünün tarihiyle eklenen kanıt 03.00'e kadar listelenmez. Kural değişmediği için ekran "Bugün tarihli kanıt saat 03.00'ten sonra seçilebilir." der; saat, UTC gün başının yerel karşılığıdır.

"Pivot" seçilince yeni hipotezin türü ve cümlesi istenir; karar ve hipotez aynı işlemde yazılır (`drift_experiment_repository.dart:290-329`).

## 5. İki ayrı "go"

| | Fikrin GO'su | Deneyin `go` kararı |
|---|---|---|
| Anlamı | Doğrulamaya aday (`mobile/lib/l10n/app_tr.arb:554`) | Hipotez gerçek sonuç ve kanıtla desteklendi |
| Ekrandaki adı | "Go", "Karar" | "Devam", "Deney kararı" |
| Neyi değiştirir | Fikrin durumunu | Yalnız deney kaydını (`experiment_repository.dart:55`) |

Deney ekranlarında "Go" sözcüğü yalnız fikrin durumunu anlatırken geçer. "Riskle ilerle" hiçbir yerde yeşil değildir, "Devam" sayılmaz ve "doğrulandı" diye yazılmaz. Karar ekranının altındaki sabit not: "Bu karar deney içindir. Fikrin Go kararını değiştirmez ve ticari onay değildir."

## 6. Metinler ve ölçüler

Yukarıdaki tırnaklı metinler tamdır; kalanlar:

| # | Yer | Metin |
|---|---|---|
| M1 | Bölüm | "Deney" · "Hipotez ekle" · "Deney aç" · satır: "<ölçüt> · Son gün <tarih>" |
| M2 | Bölüm, boş | "Henüz hipotez yok. Fikrin tutması için neyin doğru olması gerektiğini yaz." |
| M3 | Hipotez sayfası | "Hipotez ekle" · "Tür": "Hedef müşteri", "Sorun", "Kanal", "Fiyat", "Ödeme isteği" · "Hipotez" (ipucu "Kim, neyi, neden yapacak?") · "Hipotez kaydedilince değişmez." · "Hipotezi kaydet" |
| M4 | Deney sayfası | "Deney aç" · "Yöntem" (ipucu "Nasıl deneyeceksin?") · "Ölçüt" (ipucu "Neyi sayacaksın?") · "Birim" (ipucu "kişi, TL, %") · "Hangisi iyi?": "Yüksek", "Düşük" · "Başarı eşiği" · "Bırakma eşiği" · "Son gün" · "Gün seç" · "Ölçüt, eşikler ve son gün kaydedilince değişmez." · "Deneyi başlat" |
| M5 | Deney ekranı | Başlık "Deney" · "Başarı: en az <n> <birim>" · "Bırakma: en çok <n> <birim>" (düşük iyiyse "en çok" ve "en az" yer değiştirir) · "Sonuç: <n> <birim>" · "Kaynak: <kaynak>" · "Sonucu yaz" · "Karar ver" |
| M6 | Sonuç sayfası | "Sonucu yaz" · "Değer" · "Sonuç nereden?": "Gerçek", "Sentetik", "Bilinmiyor" · "Kaynak" (ipucu "Adres ya da not"; gerçek değilse "Kaynak (isteğe bağlı)") · "Gerçek, senin beyanındır; uygulama doğrulamaz." · "Sonuç bir kez yazılır, değişmez." · "Sonucu kaydet" |
| M7 | Karar ekranı | "Deney kararı" · "Gerekçe" · "Dayandığın kanıt" · "Yeni hipotez" · "Karar bir kez verilir, değişmez." · "Kararı kaydet" |
| M8 | Alan hataları | "<Alan> 1–<sınır> karakter olmalı; denetim karakteri içeremez." · "Geçerli bir sayı yaz; ondalık için virgül kullan, nokta kullanma." · "Bırakma eşiği başarı eşiğinden kötü olmalı." · "Son gün bugünden önce olamaz." · "Gerçek sonuç için kaynak yaz." · "Telefonun saati deneyin kaydından geri. Saati düzelt." |
| M9 | Geçmiş | "Hipotez eklendi: <tür>" · "Deney açıldı" · "Deney sonucu yazıldı: <kaynak türü>" · "Deney kararı: <karar>" |

Ölçüler `docs/flutter/D-EKRANLAR.md` "Ortak ölçüler"dendir; fikir detayındaki kart, komşusu "Kanıt" kartıyla aynı temayı kullanır (`evidence_section.dart:136-143`). Mevcut bileşenler: `StatusTag`, `InfoRow`, `PrimaryButton`, `SecondaryButton`, `LoadFailure`, `StaleNotice`, `IssueActionBar`, `ScreenHeader`. Seçenek kutuları kanıt sayfasındaki özel `_Choices`'tır (`evidence_sheet.dart:306`); dilim 1 onu ortak dosyaya taşır ve beş türlük seçim için alt alta dizilişi ekler. Yeni hareket yoktur. Ekran okuyucu satırı "<etiket>, <ölçüt>, <son gün>" okur; metin 2.0 ölçekte taşmaz.

## 7. Dilimler

Sıralıdır. Hepsi R1 beklenir (`mobile/lib/**`, `mobile/test/**`); `decision.dart` ve `mobile/lib/data/**` R2'dir ve hiçbirine dokunulmaz. Var olan test satırı silinirse ya da altın görsel değişirse R2 olur; ikisi de beklenmez. Üçü de şu üç dosyayı değiştirir: `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_localizations.dart`, `mobile/lib/l10n/app_localizations_tr.dart`. #435 de `event_text.dart`'a yazar; önce o birleşmelidir.

**Boyut (tahmin, ölçülmedi).** Benzer iş olan kanıt bölümü ve sayfası 225 + 367 satırdır; her basit metin üç l10n dosyasında yaklaşık 12 satır ekler. Buna göre dilimler 400'ü aşar. Bölünürse her parça ayrı issue ve PR olur; sıra: **1a** hipotez bölümü ve sayfası, **1b** deney açma sayfası, **1c** "Deney" ekranı; **2a** sonuç, **2b** kanıtsız üç karar, **2c** "Devam" ve kanıt seçimi; **3** uyarı. 2b birleşip 2c gelmeden "Devam" pasif kalır.

### Dilim 1: hipotez ve deney açma

- **Dosyalar:** yeni `mobile/lib/presentation/experiments/experiment_section.dart`, `mobile/lib/presentation/experiments/hypothesis_sheet.dart`, `mobile/lib/presentation/experiments/experiment_sheet.dart`, `mobile/lib/presentation/experiments/experiment_screen.dart`, `mobile/lib/presentation/experiments/experiment_text.dart`; yeni `mobile/lib/presentation/common/choice_boxes.dart`; değişen `mobile/lib/presentation/common/action_error.dart`, `mobile/lib/presentation/evidence/evidence_sheet.dart`, `mobile/lib/presentation/ideas/idea_detail_screen.dart`, `mobile/lib/presentation/ideas/event_text.dart`, `mobile/lib/app/router.dart`; testler `mobile/test/presentation/experiments/experiment_section_test.dart`, `mobile/test/presentation/experiments/experiment_sheet_test.dart` (yeni), `mobile/test/presentation/ideas/event_text_test.dart`, `mobile/test/support/app_harness.dart` (deney deposu bugün bağlı değil, `:69-79`).
- **Kabul:** GO fikirde bölüm görünür; hipotez ve deney kaydedilir, listede ve geçmişte Türkçe çıkar; kanıt sayfasının davranışı değişmez.
- **Test:** boş durum, iki kayıt, etiketler, alan sınırları, virgüllü sayı, çift dokunmada tek kayıt.
- **Negatif test:** havuzdaki, araştırmadaki, no-go ve park fikirde bölüm yok; eşit eşik ve "1.000" reddedilir, kayıt oluşmaz.

### Dilim 2: sonuç ve deney kararı

- **Dosyalar:** yeni `mobile/lib/presentation/experiments/result_sheet.dart`, `mobile/lib/presentation/experiments/experiment_decision_screen.dart`, `mobile/lib/domain/experiments/decision_options.dart` (`allowedDecisions`'ı kanıt başına çağıran saf işlev); değişen `mobile/lib/presentation/experiments/experiment_screen.dart`, `mobile/lib/presentation/experiments/experiment_text.dart`, `mobile/lib/presentation/evidence/evidence_section.dart` (satır ortaklaşır), `mobile/lib/presentation/ideas/event_text.dart`, `mobile/lib/app/router.dart`; testler `mobile/test/presentation/experiments/result_sheet_test.dart`, `mobile/test/presentation/experiments/experiment_decision_screen_test.dart` (yeni), `mobile/test/domain/experiments/decision_options_test.dart` (yeni), `mobile/test/presentation/ideas/event_text_test.dart`.
- **Kabul:** dört karar da yazılır; açık seçenekler `allowedDecisions` ile birebir aynıdır; fikrin durumu değişmez.
- **Test:** `decision_options_test.dart` ortak GO vakalarını (`mobile/test/support/decision_cases.dart`) koşar; kanıt eklenince "Devam" açılır.
- **Negatif test:** sonuçsuz, sentetik, eşik altı ve kanıtsız deneyde "Devam" pasif ve depo çağrısı sıfır; dosyadan gelen, zayıf ve çelişen kanıt listede yok; gerekçe yazmak "Devam"ı açmaz; boş kaynakla sentetik sonuç yazılır.

### Dilim 3: uyarı

- **Dosyalar:** yeni `mobile/lib/domain/experiments/experiment_notice.dart` (3. bölümdeki sıra, saf işlev), `mobile/lib/presentation/experiments/experiment_notice_row.dart`; değişen `mobile/lib/presentation/experiments/experiment_providers.dart` (üç akışı birleştiren sağlayıcı; depo değişmez), `mobile/lib/presentation/ideas/idea_detail_screen.dart`; testler `mobile/test/domain/experiments/experiment_notice_test.dart` (yeni), `mobile/test/presentation/ideas/convert_to_project_test.dart`.
- **Kabul:** 3. bölümdeki her satır doğru cümle ve tonla çıkar; proje açılmışsa uyarı yoktur.
- **Test:** tablo güdümlü on bir sıra ve iki sırasız hâl; başarılı ve başarısız deney birlikteyken başarısız öndedir.
- **Negatif test:** her hâlde, okuma hatasında da, "Projeye dönüştür" etkindir ve yeni proje sayfasını açar.

## 8. Kurucuya sorular

1. Ekran onayı: "Deney" bölümü fikir detayında, ayrıntı ve karar iki ayrı ekranda olsun mu? Öneri: evet.
2. Karar adları "Devam", "Pivot", "Bırak", "Riskle ilerle" olsun mu? Öneri: evet; "Go" yalnız fikrin kararı olarak kalır.
3. Uyarı düğmenin üstünde tek satır mı dursun, dokununca onay mı istesin? Öneri: tek satır; ek dokunuş yok, düğme hep açık.
