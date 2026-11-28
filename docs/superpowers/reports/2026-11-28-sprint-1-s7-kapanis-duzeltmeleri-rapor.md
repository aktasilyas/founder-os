# SPRINT-1 / S7: kapanış düzeltmeleri — rapor

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s7-kapanis-duzeltmeleri.md` · Issue #50 · Dal `is/50-s7-kapanis-duzeltmeleri` · Uygulayan: Claude Code (Opus 5.5), CTO başlattı (Y-011).

## Durum

Sürüyor.

## Kaldığı yer

- Başlangıç: `a8a2166` (`origin/main`). Kapılar tuttu: plan blob `17d9053`, onaylanan commit `82c572e` `main`'in atası, `bridge/` ve `mobile/` tabanı değişmemiş, ağaç temiz; Y-010 ve Y-014 `main`'de.
- Son biten görev: Görev 1 (K4). Sıradaki: Görev 2 (K5).

## Görevler

### Görev 1: K4, görev tanımının belge sınırı

- Yeni saf yardımcı `bridge/src/FounderOs.Bridge/Application/TaskDocument.cs` (`Extract`): baştaki boşluk ve BOM kırpılır (bugünkü gibi), sonra satırlar taranır. Kod çiti (` ``` ` ya da `~~~`, satır başındaki boşluk sayılmaz) açılınca yalnız aynı imle kapanır; kapanmamış çit sona dek sürer. Çit dışında, satır başında `# Görev: ` ve boş olmayan bir adla başlayan satırlar sayılır: tam bir tane varsa belge o satırdan sona dektir, yoksa ya da birden çoksa `null`.
- `JobWorker.cs` `Stage.Spec`: `StartsWith("# Görev")` yerine `TaskDocument.Extract`; `null` ise iş bugünkü iletiyle (`SpecFormatMessage`) düşer. `gorev.md`'ye yalnız belge yazılır; işin `result` alanı ve karar günlüğü bütün iletiyi kullanır (bugünkü gibi). Artık kullanılmayan `TaskHeading` sabiti kaldırıldı.
- Testler: `TaskDocumentTests.cs` (yeni) planın (a)–(h), (j), (k) durumlarını ve CRLF'yi sınar; ek olarak kapanmamış çit ve `~~~` çitinin ``` ile kapanmaması. `JobWorkerTests.cs`: eski `Spec_not_starting_with_task_heading_fails` (giriş + başlık → ret) yeni kuralla çelişiyordu; yerine `Spec_after_a_preamble_writes_only_the_document_and_keeps_the_whole_result` (kabul, `gorev.md` = örnek belge, `result` girişle başlar) ve `Spec_without_a_task_heading_outside_a_fence_fails` (başlık yalnız çit içinde → ret, klasör oluşmaz) geldi. `Spec_with_leading_whitespace_is_written_trimmed` (BOM ve boşluk) değişmeden geçiyor.
- Kırmızı: yardımcı yazılmadan derleme hatası (`'TaskDocument' adı geçerli bağlamda yok`).
- Denetimler: `dotnet format --verify-no-changes` 0, `dotnet build -warnaserror` 0 uyarı 0 hata, `dotnet test` 847/847.

## Plandan sapmalar

- **(i) `## Kabul ölçütleri` denetimi eklenmedi.** Plan, eklemek mevcut testleri kırıyorsa eklememeyi söylüyor. Kırıyor: `JobWorkerFeatureLoopTests.cs` satır 36'daki görev belgesi (`# Görev: iş` … `## Amaç`, `## Dokunulacak yerler`, …) bu başlığı taşımıyor ve bütün özellik döngüsü testleri o belgeyle görev aşamasını geçiyor. Bu yüzden (i) testi de yok. Mimar isterse: önce test belgelerine başlığı eklemek, sonra denetimi açmak ayrı bir tur olabilir.
- `bridge/README.md`'de görev tanımı biçimini anlatan bir satır yok; değişmedi.

## Sorunlar

- Python ile yapılan düzenleme `JobWorker.cs`'yi LF ile yazdı; `dotnet format` CRLF istedi (`error WHITESPACE`). Dosyalar CRLF'ye çevrildi; çözüldü.

## Ertelenen bulgular

- **Plan ayrıştırıcısı (`PlanDocuments.Parse`):** giriş cümlesiyle düşmez ama cümle `mimari.md`'nin başına girer; `# Yol haritası` satırı kod çiti içinde olsa da bölme noktası sayılır. Bugünkü davranış `PlanDocumentTests.Preamble_before_the_plan_ends_up_in_the_architecture_document` ile sabitlendi; ayrıştırıcıya dokunulmadı.
- **İnceleme (`ReviewDocuments.Mergeable`):** satır satır tarar; giriş metni sorun olmaz. Çit içindeki bir "Hüküm:" satırı da sayılır (çelişen hükümde temkinli `false`); değişmedi.

## İlyas'tan beklenen

- Yok (bu aşamada).

## Mimara sorular

- (i) için yukarıdaki sapma: `## Kabul ölçütleri` denetimi ayrı turda istenir mi?
