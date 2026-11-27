# SPRINT-1 / S1: K5 sözleşmesi, ilerleme çubuğu, D12 yapım, D13 yol haritası

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Telefondaki uygulama K5 köprüsünü tanır: yeni aşamalar (`plan`, `spec`) ve `plan` kapısı doğru görünür, ilerleme çubuğu yol haritasına göre çizilir, proje ekranı yapım sırasında yol haritasını gösterir (D12) ve yol haritası ekranı açılır (D13). Bu paket bitince kurucu K5 projesini telefondan plan onayına kadar götürüp yapımı izleyebilir; "Düzelt", istek, düzeltme isteği ve harcama ekranları S2'dedir.

**Architecture:** Değişiklik `mobile/` içindedir ve katman sırasını izler: alan modeli ve çözümleme (`lib/domain/team`), HTTP geçidi (`lib/data/team`), sunum (`lib/presentation/team`). Köprü sözleşmesi geriye uyumludur; uygulama hem K5 köprüsüyle hem K4 alanlarıyla (yeni alanlar yokken) çalışır. Yerel veritabanı şemasına dokunulmaz; ekip verisi yalnız köprüden okunur.

**Tech Stack:** Flutter (mevcut sürüm), Riverpod, go_router, mevcut test düzeni (widget ve golden testleri). Yeni paket yok.

**Spec:** Sözleşme: `docs/superpowers/plans/2026-11-26-k5-sirket-sureci-kopru.md` Task 7 tablosu, `bridge/README.md`, `bridge/src/FounderOs.Bridge/Api/Contracts.cs`, `bridge/src/FounderOs.Bridge/Domain/Job.cs` ve `Domain/Feature.cs` (salt okunur). Ekranlar: `docs/flutter/D-EKRANLAR.md` "K5b ekleri" (D12, D13 ve "İlerleme çubuğu"; K-025 ile onaylı), görüntüler `docs/flutter/ekranlar/d/D12-proje-yapim-cok-isli.png`, `D13-yol-haritasi.png`. Kurallar: `docs/flutter/KURALLAR.md`. Açık konular: A43.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü geçerlidir. Rapor: `docs/superpowers/reports/2026-11-27-sprint-1-s1-k5-mobil-rapor.md`; her görevden sonra güncelle, commit et, dala push et, issue'ya tek satır yaz. Rapora Tailscale adresi, kullanıcı klasörü yolu ve belirteç yazılmaz (`<gizlendi>`).
- Bir görev `mobile/` içinde şu üçü yeşilken biter: `dart format --set-exit-if-changed lib test`, `flutter analyze` (uyarı dahil sıfır bulgu), `flutter test`. Sözleşmesi değişen mevcut testler güncellenir ve rapora yazılır; test silinmez.
- **İzinli dosyalar** (yalnız bunlara yazılır):
  - `mobile/lib/domain/team/**`, **`doc_summary.dart` hariç** (S3'te Codex'in)
  - `mobile/lib/data/team/http_team_gateway.dart`
  - `mobile/lib/presentation/team/**`, **`projects_screen.dart` hariç** (S3'te Codex'in)
  - `mobile/lib/presentation/today/widgets/active_project_card.dart` (yalnız çubuğun değişimi)
  - `mobile/lib/app/router.dart`
  - `mobile/lib/l10n/app_tr.arb` ve üretilen `mobile/lib/l10n/app_localizations*.dart`
  - `mobile/test/**`, **`test/domain/team/doc_summary_test.dart` ve `test/presentation/team/projects_screen_refresh_test.dart` hariç**; golden görüntüleri `mobile/test/goldens/*.png` dahil
  - rapor dosyası
- **Dokunulmaz:** `mobile/lib/data/db/**` (şema ve geçiş sınıf dışıdır, Y-010), `mobile/pubspec.yaml` ve `pubspec.lock` (yeni bağımlılık yok), `mobile/lib/presentation/today/**` (`active_project_card.dart` dışında; A38'in D1 maddeleri S4'te), `bridge/`, `src/`, `docs/` (rapor dışında). İzinli listenin dışına çıkmak gerekirse dur: raporu "takıldı" yap, issue'ya `[Uygulayan] CHALLENGE` yaz.
- Köprü bu pakette çalıştırılmaz. Sözleşme örnekleri `Contracts.cs` ve köprü testlerinden (`bridge/tests/.../Api/ProjectEndpointsTests.cs`) türetilen JSON fikstürleridir. Telefonda kabul S5'tedir (kurucu).
- Bilinmeyen enum metni çökme değil `unknown` olur (mevcut `TeamStage.unknown` kuralı). Kullanıcıya dönen metinler Türkçe ve `app_tr.arb` içindedir; kod tanımlayıcıları İngilizce.
- **Golden çakışması:** S3 de belge özetinin göründüğü golden'ları (D1-karar-bekliyor, D4, D5, D7) değiştirebilir. İkinci birleşecek dal `origin/main`'i merge commit ile alır ve golden'ları yeniden üretir (`flutter test --update-goldens test/goldens`); `--force` ve `rebase` yok. Mimar incelemesinden önce dalın `origin/main` ile birleşebildiğini denetle.

## Review Focus

1. **Geriye uyum:** K4 biçimli yanıt (yeni alanlar yok) ve K5 biçimli yanıt ikisi de çözülür; `roadmap`, `features`, `usage`, `quality` yokken ekranlar çökmez ve eski davranış sürer. Test: Görev 1.
2. **Çubuk kuralı:** plan onayından önce üç parça; sonra `roadmap.total` parça (çıkarılanlar sayılmaz); yol haritası olmayan eski K4 projesi altı parçalı eski çubukla kalır. Test: Görev 3 tablosu.
3. **Plan kapısı:** `gate: plan` kapsam kapısıyla karışmaz; kararı `POST /api/jobs/{id}/decision` ile verilir, başlığı ve belgesi plana aittir. Test: Görev 4.
4. **Çıkarma:** "Çıkar" yalnız `pending` maddede görünür; onay sorulmadan istek gitmez; `409` metni köprüden geldiği gibi gösterilir ve liste yenilenir. Test: Görev 5.
5. **Kapsam:** fark yalnız izinli dosyalarda; `lib/data/db/**` ve `pubspec.*` değişmemiş. Test: `git diff --stat origin/main...HEAD`.

---

### Task 1: Alan modeli ve çözümleme

**Files:** `lib/domain/team/team_job.dart`, `team_project.dart`, `team_decoding.dart`, gerekirse yeni `roadmap.dart` ve `usage.dart` (aynı klasör); testler `test/domain/team/team_decoding_test.dart`, `team_project_test.dart`, fikstürler `test/support/**`.

- `TeamStage`'e `plan` ve `spec`; iş için `featureSeq`, `reason` (`initial`, `verifyFix`, `reviewFix`, `userFix`, `revise`), `note`, `branch`, `model`, `usage`, `quality` (eşik sonucu ve `issues` listesi; köprünün metni olduğu gibi).
- Kapı değerleri `kapsam`, `plan`, `birlestirme`.
- Özet ve ayrıntıya `roadmap` (`total`, `merged`, `current` = `seq`, `title`, `kind` ya da `null`); ayrıntıya `features` (`seq`, `kind` = `feature`/`fix`/`request`, `title`, `summary`, `refSeq`, `state` = `pending`/`active`/`merged`/`dropped`; `seq` artan) ve `usage` (`total`, `byAgent`; alanlar `UsageTotals` ile aynı adla).
- Olaylarda `featureSeq` (yoksa `null`).

- [ ] **Step 1: Başarısız testler:** K5 fikstürü (plan onaylı, 4 madde: 1 birleşmiş, 1 aktif, 1 bekleyen, 1 çıkarılmış; iki ajanlı kullanım) eksiksiz çözülür; K4 fikstürü (yeni alan yok) çözülür ve yeni alanlar boş ya da `null` olur; bilinmeyen `stage`, `kind`, `state`, `gate` → `unknown`; `byAgent` boş nesne.
- [ ] **Step 2:** Kırmızı. **Step 3:** Yaz. **Step 4:** Yeşil (üç denetim).
- [ ] **Step 5:** Commit `feat(mobile): K5 contract models and decoding`, rapor, push.

### Task 2: Geçit

**Files:** `lib/domain/team/team_gateway.dart`, `lib/data/team/http_team_gateway.dart`; test `test/data/team/http_team_gateway_test.dart`, `test/support/fake_team.dart`.

- `dropFeature(projectId, seq)` → `DELETE /api/projects/{id}/features/{seq}` (`204`).
- `addRequest(projectId, text, {refSeq, overrideReason})` → `POST /api/projects/{id}/requests` (`201` madde). Arayüzü S2 kullanır; bu pakette ekrana bağlanmaz.
- Karar çağrısına `action: "revise"` desteği (S2 kullanır). Mevcut `approve` çağrısı aynı kalır.
- Hata eşlemesi mevcut düzenle: `400` ve `409` gövdesindeki `error` metni kullanıcıya aynen; `409 activeProjects` K3'teki gibi.

- [ ] **Step 1: Başarısız testler:** üç uç için doğru yol, yöntem, gövde ve belirteç; `204` ve `201` başarı; `404` ve iki `409` metni (`"Yol haritası henüz onaylanmadı."`, `"Başlamış iş yol haritasından çıkarılamaz."`) hata olarak taşınır.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil.
- [ ] **Step 5:** Commit `feat(mobile): roadmap requests and feature removal in the gateway`, rapor, push.

### Task 3: İlerleme çubuğu

**Files:** `lib/domain/team/stage_progress.dart`, `lib/presentation/team/widgets/stage_segments.dart` (ya da yerine yeni bir çubuk bileşeni aynı klasörde), `widgets/project_card.dart`, `lib/presentation/today/widgets/active_project_card.dart`, `project_detail_screen.dart`; testler `test/domain/team/stage_progress_test.dart`, `test/presentation/team/widgets/stage_segments_test.dart`, golden'lar.

D-EKRANLAR "İlerleme çubuğu" kuralı:

| Durum | Parça | Alt yazı |
|---|---|---|
| Plan onayından önce (`research`, `scope`, `plan`) | 3: Araştırma, Kapsam, Plan | `"<n>/3 · <aşama>"` |
| Plan onaylı, `roadmap.total > 0` | `roadmap.total`; birleşen `accent`, süren evre renginde %55, bekleyen `bgField` | solda `"İş <sıra>/<toplam> · <işin adı>"`; sağda beş nokta (Görev tanımı, Geliştirme, Doğrulama, İnceleme, Birleştirme) ve adımın adı |
| Bütün işler birleşti (`phase: merged`) | hepsi dolu | `"İş <toplam>/<toplam> · Birleşti"` |
| Yol haritası olmayan eski K4 projesi (`develop`…`merge`, `featureSeq` yok) | eski altı parçalı çubuk | eski alt yazı |

Beş noktalı adım satırı yalnız proje ekranındadır; proje kartı (D2) ve bugün kartı (D1) parçaları ve sol alt yazıyı gösterir. Renkler eski çubuğun evre tablosuyla aynıdır.

- [ ] **Step 1: Başarısız testler:** tablonun her satırı; çıkarılan madde parça sayısına girmez; `current` yokken (iş arası) sıradaki bekleyen madde gösterilmez, son birleşen sayılır; 320 dp genişlikte 12 parça taşmaz.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Golden'ları yeniden üret; değişen her görüntüyü rapora yaz.
- [ ] **Step 5:** Commit `feat(mobile): roadmap progress bar`, rapor, push.

### Task 4: D12 proje ekranı, yapım

**Files:** `lib/presentation/team/project_detail_screen.dart`, `project_detail_notifier.dart`, `team_text.dart`, `activity_l10n.dart`, `widgets/team_strip.dart`, `widgets/agent_avatar.dart`, `widgets/decision_card.dart`, yeni `widgets/roadmap_card.dart`; `lib/domain/team/activity_text.dart`, `office_state.dart` (yalnız yeni aşamaların role eşlemesi), `merge_gate.dart` gerekirse; `app_tr.arb`; testler ve golden'lar.

- "Şu an" kartının altında "Yol haritası" başlığı, sağda "Tümü (<n>)" → D13. Kart: süren iş ortada olmak üzere en çok 3 satır; sıra rozeti 28, ad 13/18, durum 11/14: "Birleşti · <saat>" `statusGoFg`, "<Adım> sürüyor" `statusResearchFg`, "Sırada" `textMuted`. Yol haritası yoksa kart çizilmez.
- Takım şeridine mimar eklenir (beş üye); `plan` ve `spec` işleri mimarındır.
- Akış: mimarın `spec` sonucu "Görev tanımını yazdı: <iş>"; kendiliğinden birleştirme "<İş> birleştirildi".
- **Plan kapısı (D11 değil, ara çözüm):** mevcut karar kartı `gate: plan` için "Planı onaylıyor musun?" başlığıyla ve mimarın belgesine (`cikti/mimari.md`) bağlantıyla görünür; "Onayla" ve mevcut ret akışı çalışır. "Düzelt" düğmesi S2'dedir. D11 ve D16 çizimleri uygulanmaz (F0-4).
- **Birleştirme kapısı:** artık yalnız eşik geçilemeyince gelir; mevcut D5 kartı sürer. İşin `quality.issues` listesi varsa kartta köprünün metniyle madde madde görünür.

- [ ] **Step 1: Başarısız testler:** yapım sırasında 5 maddeli projede kartta 3 satır ve süren iş ortada; ilk ve son işte kayma kuralı; "Tümü (5)" D13'e gider; plan kapısında başlık, belge bağlantısı ve onay isteğinin `gate: plan` işine gitmesi; kapsam kapısı eskisi gibi; takımda beş üye; iki akış metni; K4 fikstürüyle ekran eskisi gibi.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Yeni golden `D12.png`; değişenleri rapora yaz.
- [ ] **Step 5:** Commit `feat(mobile): D12 building view with roadmap card`, rapor, push.

### Task 5: D13 yol haritası ekranı

**Files:** yeni `lib/presentation/team/roadmap_screen.dart`, `lib/app/router.dart` (`/proje/:id/yol-haritasi`), `project_detail_notifier.dart` ya da `team_providers.dart`, `widgets/confirm_sheet.dart` gerekirse; `app_tr.arb`; testler ve golden.

- Başlık altında `"<n> iş · <a> birleşti, <b> sürüyor, <c> sırada"`.
- Satır: sıra rozeti, ad 13/18 SemiBold, durum etiketi ("Birleşti" `go`, adımın adı `research`, "Sırada" `neutral`, karar bekleyen `hold`, takılan `noGo`; `request` ve `fix` maddelerinde ayrıca "İstek" ya da "Düzeltme" `pool`), özet 11/14 `textMuted`.
- Bekleyen maddede "Çıkar" (`textSecondary`): onay sayfası, sonra `dropFeature`; başarıda liste yenilenir, hatada köprünün metni gösterilir.
- Çıkarılmış maddeler listede görünmez.
- "Düzeltme iste" ve "İstek ekle" bu pakette **çizilmez** (S2 ekler); yerleri için boşluk bırakma.

- [ ] **Step 1: Başarısız testler:** başlık sayıları; her durumun etiketi; "Çıkar" yalnız bekleyende; onaysız istek yok; `409` metni gösterilir; başarıda satır kaybolur; geri dönünce proje ekranı güncel; boş yol haritası durumu.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Yeni golden `D13.png`.
- [ ] **Step 5:** Commit `feat(mobile): D13 roadmap screen`, rapor, push.

### Task 6: Teslim

- [ ] **Step 1:** `git fetch origin`; `origin/main` dalda yoksa merge commit ile al; golden çakışması varsa yeniden üret. Üç denetim yeşil; `flutter test` sonucunu (geçen/toplam) rapora yaz.
- [ ] **Step 2:** `git diff --stat origin/main...HEAD` çıktısını rapora koy; izinli liste dışında dosya yok.
- [ ] **Step 3:** `flutter build apk --debug` başarılı (telefona kurulmaz; kurulum S5'te kurucunundur). Ağ gerekirse kullanıcıya sor.
- [ ] **Step 4:** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; PR taslak kalır; issue'ya `[Uygulayan] plan tamam — <SHA>`.
