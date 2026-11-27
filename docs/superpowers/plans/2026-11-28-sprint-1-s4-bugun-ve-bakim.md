# SPRINT-1 / S4: Bugün ekranı (D1) K5 düzeltmeleri ve bakım

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bugün ekranı K5 projesini doğru anlatır (plan kapısı kapsam gibi görünmez, kendiliğinden birleştirmede yenilenir, A38 madde 3 ve 4 kapanır) ve sprintte biriken küçük bakım işleri biter: Riverpod'un kendiliğinden yeniden denemesi, depoya girmiş golden hata görüntüleri, yük altında süre aşımına düşen iki köprü testi (#8 madde 7).

**Architecture:** Küçük, birbirinden bağımsız düzeltmeler. Mobil taraf yalnız `lib/presentation/today/**` ve `team_providers.dart`; köprü tarafı yalnız test kodu (`bridge/tests/**`), üretim kodu değişmez. **Yeni arayüz metni eklenmez:** gereken bütün metinler S1 ile `app_tr.arb`'de var (`teamPhaseGatePlan`, `activityPlanFinished`, aşama adları).

**Tech Stack:** Flutter (mevcut sürüm), Riverpod 3, .NET 8 test projesi. Yeni paket yok.

**Spec:** `docs/flutter/D-EKRANLAR.md` (D1 durum satırı tablosu, "Senden beklenen" kartı), `docs/superpowers/ACIK-KONULAR.md` A38 madde 3 ve 4, S1 raporu "Ertelenen bulgular" ve "Mimara sorular" (`docs/superpowers/reports/2026-11-27-sprint-1-s1-k5-mobil-rapor.md`), issue #8 madde 7 (yorum 7228271147). Örnek uygulama: `project_detail_notifier.dart` `_onEvent` (kendiliğinden birleştirme koşulu; salt okunur).

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü geçerlidir. Rapor: `docs/superpowers/reports/2026-11-28-sprint-1-s4-bugun-ve-bakim-rapor.md`; her görevden sonra güncelle, commit et, dala push et, issue'ya tek satır yaz. Rapora Tailscale adresi, kullanıcı klasörü yolu ve belirteç yazılmaz (`<gizlendi>`).
- Mobil görev `mobile/` içinde şu üçü yeşilken biter: `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`. Köprü görevi `bridge/` içinde: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`. Sözleşmesi değişen mevcut testler güncellenir ve rapora yazılır; test silinmez.
- **İzinli dosyalar** (yalnız bunlara yazılır):
  - `mobile/lib/presentation/today/**`
  - `mobile/lib/presentation/team/team_providers.dart`
  - `mobile/.gitignore`
  - `mobile/test/presentation/today/**`; yeni `mobile/test/presentation/team/team_providers_test.dart`; gerekirse yeni `mobile/test/support/today_k5.dart`
  - `mobile/test/goldens/D1*.png` (yeniden üretim) ve `mobile/test/goldens/failures/**` (yalnız depodan çıkarma)
  - `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerFeatureLoopTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Api/ProjectEndpointsTests.cs`; ortak bir yardımcı gerekiyorsa `bridge/tests/FounderOs.Bridge.Tests/` altında yeni dosya
  - rapor dosyası
- **Dokunulmaz:** `mobile/lib/l10n/**` (S2'nin; yeni metin gerekirse dur), `mobile/lib/presentation/team/**` (`team_providers.dart` dışında), `mobile/lib/domain/**`, `mobile/lib/data/**`, `mobile/lib/app/**`, `mobile/test/goldens/screens_golden_test.dart` ve mevcut `mobile/test/support/*.dart` (S2 değiştirir; olduğu gibi kullan), `mobile/pubspec.*`, `bridge/src/**`, `src/`, `docs/` (rapor dışında). İzinli listenin dışına çıkmak gerekirse dur: raporu "takıldı" yap, issue'ya `[Uygulayan] CHALLENGE` yaz.
- **S2 aynı anda çalışır** (`presentation/team/**`, `domain/team/**`, l10n, öteki golden'lar). Golden'ları topluca yeniden üretme: yalnız `D1*.png` güncellenir; `git status` ile başka görüntünün değişmediğini denetle.
- Köprü bu pakette çalıştırılmaz (yalnız `dotnet test`). `dotnet test` başka bir test koşusuyla aynı anda başlatılmaz; Görev 6'nın yük denemesi bunun bilinçli istisnasıdır.

## Review Focus

1. **Plan kapısı:** D1 kartı ve durum satırı `gate: plan` için plan der, kapsam ve birleştirme metinleri değişmez. Test: Görev 1.
2. **Kendiliğinden birleştirme:** son maddenin birleştirmesi aynı aşamada tek köprü durum olayıyla biter; Bugün ekranı bu olayda yeniden okur. Koşul `project_detail_notifier.dart`'takiyle aynıdır. Test: Görev 3.
3. **Yeniden deneme:** okuma hatasında `listProjects` bir kez çağrılır ve hata hemen görünür; kullanıcı "Yeniden dene"ye basmadan ikinci istek gitmez. Test: Görev 4.
4. **Köprü testleri:** üretim kodu farkı boş; iki test üç eşzamanlı koşuda da geçer. Test: Görev 6.
5. **Kapsam:** fark yalnız izinli dosyalarda; `lib/l10n/**`, `screens_golden_test.dart`, `bridge/src/**` değişmemiş. Test: `git diff --stat origin/main...HEAD`.

---

### Task 1: D1'de plan kapısı

**Files:** `lib/presentation/today/widgets/pending_decision_card.dart`, `office_status_row.dart`; testler `test/presentation/today/**`.

- `pendingSentence`: kapı türü `isPlanGate`, sonra `isMergeGate` ile seçilir (`decision_card.dart`'taki sıra). Plan kapısında cümle mimarın adı ve mevcut `activityPlanFinished` metniyle kurulur (`teamDotPair`: "Mimar · Planı yazdı"); kapsam özetinden öneri aranmaz.
- `_gateLabel`: plan kapısında `teamPhaseGatePlan`.
- Durum satırının başlığı plan kapısında mimarı gösterir (`officeAwaiting`); ofis sahnesi dört masalı kalır.

- [ ] **Step 1: Başarısız testler:** üç kapı türü için kart cümlesi ve durum satırı; ayrıntı okunamamışken (yalnız özet) plan kapısı yine plan der; kapsam ve birleştirme cümleleri eskisi gibi.
- [ ] **Step 2:** Kırmızı. **Step 3:** Yaz. **Step 4:** Yeşil (üç denetim).
- [ ] **Step 5:** Commit `fix(mobile): plan gate naming on the today screen`, rapor, push.

### Task 2: A38 madde 3 ve 4

**Files:** `lib/presentation/today/widgets/pending_decision_card.dart`, `office_status_row.dart`, gerekirse `today_screen.dart`; testler; golden `D1*.png`.

- **Madde 4:** göreli zaman cümleden ayrı satırdır (11/14 `textMuted`); "…öneriyor. az önce" birleşimi kalkar. `pendingWithTime` kullanılmaz (anahtar `app_tr.arb`'de kalır; silme S2'nin).
- **Madde 3:** durum satırının alt yazısında etkinlik yoksa (köprü doğrulama ya da birleştirme koşarken, ya da ajanın henüz olayı yokken) proje adının yanında aşamanın adı yazar (`stageName`); alt yazı yalnız addan ibaret kalmaz.

- [ ] **Step 1: Başarısız testler:** zaman ayrı metin bileşeninde; doğrulama koşarken olaysız alt yazı `"<ad> · Doğrulama"`; etkinlik varken eskisi gibi; metin ölçeği 2.0 ve 320 dp'de taşma yok.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Değişen `D1*.png` görüntülerini yeniden üret ve rapora yaz.
- [ ] **Step 5:** Commit `fix(mobile): today card time line and stage fallback (A38)`, rapor, push.

### Task 3: Kendiliğinden birleştirmede yenileme

**Files:** `lib/presentation/today/today_notifier.dart`; test `test/presentation/today/today_notifier_test.dart`.

- `_onEvent`: köprünün `merge` aşamasındaki `status` olayı da arka plan yenilemesini tetikler (Review Focus 2).

- [ ] **Step 1: Başarısız test:** aşama değişmeden gelen tek köprü birleştirme durum olayından sonra `listProjects` yeniden çağrılır ve proje "birleşti" görünür; ajanın `status` olayı ve başka aşamadaki köprü `status` olayı yenileme tetiklemez.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil.
- [ ] **Step 5:** Commit `fix(mobile): refresh today on auto-merge`, rapor, push.

### Task 4: Riverpod kendiliğinden yeniden deneme

**Files:** `lib/presentation/team/team_providers.dart`; yeni test `test/presentation/team/team_providers_test.dart`.

Riverpod 3 hata veren sağlayıcıyı kendiliğinden, artan aralıkla yeniden dener. Köprü okumalarında bu istenmez: hata gecikmeli görünür ve kullanıcı görmeden istek yinelenir. `projectsProvider` ve `activeProjectLimitProvider` yeniden denemeyi kapatır (`retry` parametresi). Davranışı önce testle kanıtla; sürümün belgesini `mobile/.dart_tool` ya da pub önbelleğindeki paket kaynağından oku, ezberden yazma.

- [ ] **Step 1: Başarısız test:** `listProjects` hata verirken sahte saat ilerletilse de çağrı sayısı 1 kalır ve durum hemen hatadır; `ref.invalidate` sonrası bir çağrı daha gider.
- [ ] **Step 2–4:** Kırmızı (bugün yeniden deniyor olmalı; denemiyorsa görevi değiştirme, bulguyu rapora yaz ve geç), yaz, yeşil.
- [ ] **Step 5:** Commit `fix(mobile): no automatic retry on bridge reads`, rapor, push.

### Task 5: Golden hata görüntüleri

**Files:** `mobile/.gitignore`, `mobile/test/goldens/failures/**`.

- Depoda izlenen dört dosya (`test/goldens/failures/D1-320dp_*.png`) `git rm --cached` ile çıkarılır; `mobile/.gitignore`'a `test/goldens/failures/` eklenir.

- [ ] **Step 1:** `git ls-files mobile/test/goldens/failures` boş; `flutter test` yeşil.
- [ ] **Step 2:** Commit `chore(mobile): stop tracking golden failure images`, rapor, push.

### Task 6: Yük altında düşen iki köprü testi (#8 madde 7)

**Files:** `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerFeatureLoopTests.cs` (`WaitForJobs`), `bridge/tests/FounderOs.Bridge.Tests/Api/ProjectEndpointsTests.cs` (`WaitForGate`).

İki yardımcı da 20 saniyelik sabit son süreyle bekliyor; yük altında `Two_clean_items_merge_on_their_own_with_real_git` ve `Request_title_is_the_first_40_characters_without_cutting_a_word` düşüyor. Çözüm yalnız testte: süre, gözlenen durum değiştikçe yenilenir (iş listesi ya da proje `gate`/`stage` değişti) ve üst sınır taşır (ör. ilerleme yokken 20 sn, toplam 120 sn). Hata iletileri aynı kalır.

- [ ] **Step 1: Kırmızıyı gör:** aynı commit'te üç `dotnet test` koşusunu aynı anda başlat, `trx` günlüğüyle; düşen testlerin adını rapora yaz. Düşmüyorsa iki kez daha dene; yine düşmüyorsa bunu rapora yaz ve düzeltmeyi yine uygula.
- [ ] **Step 2:** Yaz. **Step 3:** Tek koşu yeşil (826/826 ya da güncel toplam); üç eşzamanlı koşu üçü de yeşil. `git diff --stat -- bridge/src` boş.
- [ ] **Step 4:** Commit `test(bridge): progress-based waits in long chain tests`, rapor, push.

### Task 7: Teslim

- [ ] **Step 1:** `git fetch origin`; `origin/main` dalda yoksa merge commit ile al; `--force` ve `rebase` yok. Mobilde üç denetim, köprüde üç denetim yeşil (ayrı ayrı, aynı anda değil); sonuçları (geçen/toplam) rapora yaz.
- [ ] **Step 2:** `git diff --stat origin/main...HEAD` çıktısını rapora koy; izinli liste dışında dosya yok.
- [ ] **Step 3:** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; PR taslak kalır; issue'ya `[Uygulayan] plan tamam — <SHA>`.
