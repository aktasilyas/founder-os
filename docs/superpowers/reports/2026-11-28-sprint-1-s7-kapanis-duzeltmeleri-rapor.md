# SPRINT-1 / S7: kapanış düzeltmeleri — rapor

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s7-kapanis-duzeltmeleri.md` · Issue #50 · Dal `is/50-s7-kapanis-duzeltmeleri` · Uygulayan: Claude Code (Opus 5.5), CTO başlattı (Y-011).

## Durum

Bitti — İlyas'ın kabulünü bekliyor. PR #52 birleşti (`fe43b79`); düzeltme turu R1 dal `is/50-s7-r1`, ayrı taslak PR (aşağıda "Düzeltme turu R1").

## Kaldığı yer

- Başlangıç: `a8a2166` (`origin/main`). Kapılar tuttu: plan blob `17d9053`, onaylanan commit `82c572e` `main`'in atası, `bridge/` ve `mobile/` tabanı değişmemiş, ağaç temiz; Y-010 ve Y-014 `main`'de.
- Görev 1 (K4): `1433afd`.
- Görev 2 (K5): `33e4206`.
- Görev 3 (rol metni): `585b18a`.
- Görev 4 (teslim): `3275fae`; PR #52 birleşti (`fe43b79`).
- Son biten iş: düzeltme turu R1 (dal `is/50-s7-r1`). Sıradaki: mimar incelemesi; birleştirme kurucunun.

## Görevler

### Görev 1: K4, görev tanımının belge sınırı

- Yeni saf yardımcı `bridge/src/FounderOs.Bridge/Application/TaskDocument.cs` (`Extract`): baştaki boşluk ve BOM kırpılır (bugünkü gibi), sonra satırlar taranır. Kod çiti (` ``` ` ya da `~~~`, satır başındaki boşluk sayılmaz) açılınca yalnız aynı imle kapanır; kapanmamış çit sona dek sürer. Çit dışında, satır başında `# Görev: ` ve boş olmayan bir adla başlayan satırlar sayılır: tam bir tane varsa belge o satırdan sona dektir, yoksa ya da birden çoksa `null`.
- `JobWorker.cs` `Stage.Spec`: `StartsWith("# Görev")` yerine `TaskDocument.Extract`; `null` ise iş bugünkü iletiyle (`SpecFormatMessage`) düşer. `gorev.md`'ye yalnız belge yazılır; işin `result` alanı ve karar günlüğü bütün iletiyi kullanır (bugünkü gibi). Artık kullanılmayan `TaskHeading` sabiti kaldırıldı.
- Testler: `TaskDocumentTests.cs` (yeni) planın (a)–(h), (j), (k) durumlarını ve CRLF'yi sınar; ek olarak kapanmamış çit ve `~~~` çitinin ``` ile kapanmaması. `JobWorkerTests.cs`: eski `Spec_not_starting_with_task_heading_fails` (giriş + başlık → ret) yeni kuralla çelişiyordu; yerine `Spec_after_a_preamble_writes_only_the_document_and_keeps_the_whole_result` (kabul, `gorev.md` = örnek belge, `result` girişle başlar) ve `Spec_without_a_task_heading_outside_a_fence_fails` (başlık yalnız çit içinde → ret, klasör oluşmaz) geldi. `Spec_with_leading_whitespace_is_written_trimmed` (BOM ve boşluk) değişmeden geçiyor.
- Kırmızı: yardımcı yazılmadan derleme hatası (`'TaskDocument' adı geçerli bağlamda yok`).
- Denetimler: `dotnet format --verify-no-changes` 0, `dotnet build -warnaserror` 0 uyarı 0 hata, `dotnet test` 847/847.

### Görev 2: K5, yol haritasında yürütme sırası

- `mobile/lib/domain/team/feature_progress.dart`: yeni saf işlev `roadmapOrder`: önce bekleyen olmayanlar (birleşmiş, süren, kapıda, takılı, bilinmeyen) `seq` artan; sonra bekleyenler, onlarda önce düzeltmeler (`TeamFeatureKind.fix`), sonra ötekiler, ikisi de `seq` artan (köprünün `Features.NextPending` kuralı). Çıkarılanlar `featureProgress`'te zaten yok. `seq` ve rozet numarası değişmez.
- D13 (`roadmap_screen.dart`) ve D12 kartı (`widgets/roadmap_card.dart`) `roadmapOrder(featureProgress(project))` kullanır; D12 penceresi (`roadmapWindow`) sıralı listeye uygulanır, süren madde ortada kalır.
- İlerleme çubuğu ve "İş n/m" (`stage_progress.dart`, köprünün `roadmap` özeti) bu işlevi kullanmıyor; değişmedi.
- M7: `FeatureCounts.active` artık takılanı saymaz; yeni `stuck` alanı. Takılı varsa D13 başlığı yeni ARB metni `roadmapCountsStuck` ("<n> iş · <a> birleşti, <b> sürüyor, <c> sırada, <d> takıldı"); yoksa eski `roadmapCounts` aynen. `app_localizations*.dart` `flutter gen-l10n` ile üretildi.
- Testler: `feature_progress_test.dart` (sıralama tablosu: yalnız özellikler, düzeltme + istek, düzeltme + özellik, iki düzeltme, süren düzeltme, takılı dahil bekleyen olmayanlar, çıkarılmış madde, T2 dizilimi → 1, 2, 3, 6, 5; sayıların sıradan bağımsızlığı; D12 penceresi; M7 sayımı), `roadmap_screen_test.dart` (T2 dizilimi ve örnek liste D13'te satır konumlarıyla; rozet `6` aynı; M7 başlığı; M7 metin ölçeği 2.0), `roadmap_card_test.dart` (kart sırası ve süren ortada: 3, 4, 6).
- Kırmızı: `roadmapOrder` geçici olarak `seq` sırasına döndürülünce 11 test düştü; geri alındı.
- Golden: hiçbiri değişmedi (örnek verilerde bekleyen düzeltme yok); `D1.png` ve `D1-*.png` dahil hepsi geçiyor.
- Denetimler: `dart format --set-exit-if-changed lib test` 0 değişiklik, `flutter analyze` "No issues found!", `flutter test` 1160/1160.

### Görev 3: geliştirici rolünde "üzerine yaz" kuralının daraltılması

- Y-014 `main`'de geçerli (`YETKILER.md` Y-014; S7 PR'ı birleşmedi, 4 Aralık'tan önce). Yalnız `bridge/roles/gelistirici.md` değişti.
- "Sınırlar": "Gereksiz kalan bir dosyanın içeriğini … değiştir" cümlesi yerine: üzerine yazma yalnız şablonun örnek dosyaları ve görev tanımının adını verdiği dosyalar içindir (silme ya da taşıma isteği aynı biçimde, "Açık kalan"a yazılarak); yeni satır: mevcut bir testi boşaltamaz, doğrulamalarını kaldıramaz ya da işlevsiz bırakamazsın. Bir satır değişti, bir satır eklendi.
- Öteki roller, araç izinleri, `StageProfile`, `QualityGate`, `Verifier` değişmedi.
- Denetimler: format 0, build 0 uyarı 0 hata, `dotnet test` 847/847.

### Görev 4: Teslim

- `git fetch origin`: `origin/main` hâlâ `a8a2166` (dalın tabanı); merge gerekmedi.
- Köprü (son commit üzerinde, Görev 3 sonunda): format 0, build 0 uyarı 0 hata, `dotnet test` 847/847. Mobil (Görev 2 sonunda; sonrasında `mobile/` değişmedi): format 0 değişiklik, analyze temiz, `flutter test` 1160/1160. `flutter build apk --debug` başarılı.
- `git diff --stat origin/main...HEAD`: 16 dosya, +588 −19. Hepsi izinli listede: `bridge/roles/gelistirici.md`; `bridge/src/FounderOs.Bridge/Application/JobWorker.cs`, `TaskDocument.cs` (yeni, aynı klasörde saf yardımcı); `bridge/tests/…` (`JobWorkerTests.cs`, `TaskDocumentTests.cs`, `Domain/Docs/PlanDocumentTests.cs`); `mobile/lib/domain/team/feature_progress.dart`; `mobile/lib/presentation/team/roadmap_screen.dart`, `widgets/roadmap_card.dart`; `mobile/lib/l10n/app_tr.arb` ve üretilen `app_localizations*.dart`; `mobile/test/…` (üç dosya); bu rapor. API, şema, izinler, `QualityGate`, `Verifier` değişmedi.

## Plandan sapmalar

- **(i) `## Kabul ölçütleri` denetimi eklenmedi.** Plan, eklemek mevcut testleri kırıyorsa eklememeyi söylüyor. Kırıyor: `JobWorkerFeatureLoopTests.cs` satır 36'daki görev belgesi (`# Görev: iş` … `## Amaç`, `## Dokunulacak yerler`, …) bu başlığı taşımıyor ve bütün özellik döngüsü testleri o belgeyle görev aşamasını geçiyor. Bu yüzden (i) testi de yok. Mimar isterse: önce test belgelerine başlığı eklemek, sonra denetimi açmak ayrı bir tur olabilir.
- `bridge/README.md`'de görev tanımı biçimini anlatan bir satır yok; değişmedi.

## Sorunlar

- Python ile yapılan ilk düzenleme `JobWorker.cs`'yi LF ile yazdı; `dotnet format` CRLF istedi (`error WHITESPACE`). Dosyalar CRLF'ye çevrildi; çözüldü.

## Ertelenen bulgular

- **Plan ayrıştırıcısı (`PlanDocuments.Parse`):** giriş cümlesiyle düşmez ama cümle `mimari.md`'nin başına girer; `# Yol haritası` satırı kod çiti içinde olsa da bölme noktası sayılır. Bugünkü davranış `PlanDocumentTests.Preamble_before_the_plan_ends_up_in_the_architecture_document` ile sabitlendi; ayrıştırıcıya dokunulmadı.
- **İnceleme (`ReviewDocuments.Mergeable`):** satır satır tarar; giriş metni sorun olmaz. Çit içindeki bir "Hüküm:" satırı da sayılır (çelişen hükümde temkinli `false`); değişmedi.

## İlyas'tan beklenen

- Yok (bu aşamada).

## Mimara sorular

- (i) için yukarıdaki sapma: `## Kabul ölçütleri` denetimi ayrı turda istenir mi?

## Düzeltme turu R1

Kaynak: mimarın issue #50 yorumu 7238254194 (denetçinin `S7/T1` yanıtı üzerine). Yetki Y-010 (mimarın issue'da yazdığı düzeltme turu); istek CTO oturumundan geldi (Y-011). Dal `is/50-s7-r1`, `origin/main` `fe43b79` üzerinden. Değişen dosyalar yalnız `TaskDocument.cs`, `TaskDocumentTests.cs` ve bu rapor; `JobWorker.cs` ve `JobWorkerTests.cs` değişmedi.

1. **Çit uzunluğu ve kapanış biçimi.** Açılış: satır başında (baştaki boşluklardan sonra) en az üç aynı karakter (`` ` `` ya da `~`); karakter ve uzunluk saklanır, ardındaki bilgi dizisi (ör. `dart`) serbest. Kapanış: kırpılmış satır yalnız aynı karakterden oluşur ve uzunluğu açılışınkinden kısa değildir. Daha kısa dizi ve `~~~metin` gibi satırlar çit içeriğidir.
2. **Kapanmamış çit her yerde ret.** Metin çit açıkken biterse `null`; başlıktan sonra açılıp kapanmayan çit dahil.
3. **Boş gövde ret.** Başlık satırından sonra boşluk dışında içerik yoksa `null`.

- Yeni testler (`TaskDocumentTests.cs`): dört ters tırnaklı çit içinde üç ters tırnak ve `# Görev: Örnek` → ret; `~~~` çiti içinde `~~~metin` → ret; başlıktan sonra kapanmamış çit (iki biçim) → ret; boş gövde (dört biçim: tek satır, satır sonlu, boşluk ve sekme satırları, CRLF) → ret. Pozitifler: daha uzun diziyle ve ardında boşlukla kapanan çit; gövdesinde `` ```dart `` ile açılıp düzgün kapanan çit ve çit içinde ikinci bir başlık. Var olan pozitifler (giriş cümlesi, birkaç paragraf giriş, CRLF, BOM ve baştaki boşluk, kapanış cümlesi) değişmeden geçiyor.
- Kırmızı: düzeltmeden önce 7 test düştü (boş gövde 4, çit uzunluğu 1, `~~~metin` 1, kapanmamış çit 1); 20 geçti.
- Denetimler: `dotnet format --verify-no-changes` 0, `dotnet build -warnaserror` 0 uyarı 0 hata, `dotnet test` 856/856.
- Kapsam dışı bırakıldı (mimarın yorumu gereği): `## Kabul ölçütleri` zorunluluğu, plan ve inceleme ayrıştırıcıları.
