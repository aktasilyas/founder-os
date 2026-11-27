# SPRINT-1 / S2: not sayfası (Düzelt, Düzeltme iste, İstek ekle), D17 harcama, D3 kusurları

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Kurucu telefondan yön verebilir: kapıda "Düzelt" ile notla yeniden yazdırır, birleşmiş işe düzeltme ister, yol haritasına istek ekler ve projenin harcamasını görür. Bu paket ve S4 bitince K5 şirket süreci telefondan uçtan uca kullanılabilir (S5 kabul koşusu).

**Architecture:** Değişiklik `mobile/` içindedir. Köprü tarafı hazırdır ve bu pakette değişmez: `revise` ve `addRequest` geçitte var (S1), `usage` ve `features` çözülüyor. Not sayfası tek bileşendir ve üç yerde kullanılır; gönderimi kendisi yürütür (düğme istek sürerken kapalıdır, hata sayfada görünür, başarıda kapanır). Harcama ekranı yalnız `GET /api/projects/{id}` yanıtından türetilir; türetme saf alan kodundadır (`lib/domain/team`).

**Tech Stack:** Flutter (mevcut sürüm), Riverpod, go_router, mevcut test düzeni. Yeni paket yok.

**Spec:** Ekranlar: `docs/flutter/D-EKRANLAR.md` "K5b ekleri" ("Kapılarda eylem çubuğu", "D13", "D14-D15 not sayfası", "D17 harcama"; K-025 ile onaylı), görüntüler `docs/flutter/ekranlar/d/D14-duzelt-not-sayfasi.png`, `D15-duzeltme-iste.png`, `D17-harcama.png`, `D13-yol-haritasi.png`. Sözleşme: `bridge/README.md` ("Düzelt", `POST …/requests`, `POST /api/jobs/{id}/decision`, `usage`; salt okunur). Kurallar: `docs/flutter/KURALLAR.md`. Açık konular: A38 madde 1 ve 2. Önceki paket: S1 raporu `docs/superpowers/reports/2026-11-27-sprint-1-s1-k5-mobil-rapor.md`.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü geçerlidir. Rapor: `docs/superpowers/reports/2026-11-28-sprint-1-s2-not-sayfasi-harcama-rapor.md`; her görevden sonra güncelle, commit et, dala push et, issue'ya tek satır yaz. Rapora Tailscale adresi, kullanıcı klasörü yolu ve belirteç yazılmaz (`<gizlendi>`).
- Bir görev `mobile/` içinde şu üçü yeşilken biter: `dart format --set-exit-if-changed lib test`, `flutter analyze` (uyarı dahil sıfır bulgu), `flutter test`. Sözleşmesi değişen mevcut testler güncellenir ve rapora yazılır; test silinmez.
- **İzinli dosyalar** (yalnız bunlara yazılır):
  - `mobile/lib/domain/team/**`
  - `mobile/lib/data/team/http_team_gateway.dart`; `sse_parser.dart` yalnız Görev 6'da neden oradaysa
  - `mobile/lib/presentation/team/**`, **`team_providers.dart` hariç** (S4'ün)
  - `mobile/lib/app/router.dart`
  - `mobile/lib/l10n/app_tr.arb` ve üretilen `mobile/lib/l10n/app_localizations*.dart` (bu sprintte yalnız S2 yazar)
  - `mobile/test/**`, **şunlar hariç:** `test/presentation/today/**`, `test/goldens/D1*.png`, `test/goldens/failures/**` (üçü S4'ün)
  - rapor dosyası
- **Dokunulmaz:** `mobile/lib/presentation/today/**`, `mobile/lib/presentation/common/**` ve `theme/**` (olduğu gibi kullanılır), `mobile/lib/data/db/**`, `mobile/pubspec.yaml` ve `pubspec.lock`, `mobile/.gitignore`, `bridge/`, `src/`, `docs/` (rapor dışında). İzinli listenin dışına çıkmak gerekirse dur: raporu "takıldı" yap, issue'ya `[Uygulayan] CHALLENGE` yaz.
- **S4 aynı anda çalışır** (`today/**`, `team_providers.dart`, `bridge/tests/**`). İki paketin yazma kapsamı ayrıktır; S4 `app_tr.arb`'ye ve `screens_golden_test.dart`'a yazmaz. Golden'ları topluca yeniden üretme: yalnız değişmesini beklediğin görüntüleri güncelle ve `git status` ile `D1*.png` dosyalarının değişmediğini denetle.
- Köprü bu pakette çalıştırılmaz. Sözleşme örnekleri `bridge/README.md` ve köprü testlerinden türetilen JSON fikstürleridir. Telefonda kabul S5'tedir (kurucu).
- Karar, düzeltme ve istek yalnız kullanıcı dokunuşuyla gider; hiçbiri kendiliğinden yinelenmez. Sınır aşma (`overrideReason`) gerekçe ister. Kullanıcıya dönen metinler Türkçe ve `app_tr.arb` içindedir; köprünün `error` metni olduğu gibi gösterilir.
- Erişilebilirlik: dokunma alanı en az 48 dp, metin ölçeği 2.0'da taşma yok, 320 dp genişlikte taşma yok, klavye açıkken gönder düğmesi görünür.

## Review Focus

1. **Tek gönderim:** not sayfasında düğme istek sürerken kapalıdır; çift dokunuş tek istek üretir. "Çıkar", "Düzelt" ve istek için ekrandaki eylemler, yeniden okuma bitene dek kapalı kalır (S1 incelemesinin bulgusu). Test: Görev 1 ve 2.
2. **`201` sonrası çözümleme hatası:** `addRequest` `201` aldıysa gövde çözülemese de istek başarılı sayılır; kullanıcıya "yeniden dene" önerilmez, liste yeniden okunur. Test: Görev 2.
3. **Hata metni:** `400`/`409` gövdesinde `error` varsa aynen; yoksa çıplak durum kodu değil genel hata metni. Test: Görev 2.
4. **K4 uyumu:** maddesiz eski birleştirme kapısında "Düzelt" yoktur (köprü `409 "Bu kapıda düzeltme istenemez."` verir) ve eski iki düğmeli çubuk kalır; `usage` yokken "Harcama" menüde yoktur. Test: Görev 3 ve 5.
5. **Aktif proje sınırı:** birleşmiş projeye istek `409 activeProjects` dönerse gerekçe sorulur ve yalnız o dokunuştan sonra `overrideReason` ile bir kez gönderilir (`new_project_sheet.dart`'taki davranışın aynısı). Test: Görev 4.
6. **Kapsam:** fark yalnız izinli dosyalarda; `today/**`, `team_providers.dart`, `D1*.png`, `pubspec.*`, `lib/data/db/**` değişmemiş. Test: `git diff --stat origin/main...HEAD`.

---

### Task 1: Not sayfası bileşeni (D14–D15)

**Files:** yeni `lib/presentation/team/widgets/note_sheet.dart`; `app_tr.arb`; test `test/presentation/team/widgets/note_sheet_test.dart`.

Tek bileşen, parametreli: başlık, açıklama, alan etiketi, ipucu satırı (avatar + metin), düğme metni ve `Future<String?> Function(String note) onSubmit` (dönen metin hata iletisidir; `null` başarıdır).

- Not alanı en az 4 satır, en çok 500 karakter (fazlası yazılamaz); sağ altında `"<n>/500"`.
- Düğme, kırpılmış not boşken ve istek sürerken kapalıdır. Başarıda sayfa kapanır ve `true` döner; hatada açık kalır, not korunur, hata metni düğmenin üstünde görünür.
- Sayfa klavyenin üstünde kalır; içerik sığmazsa kayar. Ölçüler ve tipografi D14 görüntüsünden.

- [ ] **Step 1: Başarısız testler:** boş ve yalnız boşluk notta düğme kapalı; sayaç; 500 sınırı; çift dokunuşta `onSubmit` bir kez; hatada sayfa açık, not yerinde, ileti görünür; başarıda kapanır; metin ölçeği 2.0 ve 320 dp'de taşma yok.
- [ ] **Step 2:** Kırmızı. **Step 3:** Yaz. **Step 4:** Yeşil (üç denetim).
- [ ] **Step 5:** Commit `feat(mobile): note sheet component`, rapor, push.

### Task 2: Eylemler ve hata eşlemesi

**Files:** `lib/presentation/team/project_detail_notifier.dart`, `failure_text.dart`, `lib/data/team/http_team_gateway.dart`, gerekirse `lib/domain/team/team_gateway.dart`; testler `test/presentation/team/project_detail_notifier_test.dart`, `test/data/team/http_team_gateway_test.dart`, `test/support/fake_team.dart`.

- Bildirimciye `revise(note)` (kapıdaki işe) ve `addRequest(text, {refSeq, overrideReason})`; mevcut `_run` düzeni ve `ActionOutcome` ile.
- Eylem başarılıysa `busyAction` yeniden okuma bitene dek dolu kalır (`dropFeature` dahil): ikinci istek penceresi kapanır.
- `addRequest`: `201` geldiyse çözümleme hatası başarıyı bozmaz (Review Focus 2). Geçidin dönüş türünü buna göre seç; gerekçeni rapora yaz.
- `_failure`: `400`/`404`/`409` gövdesinde `error` metni yoksa `Unexpected('<kod>')` (bugün `Rejected('<kod>')`); `rule` alanı olan gövde eskisi gibi `Rejected`.

- [ ] **Step 1: Başarısız testler:** `revise` kapıdaki işin kimliğiyle ve notla gider, kapı yokken istek gitmez; `addRequest` üç biçim (`refSeq`'li, `refSeq`'siz, `overrideReason`'lı); başarıdan sonra yeniden okuma bitmeden ikinci eylem `ActionIgnored`; `201` + bozuk gövde başarı ve tek istek; `409` + `error`'suz gövde genel hata metni; `409 activeProjects` `rule` ve adlarla taşınır.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil.
- [ ] **Step 5:** Commit `feat(mobile): revise and request actions`, rapor, push.

### Task 3: Kapılarda "Düzelt"

**Files:** `lib/presentation/team/project_detail_screen.dart`, `widgets/decision_card.dart` gerekirse, `team_text.dart`, `activity_l10n.dart`, `lib/domain/team/activity_text.dart`; `app_tr.arb`; testler ve golden'lar.

D-EKRANLAR "Kapılarda eylem çubuğu":

| Kapı | İkincil | Birincil | Alt metin düğmesi (`statusNoGoFg`) |
|---|---|---|---|
| Kapsam | Düzelt | Onayla | Reddet ve durdur |
| Plan | Düzelt | Onayla | Projeyi durdur |
| Birleştirme (maddeli iş) | Düzelt | Birleştir | Projeyi durdur |
| Birleştirme (K4, maddesiz) | Reddet | Birleştir | yok (eski çubuk) |

- Alt metin düğmesi bugünkü ret akışını açar (gerekçe sayfası, `reject`).
- "Düzelt" not sayfasını açar: başlık "Kapsamı düzelt" / "Planı düzelt" / "İşi düzelt"; açıklama D14'teki cümlenin kapıya göre karşılığı; ipucu satırı kimin çalışacağını söyler (şef kapsamı, mimar planı yeniden yazar; birleştirme kapısında geliştirici aynı dalda yeniden çalışır); düğme "Düzeltmeye gönder".
- Akışta köprünün ham "Düzeltme istendi" satırı yerelleştirilir ("Düzeltme istedin"; notun ilk satırı varsa ardından). `revised` iş karar olarak "Düzeltmeye gönderdin" görünür.
- D11 ve D16 kart çizimleri uygulanmaz (F0-4); yalnız eylem çubuğu değişir.

- [ ] **Step 1: Başarısız testler:** tablonun dört satırı; "Düzelt" → sayfa → `revise` doğru işe ve notla; başarıda kapı kartı kalkar ve çubuk gizlenir; `409` metni sayfada; alt metin düğmesi ret sayfasını açar; iki akış metni; çubuk 320 dp ve metin ölçeği 2.0'da taşmaz.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Değişen golden'lar (`D4*.png`, `D5*.png` ve plan kapısı) yeniden üretilir; yeni golden `D14.png` (plan kapısı üstünde açık sayfa). Değişen her görüntüyü rapora yaz.
- [ ] **Step 5:** Commit `feat(mobile): revise action on gates`, rapor, push.

### Task 4: D13'te "Düzeltme iste" ve "İstek ekle"

**Files:** `lib/presentation/team/roadmap_screen.dart`, `widgets/feature_parts.dart` gerekirse; `app_tr.arb`; testler `test/presentation/team/roadmap_screen_test.dart`, golden.

- Birleşmiş satırda "Düzeltme iste" (`accent`, 48 dp dokunma alanı) → not sayfası (D15): başlık "Düzeltme iste", açıklama `"“<ad>” birleşti. Notun yol haritasının başına düzeltme işi olarak girer; birleştirme geri alınmaz."`, etiket "Ne düzeltilsin?", ipucu "Koşan iş bitince sıra buna gelir", düğme "Düzeltme işi ekle"; `refSeq` = satırın sırası.
- Altta birincil "İstek ekle" → not sayfası: düğme "İsteği ekle", `refSeq` yok. Liste uzunken düğme altta sabit kalır.
- İkisi de yalnız plan onaylıyken (`roadmap` var) ve proje durdurulmamış, arşivlenmemişken görünür. Birleşmiş projede görünür (istek zinciri yeniden başlatır).
- `409 activeProjects`: Review Focus 5.
- Başarıda liste yenilenir; yeni madde "İstek" ya da "Düzeltme" etiketiyle (S1'de var) görünür.

- [ ] **Step 1: Başarısız testler:** "Düzeltme iste" yalnız birleşmiş satırda; `refSeq` doğru; "İstek ekle" `refSeq`'siz; plan onaysız ve durdurulmuş projede ikisi de yok; köprünün üç hata metni sayfada aynen; sınır aşımı gerekçe sorar ve bir kez yeniden gönderir, gerekçesiz gönderim yok; başarıda yeni satır; metin ölçeği 2.0.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. `D13.png` yeniden üretilir; yeni golden `D15.png`.
- [ ] **Step 5:** Commit `feat(mobile): fix requests and feature requests on the roadmap`, rapor, push.

### Task 5: D17 harcama

**Files:** yeni `lib/domain/team/usage_summary.dart` (saf), yeni `lib/presentation/team/usage_screen.dart`, `lib/app/router.dart` (`/proje/:id/harcama`), `project_detail_screen.dart` (menü), `team_text.dart`; `app_tr.arb`; testler `test/domain/team/usage_summary_test.dart`, `test/presentation/team/usage_screen_test.dart`, golden `D17.png`.

- **Giriş:** proje menüsünde "Harcama"; `usage` `null` ise (K4 köprüsü) satır yoktur. İş koşarken de görünür.
- **Başlık altı:** `"Proje başından bugüne · <n> koşu"`; koşu = `usage` taşıyan iş sayısı.
- **Özet kartı:** toplam token (girdi + çıktı + önbellek okuma + önbellek yazma), ajan süresi (`durationMs`), iş (`roadmap.merged/roadmap.total`; yol haritası yoksa kutu çizilmez). Altında `"Aboneliğinle çalışıyor, ek ücret yok. API fiyatıyla karşılığı yaklaşık <tutar> $."` (`usage.total.costUsd`, iki ondalık, Türkçe ayırıcı); tutar 0 ise ikinci cümle yazılmaz.
- **Role göre:** `usage.byAgent`, tokene göre büyükten küçüğe; avatar, ad, model (o ajanın `usage` taşıyan son işinin `model` alanı; yoksa yazılmaz), token, en büyüğe oranlı çubuk. Bilinmeyen ajan adı olduğu gibi yazılır.
- **İşe göre:** işlerin `usage` toplamı `featureSeq`'e göre, yol haritası sırasıyla; alt yazı `"<token> token · <süre> · <k> düzeltme turu"` (`reason` `verifyFix`, `reviewFix`, `userFix` olan iş sayısı; 0 ise yazılmaz), süren maddede `"<token> token · sürüyor"`. `featureSeq`'siz işler tek satır "Kuruluş" (rozet "K"), alt yazıda geçen aşamaların adları.
- **Sayı biçimi (saf işlev, tablo testiyle):** 1.000 altı olduğu gibi; `"980 bin"`; `"1,8 Mn"` (tek ondalık, virgül; `,0` yazılmaz). Süre mevcut `durationText` ile.
- Boş durum: `usage` var ama hiç koşu yoksa tek cümle. Yenileme proje ekranının durumundan gelir; ekran ayrıca istek atmaz.

- [ ] **Step 1: Başarısız testler:** sayı biçimi tablosu (0, 999, 1.000, 80.400, 980.000, 1.049.999, 1.800.000); toplamların türetilmesi; ajan sırası ve çubuk oranı; işe göre gruplama, düzeltme turu sayısı, "Kuruluş" satırı; `usage` `null` iken menüde satır yok ve yol doğrudan açılırsa boş durum; tutar 0; metin ölçeği 2.0 ve 320 dp.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Yeni golden `D17.png` (görüntüdeki örnek verilerle).
- [ ] **Step 5:** Commit `feat(mobile): D17 usage screen`, rapor, push.

### Task 6: D3 kusurları (A38 madde 1 ve 2)

**Files:** `lib/presentation/team/project_detail_notifier.dart`, `project_detail_screen.dart`, `widgets/now_card.dart`, gerekirse `widgets/highlight_feed.dart`, `http_team_gateway.dart`, `sse_parser.dart`; testler.

- **Madde 2 (kesin iş):** "Şu an" kartında süre etkinlik metninden ayrı bir metindir; uzun etkinlik kesilse de süre görünür. Süre dakikada bir, olay gelmese de yenilenir (ekran görünürken; zamanlayıcı ekran kapanınca durur). Saat `clockProvider`'dan.
- **Madde 1 (önce neden):** D3 ilk açılışta ~20 sn "Henüz olay yok" ve etkinliksiz "Şu an" kartı gösteriyor. Önce nedeni bir testle yeniden üret (ör. akış bağlanana dek geçmiş olayların gelmemesi, ilk okuma ile akışın sırası, `afterGlobalId`). Neden istemcideyse düzelt. **Dur kuralı:** neden köprüdeyse (`bridge/src`; ör. akışın ilk baytı geciktirmesi) ya da kod ve testle kanıtlanamıyorsa tahminle düzeltme yazma: bulguyu rapora "Ertelenen bulgular"a yaz, issue'ya tek satır düş ve Görev 7'ye geç. Bu madde paketi takmaz.
- İstemci tarafında her durumda: ilk okuma bitmiş ve koşan iş varken akış henüz olay vermediyse "Henüz olay yok" yerine bağlanma durumu gösterilir (mevcut metinlerden; yeni metin gerekiyorsa `app_tr.arb`).

- [ ] **Step 1: Başarısız testler:** uzun etkinlikte süre metni görünür; saat ilerleyince olay gelmeden süre değişir; ekran kapanınca zamanlayıcı kalmaz; madde 1 için nedeni gösteren test (bulunabildiyse) ve bağlanma durumu.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Değişen golden'lar (`D3*.png`, `D12.png`) rapora.
- [ ] **Step 5:** Commit `fix(mobile): D3 duration line and first-load feed (A38)`, rapor, push.

### Task 7: Teslim

- [ ] **Step 1:** `git fetch origin`; `origin/main` dalda yoksa merge commit ile al (S4 birleşmiş olabilir); çakışma varsa çöz, golden çakışmasında yeniden üret; `--force` ve `rebase` yok. Üç denetim yeşil; `flutter test` sonucunu (geçen/toplam) rapora yaz.
- [ ] **Step 2:** `git diff --stat origin/main...HEAD` çıktısını rapora koy; izinli liste dışında dosya yok.
- [ ] **Step 3:** `flutter build apk --debug` başarılı (telefona kurulmaz; kurulum S5'te kurucunundur). Ağ gerekirse kullanıcıya sor.
- [ ] **Step 4:** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; PR taslak kalır; issue'ya `[Uygulayan] plan tamam — <SHA>`.
