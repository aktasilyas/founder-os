# V1 akışı: fırsattan yayın hazırlığına boşluk kaydı

## Durum: 29 Aralık 2026 (`main` `dad1c39`)

Bu bölüm günceldir. Altındaki kayıt 27 Aralık'ta `0eb9091` üzerinde yazıldı ve değiştirilmedi: "yok", "eksik", "taslak" ve "karar bekler" sözleri ile her `dosya:satır` o SHA'nındır. PR'ların `main`'e birleştiği GitHub'dan okundu; bu işte test koşulmadı.

**Kapanan boşluklar**

| # | Boşluk | Birleşen PR |
|---|---|---|
| V1 | Deney ekranı: hipotez, deney, sonuç, karar ve "Projeye dönüştür" önünde uyarı | Tasarım #438. Kod #445, #446, #447, #451, #452, #453, #455, #458, #459, #462, #463, #466, #467, #470, #472, #474, #476, #478, #480. Okuma hatasının hemen görünmesi #481. Uçtan uca test #484 |
| V2 | Yayın hazırlığı kontrol listesi: [`yayin-hazirligi.md`](yayin-hazirligi.md). Yalnız belgedir; hatta yayın aşaması yoktur | #434 (dilim 1) |
| V4 | Proje tohumunda kanıt. Köprü araştırmayı yine baştan yapar | #437 (dilim 2) |
| V8 | Fikrin geçmişinde dosya ve kanıt satırları Türkçe | #439 (dilim 3) |
| V9 | Dersin kaynağı telefonda, "Tüm adımlar"da | #440 (dilim 4) |
| — | Köprü gözetimsiz bayrağıyla başlatılınca açılmaz. Akış boşluğu değildi; `P0.md` N1 açık kalır | #441 (dilim 5) |

5. bölümdeki iki soruyu kurucu yanıtladı ([#433 kaydı](https://github.com/aktasilyas/founder-os/issues/433#issuecomment-8128915969)): deney GO'dan sonra yapılır; başarısız deney fikri düşürmez, uyarır.

**Açık kalanlar**

| # | Eksik |
|---|---|
| V3 | APK telefona elle taşınır |
| V5 | Köprüde kirli klasörde yeniden deneme (B3) ve açılamayan sıradaki iş (B4) |
| V6 | Kurucu dakikası kaydedilmez |
| V10 | Projeler arası toplam harcama yok |
| V11 | K5 uyarısı hiç çıkmaz |
| — | Telefon veritabanı yedeği uygulamaya bağlı değil (3. bölüm; #201) |
| — | Gerçek telefon ve gerçek köprüyle prova: **denenmedi** (#422) |

## Kayıt: 27 Aralık 2026 (`main` `0eb9091`)

İş: #423. Kanıt tabanı: `main` `0eb9091` (tam SHA `0eb90913d5a2c5b311a7ac89d95e517c657a3d92`); aşağıdaki her `dosya:satır` bu SHA'dadır. Belge kod yazmaz, ürün adayı önermez (#400) ve tarih taahhüdü vermez. Bulgular koddan okundu: köprü çalıştırılmadı, test koşulmadı. "Sınayan test" sütunu testin var olduğunu söyler, bu işte koşulduğunu değil.

**Sonuç.** Fikir yakalamadan GO'ya, GO'dan birleşmiş koda giden yol uygulamada vardır. Üç halka eksiktir:

- **Deney:** kuralı, tabloları ve testleri hazırdır, ekranı yoktur. Kurucu deney açamaz ve sonuç yazamaz; yalnız bu halkayı atlayarak ilerleyebilir.
- **Yayın hazırlığı:** hiçbir yerde yoktur; hat "birleşti"de biter.
- **Kurucu dakikası:** hiçbir yerde kaydedilmez.

Deney ekranı iki kurucu kararına ve bir çizime bağlıdır (5. bölüm). Kalan boşluklar için beş dilim sıralandı (4. bölüm): dördünün taslağı var, biri yenidir. Gerçek telefon ve köprüyle bütün akış **denenmedi** (#422).

Dosya adlarının yolları:

- Mobil, `mobile/lib/` altında: `domain/ideas/` → `idea_rules.dart`, `limits.dart`, `project_seed.dart`; `domain/evidence/evidence.dart`; `domain/experiments/` → `decision.dart`, `experiment_repository.dart`; `domain/backup/backup_repository.dart`; `domain/team/usage_summary.dart`; `data/` → `drift_*_repository.dart` (kendi klasöründe), `db/schema.drift`; `presentation/` → `ideas/`, `brief/`, `evidence/`, `experiments/`, `team/`, `team/widgets/`; `app/bootstrap.dart`; metinler `l10n/app_tr.arb`.
- Mobil testler, `mobile/test/` altında aynı ağaçta (`*_test.dart`); uçtan uca fikir testi `app/validation_candidacy_flow_test.dart`.
- Köprü, `bridge/src/FounderOs.Bridge/` altında: `Domain/` → `Job.cs`, `Pipeline.cs`, `Project.cs`, `StageProfile.cs`, `ProtectedPaths.cs`; `Application/` → `JobWorker.cs`, `Verifier.cs`, `PromptBuilder.cs`; `Infrastructure/SqliteJobStore.cs`; `Api/` → `ProjectEndpoints.cs`, `JobEndpoints.cs`, `Contracts.cs`. Testler `bridge/tests/FounderOs.Bridge.Tests/` altında aynı ağaçta. Roller `bridge/roles/`.

## 1. Halka tablosu

| # | Halka | Bugün ne çalışır | Ekran | Kod | Sınayan test | Eksik olan |
|---|---|---|---|---|---|---|
| H1 | Fikir yakalama | Başlık, açıklama ve önemle havuza yazılır. Araştırmaya alırken K1 (tek araştırma) ve K4 (24 saat) denetlenir, gerekçeyle aşılır | Yakalama sayfası `capture_sheet.dart:77-96`; "Araştırmaya al" `idea_detail_screen.dart:274-279` | `drift_idea_repository.dart:91-121`, `:139-174`; `idea_rules.dart:57-90` | `capture_sheet_test.dart:33`, `idea_detail_screen_test.dart:96`, `idea_repository_test.dart:80`, `:90` | Fırsatı uygulama bulmaz, kurucu yazar. K5 hiç tetiklenmez: etkin proje listesi boş geçilir `drift_idea_repository.dart:155-156` |
| H2 | Araştırma istemi ve dosyanın içeri alınması | İstem panoya kopyalanır ve paylaşılır; dosya panodan, dosyadan ya da Android paylaşımından alınır, doğrulanır; kurucu kabul eder ya da gerekçeyle reddeder | "Ajana ver" ve "İçe aktar" `brief_card.dart:128-149`; "Kabul et", "Reddet" `brief_actions.dart:117-141` | `import_flow.dart:71-114`, `:156-191`; `drift_brief_repository.dart:103-197` | `brief_card_test.dart:87`, `import_sheet_test.dart:84`, `:235`, `share_listener_test.dart:34`, `brief_summary_card_test.dart:133` | Araştırma başka uygulamada, elle koşar; gidiş ve dönüşü kurucu taşır (tasarım gereği, `docs/flutter/KAPSAM.md` 5 ve 9.1) |
| H3 | Kaynak ve kanıt gücü | Yön, güç, kaynak ve gözlem günüyle kanıt; tekrar engeli; puan; havuz puana göre sıralanır. Karar olayı kanıt özetini taşır | Kanıt bölümü `evidence_section.dart:86-125`, "Dosyadan aktar" `:99-107`, "Kanıt ekle" `:157-170` | `evidence.dart:246-284`; `drift_evidence_repository.dart:90-167`; `drift_idea_repository.dart:266-274` | `evidence_section_test.dart:200`, `import_and_shortlist_test.dart:131`, `:212`, `validation_candidacy_flow_test.dart:114` | Dosyadan yalnız destekleyen kanıt gelir `evidence.dart:358`, `:381`; çelişeni kurucu elle yazar. Dosya ve kanıt olayları geçmişte kod adıyla görünür `event_text.dart:40-41` |
| H4 | Deney ve devam, pivot, bırak kararı | Yalnız veri katmanı: hipotez, eşikli deney, tek sonuç, tek karar; kurallar ayrıca veritabanı tetikleyicilerinde | **Ekran yok**; hazır sağlayıcıları kullanan ekran da yok `experiment_providers.dart:15-34` | `decision.dart:167-187`; `drift_experiment_repository.dart:62-330`; `schema.drift:139-384` | `experiment_repository_test.dart:131`, `:296`, `decision_repository_test.dart:150`, `:179`, `:209`, `decision_test.dart:163` | Ekran ve kural (5. bölüm). Deney yalnız GO'daki fikre açılır `drift_experiment_repository.dart:336-347`; karar fikrin durumunu değiştirmez `experiment_repository.dart:55` |
| H5 | GO ve proje tohumu | GO, kabul edilmiş dosya ve en az bir destekleyen kanıt ister, ikisi gerekçeyle aşılır. "Projeye dönüştür" yeni proje sayfasını doldurur, kurucu gönderir | Karar ekranı `decision_screen.dart:98-169`; "Projeye dönüştür" `idea_detail_screen.dart:321-327`, `:334-362` | `idea_rules.dart:95-102`; `project_seed.dart:19-39`; `ProjectEndpoints.cs:75-93` | `validation_candidacy_flow_test.dart:114`, `:203`, `convert_to_project_test.dart:85`, `:108`, `project_seed_test.dart:49` | Tohum kanıt ve kaynak taşımaz (#428); köprünün ilk işi yine araştırmadır ve yalnız proje metnini alır `SqliteJobStore.cs:98`, `PromptBuilder.cs:35-38`. GO'dan çıkış geçişi yok `idea_rules.dart:118-131` |
| H6 | Şirket süreci | Araştırmadan birleştirmeye bütün aşamalar; satır satır kayıt [`f1-uctan-uca.md`](f1-uctan-uca.md) 1. ve 2. bölümdedir. B1, B2, B5, U3, U4 ve U7 kapandı (#402, #403, #404, #416, #417, #420) | Proje ekranı ve ötekiler: aynı kaydın "Telefondaki ekran" sütunu | `Job.cs:5`; `Pipeline.cs:56-61`; `Project.cs:26-51` | `JobWorkerFeatureLoopTests.cs:96`, `:557`, `:967`, `:1061` | B3: kirli klasörde yeniden deneme reddedilir `JobEndpoints.cs:147-150`. B4: sıradaki iş açılamazsa hata yalnız günlüğe yazılır `JobWorker.cs:771-780`. Gerçek telefon ve köprü: **denenmedi** (#422) |
| H7 | Teslim çıktısı | Birleşmiş kod, belgeler, sonuç kartı; testleri koşulmadan birleşen iş sayısı yazar. Doğrulama hata ayıklama APK'sı derler | Sonuç kartı `result_card.dart:38-44` | `Verifier.cs:87-93`; `app_tr.arb:1997` | `project_detail_screen_test.dart:1766`, `VerifierTests.cs:29` | APK bilgisayarda kalır; telefona taşıyan uç kodda yok. Üretilen uygulamanın çalıştığını gösteren kanıt yok: ölçülmedi |
| H8 | Yayın hazırlığı | Yalnız yasaklar: `pub publish` reddi, anahtar dosyası koruması, ajana mağaza yüklemesi yasağı | Ekran yok | `StageProfile.cs:27-28`; `ProtectedPaths.cs:19`; `degismez-kurallar.md:8` | `StageProfilesTests.cs:77`, `ProtectedPathsTests.cs:12` | Liste, aşama, imzalı derleme ve sürüm denetimi yok; aşama listesi `Merge` ile biter `Job.cs:5` (#427) |
| H9 | Maliyet ve kurucu dakikası | Her işin modeli, belirteci, dolar karşılığı ve süresi saklanır, düşen koşular dahil; proje başına toplam gösterilir | "Harcama" `usage_screen.dart:97-153`; menüden `project_detail_screen.dart:341-349` | `Contracts.cs:66-84`; `JobWorker.cs:270`, `:286`; `usage_summary.dart:151` | `JobWorkerTests.cs:1106`, `:1149`, `ProjectEndpointsTests.cs:1344`, `usage_screen_test.dart:99` | Projeler arası toplam yok; proje listesi kullanım taşımaz `Contracts.cs:92-94`. Köprü dışındaki fikir araştırmasının (H2) maliyeti kaydedilmez. Kurucu dakikası kodda yok |

## 2. Eksiklerin etkisi

Etkisi büyük olan önce:

| # | Eksik | Halka | Etki | Ele alındığı yer |
|---|---|---|---|---|
| V1 | Deney açılamaz, sonucu ve kararı yazılamaz. Halka atlanırsa GO'dan projeye doğrudan geçilir: "Projeye dönüştür" deney kararına bakmaz `idea_detail_screen.dart:301-327` | H4 | **Akış durur** (halkanın kendisi yapılamaz) | 5. bölüm, karar bekler |
| V2 | "Birleşti"den sonra ürünün yayına hazır olup olmadığını söyleyen bir yer yok | H8 | **Akış durur** | Dilim 1 (#427) |
| V3 | Biten uygulamayı telefonda görmek için APK bilgisayardan elle taşınır | H7 | **Elle iş gerekir** | 6. bölüm, Yerel Kapı |
| V4 | Kurucunun onayladığı kanıt projeye geçmez; köprü araştırmayı baştan yapar | H5 | **Elle iş gerekir** | Dilim 2 (#428) |
| V5 | Köprüde kirli klasör (B3) ve açılmayan sıradaki iş (B4) | H6 | **Elle iş gerekir** (sıklığı ölçülmedi) | 6. bölüm; #422'de gözlenir |
| V6 | Kurucu dakikası kaydedilmez; ölçülmek istenirse elle tutulur | H9 | **Elle iş gerekir** | 6. bölüm |
| V7 | Araştırmanın gidiş ve dönüşü, kabulden sonra ayrıca "Dosyadan aktar", çelişen kanıtın elle yazılması | H2, H3 | **Elle iş gerekir** | Boşluk sayılmadı: karar ve kabul kurucunun dokunuşudur (K7) |
| V8 | Fikrin geçmişinde dosya ve kanıt satırları `brief.accepted` gibi kod adıyla görünür | H3 | **Yalnız görünmez** | Dilim 3 (yeni) |
| V9 | Dersin hangi projeden geldiği telefonda yok | H6 | **Yalnız görünmez** | Dilim 4 (#426) |
| V10 | Projeler arası toplam harcama yok | H9 | **Yalnız görünmez** | 6. bölüm, çizim ister |
| V11 | K5 uyarısı hiç çıkmaz | H1 | **Yalnız görünmez** | 3. bölüm |

## 3. Bağlı olmayan parçalar

Kodda olup akışa bağlanmamış parçalar:

| Parça | Nerede | Neden bağlı değil |
|---|---|---|
| Hipotez, deney ve deney kararı deposu | Bağlanır `bootstrap.dart:47-51`, `:60`; üç sağlayıcı `experiment_providers.dart:15-34` | Sağlayıcıları kullanan ekran yok; uygulamada yazma çağrısı yapan yer de yok |
| Telefon veritabanı yedeği | `backup_repository.dart:29-37`; gerçeklemesi `drift_backup_repository.dart:35` | `bootstrap.dart` onu kurmaz, Ayarlar'da eylem yok. Telefon kaybolursa fikir, kanıt ve karar kaydı kaybolur. Dilim olmadı: dosya paylaşımı `AgentBridge`'de yok (yalnız metin `agent_bridge.dart:70`) ve geri yükleme gerçek cihaz provası ister |
| K5 kuralı (7 gündür kanıt yok) | Kural `idea_rules.dart:76-87`; metin `app_tr.arb:355`, `:418` | Etkin proje listesi boş geçilir `drift_idea_repository.dart:155-156`. Köprünün proje özetinde "kanıtla kapanan adım" alanı yok `Contracts.cs:92-94`; önce tanım gerekir |
| `canActivateProject` (K2) | `idea_rules.dart:105-116` | Çağıran yok. Sınırı köprü uygular `ProjectEndpoints.cs:162-175`; boşluk değildir |
| Park edilen fikrin yeniden bakma tarihi | Yazılır `drift_idea_repository.dart:261`; gösterilir `decided_ideas_screen.dart:224-227` | Günü gelince hatırlatan ya da öne çıkaran kod yok |

## 4. Dilimler

Sıralıdır; her biri tek başına birleşebilir. Hiçbiri yeni tablo, paket, servis, ücretli API ya da komut izni istemez. Taslağı olan dördünün tarifi kendi issue'sundadır, burada yinelenmez. Sınıflar `.github/kapi/yollar.yml`'den okundu.

| Sıra | Dilim | Sınıf | Neden bu sırada |
|---|---|---|---|
| 1 | #427 yayın hazırlığı kontrol listesi | R0 (`docs/**`) | V2; akışın sonunu tanımlayan tek iş, koda bağlı değil |
| 2 | #428 tohumda kanıt | R1 (`mobile/lib/**`, `mobile/test/**`) | V4; onaylanan kanıt projeye geçer. Köprünün araştırmayı yinelemesi sürer |
| 3 | Fikrin geçmişinde dosya ve kanıt satırları (yeni, aşağıda) | R1 | V8; küçük, köprüye bağlı değil |
| 4 | #426 dersin kaynağı | R2 (`bridge/src/**`) | V9 |
| 5 | #425 gözetimsiz yerel başlatma reddi | Yolları R2; P0 işi olduğu için R3'tür, `risk:r3` etiketi gerekir | Güvenlik işidir, akıştaki bir boşluğu kapatmaz; gövdesindeki tanım kararı beklenir |

### Dilim 3: fikrin geçmişinde dosya ve kanıt satırları (R1; V8)

- **Amaç:** fikir detayındaki "Geçmiş", araştırma dosyası ve kanıt olaylarını Türkçe cümleyle yazar. Bugün beş tür kod adıyla görünür: `brief.submitted`, `brief.accepted`, `brief.rejected` (`drift_brief_repository.dart:142`, `:154`, `:164`), `idea_evidence.added`, `idea_evidence.imported` (`drift_evidence_repository.dart:119`, `:160`).
- **İzinli dosyalar:** `mobile/lib/presentation/ideas/event_text.dart`, `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_localizations.dart`, `mobile/lib/l10n/app_localizations_tr.dart`, `mobile/test/presentation/ideas/event_text_test.dart`.
- **Sınıf:** R1 (`mobile/lib/**`, `mobile/test/**`). Var olan test satırı silinirse ya da altın görsel değişirse R2 olur; ikisi de beklenmez.
- **Kabul ölçütü:** beş tür Türkçe satır verir; ret satırı gerekçeyi, aktarım satırı eklenen ve atlanan sayısını, elle ekleme satırı yönü yazar. Olay kaydı, veritabanı ve ekran düzeni değişmez.
- **Test:** `event_text_test.dart` tablosuna beş tür eklenir.
- **Negatif test:** bilinmeyen tür bugünkü gibi kendi adını döndürür (`event_text_test.dart:43` aynen kalır); yönü tanınmayan ya da sayısı eksik olan bozuk kayıt hata atmaz, tür adını döndürür; gerekçesi olmayan ret satırı "null" yazmaz.

Deney olayları (`hypothesis.added`, `experiment.*`) bu dilime girmez: ekran olmadan oluşmazlar, metinleri deney işiyle gelir.

## 5. Karar bekleyen: deney ekranı

Bu iş dilim sayılmaz. İki ürün kuralı kurucunundur; belge seçmez. Ekran da çizilmemiştir: `docs/flutter/D-EKRANLAR.md`'de deney çerçevesi yok, çizilmemiş ekrana kod yazılmaz (`docs/flutter/KAPSAM.md` 0, S1).

**Soru 1: deney GO'dan önce mi, sonra mı?**

| Seçenek | Etki |
|---|---|
| Sonra (kodun bugünkü kuralı) | Veri katmanı ve tetikleyiciler değişmez; ekran yeter. Fikir GO'su "doğrulamaya aday" anlamında kalır. Proje, deney bitmeden açılabilir; istenmiyorsa "Projeye dönüştür" ayrıca deney kararına bağlanmalıdır |
| Önce | GO deney sonucuna dayanabilir. Depodaki GO şartı (`drift_experiment_repository.dart:336-347`), karar kuralı (`decision.dart:177`) ve veritabanı tetikleyicisi (`schema.drift:360`) değişir; şema geçişi gerekir, R2'dir. Fikir deney boyunca araştırmada kalırsa tek araştırma yerini (K1, `limits.dart:3`) doldurur |

**Soru 2: başarısız deney fikri düşürsün mü?**

| Seçenek | Etki |
|---|---|
| Düşürmez (kodun bugünkü kuralı) | "Bırak" kararı yalnız deneyde durur; fikir GO'da kalır ve projeye dönüştürülebilir. Kurucu isterse de fikri GO'dan çıkaramaz: geçiş tanımlı değil (`idea_rules.dart:118-131`) |
| Düşürür | "Bırak" fikri no-go yapar. GO'dan yeni geçiş gerekir (`idea_rules.dart`, R2) ve açılmış proje varsa ona ne olacağı ayrıca belirlenmelidir |
| Düşürmez, uyarır | Fikir GO'da kalır; "Projeye dönüştür" önünde deneyin sonucu gösterilir. Kural değişmez, ekran işi büyür |

İki yanıt ve çizim gelmeden gövde yazılamaz.

## 6. Dışarıda kalan

- **APK'yı telefona taşımak (V3).** Ajanın yazdığı kodun çalıştırılması Yerel Kapı'ya ve `docs/yonetim/P0.md` N1 ile yerel F0-2b maddelerine bağlıdır.
- **B3 (V5).** Düzeltmesi köprünün kurucu klasöründe dosya silmesini ya da saklamasını gerektirir; `P0.md` B4 maddesine dokunur. B4 boşluğunun (kayıttaki ad; P0 maddesi değil) gerçekte çıktığı ölçülmedi, önce #422.
- **Kurucu dakikası (V6).** Uygulamada kayıt yeni tablo ya da alan ister. O güne dek değer "ölçülmedi" yazılır.
- **Projeler arası harcama toplamı (V10).** Çizilmiş yeri yok: "Harcama" proje içi ekrandır (`docs/flutter/D-EKRANLAR.md:250`).
- **Fırsatı kendiliğinden bulma.** F2 başlamadı (`docs/teknik/ROADMAP.md`); yeni ajan işi ve kaynak izni ister.
- **Flutter uygulaması dışındaki ürün.** Flutter paketinde APK adımı koşulsuzdur (U1, açık) ve başka teknolojide doğrulama koşmaz (U2). Hangisinin gerektiğini ürün GO kararı (#400) belirler; kayıt [`urun-hatti-bosluklari.md`](urun-hatti-bosluklari.md) 4. ve 6. bölümdedir.
- **Gerçek yayın, mağaza hesabı, imza anahtarı, satış.** Ayrı kurucu kararıdır (`docs/yonetim/ISLETIM.md` 5.6 ve 5.7).
