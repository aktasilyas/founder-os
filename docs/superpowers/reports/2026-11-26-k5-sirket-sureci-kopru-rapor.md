# K5 şirket süreci (köprü) — rapor

## Durum
Bitti — İlyas'ın kabulünü bekliyor. Görev 1-8 commit'li ve push edildi. Uçtan uca koşu kapı dışında karar gerektirmeden birleşti.

## Kaldığı yer
- Son biten görev: Görev 8 (`docs(bridge): K5 run`).
- Sıradaki görev: yok (İlyas'ın kabulü).
- Yarım kalan iş: yok.

## Görev notları

### Görev 1
- Bulgular `bridge/spike/K5.md`, örnekler `bridge/spike/samples/` (`model-sonnet.jsonl`, `model-opus.jsonl`, `mimar-plan-ornek.md`, `mimar-gorev-ornek.md`). Kişisel yollar `<gizlendi>`.
- `--model sonnet` ve `--model opus` abonelikle çalıştı: ikisi de çıkış 0, `apiKeySource: "none"`, `init.model` sırasıyla `claude-sonnet-5-5` ve `claude-opus-5-5`. Dur kuralı tetiklenmedi.
- Mimar kuruluş çıktısı (`not-defteri` deneme projesinin araştırma ve kapsamıyla) biçime uydu: ilk satır `# Mimari`, tek `# Yol haritası`, 4 madde `1. Ad: cümle`, bağımlılıklar ``- `paket`: neden``. Opus, 54 sn, 0.19 USD.
- Mimar görev tanımı biçime uydu: `# Görev: Not ekleme ekranı`, `Dokunulacak yerler` tek satır `*`, `Yeni bağımlılık` "Yok". Opus, 41 sn, 0.18 USD.
- `flutter test` bir test `skip: true` iken çıkış 0, son satır `00:00 +2 ~1: All tests passed!` (planda beklenen biçim).
- Biçimi tutmayan nokta yok; Görev 5 mimarın yanıtını beklemeden başlayabilir.

### Görev 2
- Şema v4 (`PRAGMA user_version = 4`): `jobs` yeniden kuruldu (`plan`, `spec`, `revised`; `feature_seq`, `reason`, `note`, `branch`, `model`, `usage`, `quality`), `features` tablosu eklendi, eski `develop` işlerinin dalı `ozellik/<ilk 8 hane>` ile dolduruldu. Alan modeli: `Feature`, `Features`, `Slug`, `RunUsage`, `QualityVerdict`, `NextJob`, depoda yol haritası yöntemleri; `WaitingGate → Revised` geçişi (81 çiftten 9'u izinli), `ProjectPhases.Of`: `Revised` → `Working`.
- Kırmızı: testler yazıldıktan sonra `dotnet test -c Release` derlenmedi (10 hata: `Feature`, `FeatureKind`, `NextJob`, `Stage.Plan`, `JobStatus.Revised`, `IJobStore.CreateNextAsync` imzası). Yeşil: 516 test geçti, 0 başarısız; `dotnet format --verify-no-changes` ve `dotnet build -warnaserror -c Release` temiz.
- `bridge-v3.db` K4 şemasıyla (v3 `Schema.sql`, `user_version 3`) üretildi, `bridge-v3-data.sql` ile yeniden kurulur: 2 proje, 6 iş, 13 olay; biri `review`/`waitingGate`. Fixture'ı Python `sqlite3` ile kurdum (köprü koduna bağlı değil).
- Kararlar: `Slug.Of` yalnız `a-z0-9` tutar (`é` gibi diğer harfler ayraç sayılır); `ReplaceRoadmapAsync` denetimi aynı transaction'da yapar, işi olan projede istisnadan önce geri alır; `DropFeatureAsync` tek `UPDATE` (işi olmayan ve çıkarılmamış madde); çıkarılan maddenin `Seq`'i yeniden kullanılmaz; `Usage` ve `Quality` JSON (camelCase, Türkçe karakter kaçışsız) ve `TryMoveAsync` yamasında `COALESCE` ile yalnız dolu gelince yazılır.
- Sözleşmesi değişen mevcut testler (hiçbiri silinmedi): `CreateNextAsync` çağrıları `new NextJob(stage, input)` oldu (`EventHubTests`, `JobWorkerTests`, `PipelineServiceTests`, `MigrationTests`, `SqliteJobStoreTests`, `SlowReadStore`); `JobTransitionsTests` 64/8 → 81/9; `PipelineTests` 6 aşama/8 durum → 8/9 ve aşama adları; `ProjectPhasesTests` `Revised`; `StageProfilesTests.Every_stage_has_a_profile...` `Plan` ve `Spec`'i atlıyor (profilleri Görev 3'te); `MigrationTests` sürüm 3 → 4, taze veritabanı karşılaştırmasına `features` ve `bridge-v3.db` eklendi, "yeni sürüm reddedilir" sınırı 4 → 5.

### Görev 3
- `ModelPolicy.For(ajan)` modeli `BridgeOptions.Models` içinden verir (varsayılan: `arastirmaci`/`sef`/`gelistirici` `sonnet`, `mimar`/`inceleyici` `opus`; sözlük harf büyüklüğüne duyarsız, `Bridge__Models__<ajan>` yalnız o ajanı değiştirir; sözlükte olmayan ajan null). `AgentRunSpec.Model` doluysa `BuildArguments` yalıtım bayraklarından ve sistem istemi dosyasından sonra `--model <değer>` ekler. `Validate` her model değerini `^[A-Za-z0-9.\-\[\]]{1,60}$` ile denetler (`Bridge__Models__<ajan> geçersiz.`; `EscalationModel` için `Bridge__EscalationModel geçersiz.`). `EscalationModel` varsayılanı `opus`; kullanımı Görev 6'da.
- `StreamJsonParser` yalnız `result` satırında `ParsedLine.Usage` (`RunUsage`) üretir: `usage.*`, `total_cost_usd`, `duration_ms`, `num_turns`; `Model` = `modelUsage` içinde `costUSD`'i en büyük anahtar. Eksik ya da türü yanlış alan 0, `modelUsage` yoksa `Model` null; istisna yok. İşçi koşuya `job.Model ?? ModelPolicy.For(profile.Agent)` verir ve `Usage`'ı biten, hata bildiren, düşen ve iptal edilen işe yazar. `ModelPolicy` DI'a ve `JobWorker` kurucusuna eklendi.
- Kırmızı: testler yazıldıktan sonra (üretim kodu geçici olarak kaldırılıp) `dotnet build -c Release` 13 derleme hatası verdi (`BridgeOptions.Models`/`EscalationModel`, `ModelPolicy`, `AgentRunSpec.Model`, `ParsedLine.Usage`, `JobWorker` kurucusu). Yeşil: 540 test geçti, 0 başarısız; `dotnet format --verify-no-changes` ve `dotnet build -warnaserror -c Release` temiz.
- Sözleşmesi değişen mevcut test (silinmedi): `JobWorkerTests.CreateWorker` kurucuya `new ModelPolicy(_options)` verir. `basit.jsonl` sonuç satırı gerçek değerleri verdi (2 / 410 / 17425 / 20627 / 0,176709 / 5036 / 1 / `claude-opus-5-5`).

### Görev 4
- Saf alan koduna eklendi: `Domain/Docs/` (`Markdown.Section`/`Backticked`, `PlanDocuments.Parse` + `PlanDocument`, `ReviewDocuments.Mergeable`/`BlockingFindings`, `Pubspec.Packages`), `QualityGate` (+ `QualityInput`), `FixBudget` (+ `ReviewOutcome`), `DecisionLog.Render`. Yeni paket yok. Metinler ve sıra planla birebir.
- Kırmızı: testler yazıldıktan sonra `dotnet build -c Release` 20 derleme hatası verdi (`Domain.Docs` ad alanı, `QualityInput`, `ReviewOutcome` yok). Yeşil: 600 test geçti, 0 başarısız; `dotnet format --verify-no-changes` ve `dotnet build -warnaserror -c Release` temiz.
- Fixture'lar: `plan-ornek.md`, `gorev-ornek.md`, `inceleme-ornek.md` rol iskeletlerine göre elle yazıldı; `pubspec-ornek.yaml` gerçek `flutter create` çıktısıdır (`cupertino_icons` dahil). Gerçek `mimar-plan-ornek.md` (4 madde) de `PlanDocuments.Parse` testinden geçer; test projesine `Fixtures\*.md`, `pubspec-ornek.yaml` ve `spike\samples\*.md` çıktıya kopyalanır.
- Kararlar: (1) `DecisionLog` tarihi işin `UpdatedAt` alanından alır (kararın yazıldığı an; ayrı karar zamanı alanı yok); kapı adı eşlemesi `DecisionLog` içinde (`StageProfiles.Of` `Plan` için henüz tanımsız). (2) Mimarın kararları `Revised` ve `Rejected` Plan/Spec işlerinden alınmaz (yeniden yazılan sürüm kararları zaten devralır). (3) Çelişen iki `Hüküm:` satırı varsa `Mergeable` temkinli olarak `false` döner. (4) `QualityGate` `cikti/` yollarını kendisi ayıklamaz; çağıran (Görev 6) `ChangedFiles`'ı süzer. (5) İstek satırındaki `<no>` ham `Seq`'dir (iki haneli değil).

### Görev 5
- Taşıma: `bridge/sonraki/roles/{sef,gelistirici,inceleyici}.md` → `bridge/roles/`, `sonraki/templates/proje/AGENTS.md` → `bridge/templates/proje/AGENTS.md` (`git mv`, içerik aynı: blob'lar birebir); `bridge/sonraki/` (README dahil) silindi. Makinede çalışan köprü sürecinin durdurulması uygulayan ajana izinli değildi; İlyas'a bırakıldı (Görev 8'den önce eski süreç durdurulmalı, yeni kodla başlatılmalı). Derleme ve test bu yüzden `-c Release` ile yapıldı.
- Kod: `Pipeline.Next(jobs, features)` + `NextStep` (tablo birebir; maddesiz eski develop/verify/review/merge işleri K4 zinciri), `ProjectPhases.Of(jobs, features)` (aktif proje sayımı, proje özeti ve ayrıntısı yeni imzada), `plan`/`spec` profilleri (`mimar`, `Read,Glob,Grep`, 30 dk; `plan` kapısı), `PromptBuilder` + `PromptContext`, `PipelineService` dal/model/girdi kuralı, işçide `plan` (ayrıştır → yol haritası → `mimari.md`, `yol-haritasi.md`, `kararlar.md` → `docs: plan` → kapı `plan`) ve `spec` (`# Görev` denetimi → `<klasör>/gorev.md`, `kararlar.md` → `docs: gorev NN` → `Done`), karar ucunda `action` (`approve`/`revise`/`reject`; yoksa eski `approve` bool'u). `BridgeOptions.RoleFiles` iki mimar dosyasını da ister.
- Kırmızı: testler yazıldıktan sonra `dotnet build -c Release` derleme hatası verdi (`NextStep`, `PromptBuilder`, `PromptContext` yok; yeni `ProjectPhases.Of` ve `PipelineService` imzaları). Yeşil: 665 test geçti, 0 başarısız (iki kez koşuldu); `dotnet format --verify-no-changes` ve `dotnet build -warnaserror -c Release` temiz.
- Sözleşmesi değişen testler (silinmedi, güncellendi): `PipelineTests` (beş çift yerine tablo + kalan çiftler null), `ProjectPhasesTests` (yeni imza), `StageProfilesTests` (`Plan`/`Spec` atlaması kalktı), `PipelineServiceTests` (kapsam onayı → `plan`; kurucuya `BridgeOptions`), `BridgeOptionsTests` (rol listesi), `JobWorkerTests` (`RunThroughDevelop` ve iptal testi maddesiz eski geliştirme işini doğrudan açar: K4 zinciri o yoldan sınanır; açılışta onaylı kapsam → `plan`), `ProjectEndpointsTests` (tam zincir ve iki test kapsam → plan → birleştirme kapısından geçer; tek maddelik plan; dal `ozellik/01-…`).
- Kararlar: (1) `NextJob`'a `Guid? Id` eklendi: dal adı yeni işin kimliğini taşıdığı için `PipelineService` kimliği önceden üretir, depo onu yazar. (2) `JobWorker.BranchName` önce `Job.Branch`'i kullanır (eski işlerde boş → eski ad); Görev 6'ya dek maddeli geliştirme K4 yolundan ama doğru dalda koşar. (3) `Spec` profilinin `OutputFile`'ı `gorev.md` (maddenin klasörüne göre). (4) `{no}` istemlerde ham `Seq`. (5) `QualityIssues` maddenin son inceleme işinden; `HasEarlierReview` maddede sonucu olan başka inceleme işi varsa. (6) Madde bulunamayan `spec` işi "Yol haritasında bu iş bulunamadı." ile düşer.
- İnceleme düzeltmesi: maddesiz eski (K4) kapıda (kapsam ve plan dışı, `featureSeq`'siz) `revise` artık `409 "Bu kapıda düzeltme istenemez."` döner, iş kapıda kalır (aksi hâlde düzeltme işi açılmaz ve proje sonsuza dek `working` görünürdü). Ayrıca yol haritası ancak plan belgeleri commit'lendikten sonra yazılır; görev tanımı baştaki boşluk ve BOM atılarak kaydedilir.

### Görev 6
- Ek (mimar, 26 Kasım 01:20), ayrı kırmızı-yeşil tur ve ayrı commit (`feat(bridge): base pubspec and local dates in quality gate and decision log`): `QualityInput`'a sona `BasePubspec` eklendi; fazlalar artık `main`'deki (dalın ayrıldığı commit) `pubspec.yaml`'da olan paketleri de dışarıda bırakır. `cupertino_icons` istisnalara girdi. `pubspec.lock` kuralı değişmedi. `DecisionLog.Render` üçüncü parametre olarak saat dilimi alır (null → UTC); işçi `TimeZoneInfo.Local` verir. Kırmızı: 3 derleme hatası (`Render` 3 parametre, `QualityInput` 7 parametre almıyor); yeşil: 673 test.
- Ana tur: `IGitClient`'a `DiffAsync(…, excludePath)` (`-- . ":(exclude)cikti"`), `ChangedFilesAsync` (`--name-only`), `CleanIgnoredAsync` (`git clean -fdX`) ve `ReadAtMergeBaseAsync` (ortak atadaki dosya; `BasePubspec` için) eklendi. `Verifier.RunAsync` adım bittikçe `onStep` çağırır; `flutter test` son dolu satırındaki `~n` `VerifyStep.Skipped`/`VerifyReport.SkippedTests` olur, kapatılmış test adımı başarısız sayar (`flutter test: başarısız (kapatılmış test: n)`, raporda `Kapatılmış test: n.`).
- İşçi, maddesi olan işler: ilk geliştirmede yok sayılanlar temizlenir ve `job.Branch` `main`'den açılır; düzeltmede aynı dala geçilir. Commit `feat: {ad}` / `fix: {ad}`, `gelistirme.md` ve `cikti`'sız `degisiklik.patch` maddenin klasörüne. Doğrulama raporu `{klasör}/dogrulama.md`; kırmızıda `Quality = (false, [hatanın ilk satırı], true)` yazılır ve zincir ilerletilir; kapatılmış testte hata tam olarak `Doğrulama başarısız: kapatılmış test var (n)`. İnceleme: hüküm satırı yoksa `failed` ("İnceleme beklenen biçimde değil: hüküm satırı yok."); varsa `inceleme.md` commit'lenir, `QualityGate` köprünün ölçtükleriyle değerlendirilir, `FixBudget.Decide` → kapı ya da `Done` (ikisinde de `Quality`). Birleştirme işin kendi dalını alır: `merge: {ad}`, olay `{ad} ana dala birleştirildi.`. Doğrulama, inceleme ve birleştirmenin dalı önce `job.Branch`, boşsa maddenin (yoksa projenin) son geliştirme dalı. Maddesiz eski işler K4 yolunda (çıktı `cikti/` kökü, inceleme her zaman kapıya).
- `retry`: `PipelineService.RetryOf` — `FeatureSeq`, `Reason`, `Note`, `Model` taşınır; maddenin ilk geliştirmesi yeni dal, diğerleri aynı dal; maddesiz eski geliştirmede dal boş (K4 adı). Tur sayacı sıfırlanmaz.
- Kırmızı: derleme hataları (`RetryOf`, `RunAsync` 3 parametre, `SkippedTests`, `SkippedCount`), sonra davranış: 708 testten 13'ü başarısız (11 yeni işçi senaryosu, yeni `spec` retry API testi, güncellenen tam zincir API testi). Yeşil: 708 test geçti; `dotnet format --verify-no-changes` ve `dotnet build -warnaserror -c Release` temiz.
- Senaryolar (a)-(j) `JobWorkerFeatureLoopTests.cs`'te (`JobWorkerTests` partial); (a) gerçek git ile. Görev 5 inceleme notu (a) senaryo (c) ile sabitlendi: üçüncü başarısız inceleme kapıya gider, dördüncü geliştirme açılmaz.
- Sözleşmesi değişen testler (silinmedi): `GitCliClientTests` (`DiffAsync` çağrılarına `null`), `ProjectEndpointsTests` (tek maddelik görev artık `Dokunulacak yerler` ve bildirilmiş `uuid` taşır, inceleyici "birleştirilebilir" der; iş eşikte yeni paket nedeniyle birleştirme kapısına gelir; birleştirme iletisi `merge: İlk ekran`, olay `İlk ekran ana dala birleştirildi.`, rapor `cikti/ozellikler/01-ilk-ekran/dogrulama.md`), `JobWorkerTests` sınıfı `partial` oldu.
- Kararlar: (1) Kapatılmış test kuralı eski (K4) doğrulamaya da uygulanır (Verifier ortak). (2) İnceleme `Done` olayları: "Kalite eşiği geçti." / "Kalite eşiği geçilemedi; düzeltme turu açılıyor.". (3) Maddesi olan her iş (yalnız `spec` değil) maddesi yoksa "Yol haritasında bu iş bulunamadı." ile düşer. (4) `ReadAtMergeBaseAsync` planın arayüz listesinde yoktu; eki uygulamak için eklendi.
- Kapatılmış test kuralı eski (K4) projelerin doğrulamasına da uygulanır: daha sıkı, güvenli yön.
- İnceleme düzeltmesi: eşik `gorev.md` ve `cikti/mimari.md`'yi daldan değil, dalın ayrıldığı `main` commit'inden okur (`ReadAtMergeBaseAsync`). `cikti/` farka girmediği için geliştirici dalda görev alanını ya da onaylı paketleri genişletip kendi eşiğini gevşetebiliyordu; test: dalda `gorev.md`'ye `android/` ve `mimari.md`'ye `uuid` eklenince inceleme yine neden 4 ve 5'i verir, kendiliğinden birleşmez. Ayrıca incelemenin dalı `BranchOfAsync` ile alınır; eşik olay metinleri sabitlere taşındı.

### Görev 7
- `GET /api/projects` özetine `roadmap` (`total`, `merged`, `current`), ayrıntıya ayrıca `features` ve `usage` (`total` + `byAgent`; ajan = işin aşamasının ajanı) eklendi; işler aynı `Job` kaydıyla dönüyor (`featureSeq`, `reason`, `note`, `branch`, `model`, `usage`, `quality`), bütün uçlarda tutarlı. Proje olay akışının `data`'sına `featureSeq` eklendi (kuruluş işlerinde `null`). `POST /api/projects/{id}/requests` ve `DELETE /api/projects/{id}/features/{seq}` brief'teki metinlerle yazıldı; README yeni aşamalar, kapılar, düzelt, istek ve çıkarma uçları, model ayarları, kendiliğinden birleştirme koşulları ve v4 geçişiyle güncellendi.
- Kırmızı: testler yazıldıktan sonra (üretim kodu geçici olarak geri alınıp) 727 testten 18'i başarısız (hepsi yeni API testi; yeni uç ya da alan eksikliğinden), 709'u geçti. Yeşil: 727 test geçti, 0 başarısız; `dotnet format --verify-no-changes` ve `dotnet build -warnaserror -c Release` temiz.
- Kararlar: (1) İstek ucu proje oluşturmayla aynı kilidi kullanır (sınır denetimi ile ekleme arasına başka proje girmez); sınır yalnız proje `merged` iken denetlenir, aşılırsa `Sınır aşıldı: …` olayı projenin son işine `kullanici` ajanıyla yazılır. (2) Doğrulama sırası: gövde ve metin (400) → proje durdu ya da arşivli (409) → onaylı plan yok (409) → sınır (409). (3) Zaten çıkarılmış madde `404` döner (işi yok ve çıkarılabilir değil). (4) Madde adında boşluk ve satır sonları tek boşluğa indirilir. (5) Ölçüm satırı olmayan koşu da sıfır kullanım yazdığından `byAgent` o ajanı sıfırlarla gösterir; toplam bozulmaz.
- İnceleme düzeltmesi: çıkarma ile zincir arasındaki yarış kapatıldı. `CreateNextAsync` aynı transaction'da maddenin `dropped_at` değerine bakar ve çıkarılmış madde için iş açmaz (null); `PipelineService.AdvanceAsync` bu durumda sıradaki maddeyle yeniden dener (en çok 5), zincir takılmaz. Test: çıkarılmış madde için `CreateNextAsync` null. İstek ucunda durdu/arşivli denetimi `refSeq` doğrulamasından önce.
- Sözleşmesi değişen mevcut test: yok (hiçbiri silinmedi). `ApproveUntilReview` yardımcısına başa `WaitForGate("kapsam")` eklendi (yarış). Yeni testler `ProjectEndpointsTests`'te, K4 alan sözleşmesi testi dahil.

### Görev 8
- Köprü yeni kodla başlatıldı (`dotnet run`; ortamdan `ANTHROPIC_*` ve `CLAUDE*` çıkarılarak). Veritabanı v3 → v4 geçti (`user_version 4`), günlükte hata yok, `GET /api/projects` eski projeleri gösterdi (`not-defteri` `merged`, `sayac` ve `alisveris-listesi` `stopped`). Eski süreç bu sırada çalışmıyordu.
- `harcama-defteri` projesi oluşturuldu (aktif proje sınırı boştu, `overrideReason` gerekmedi). Akış proje ayrıntısı 10 sn arayla okunarak izlendi.
- Kapılar (yalnız bu deneme projesi için, plan gereği ajan karar verdi; not "K5 kabul denemesi"):
  - `kapsam`: onay.
  - `plan`: önce `action: "revise"`, not "Yol haritasını en çok 4 işe indir; ilk iş yalnız iskelet ve boş liste ekranı olsun." Mimar planı yeniden yazdı (`docs: plan` ikinci commit), `features` 6 maddeden 4 maddeye yenilendi, not `cikti/kararlar.md`'de (`2026-11-26 · plan · düzelt: …`) ve mimarın "Değişiklik (İlyas'ın notu)" kararıyla duruyor. Ardından onay.
- 1. iş birleşince `POST /requests` `{"text":"Ana ekranın başlığı 'Harcamalarım' olsun.","refSeq":1}` → `201`, madde 5 `fix`. O sırada 2. işin `spec`'i koşuyordu; 2. iş birleşince düzeltme kalan özelliklerden (3, 4) önce döngüye girdi ve birleşti.
- Sonuç: `phase: merged`, `roadmap.merged == roadmap.total == 5`. Proje klasöründe `git log --oneline --graph` her iş için bir birleştirme commit'i gösteriyor (`merge: İskelet ve boş liste ekranı`, `merge: Harcama ekleme ve kalıcı liste`, `merge: Ana ekranın başlığı 'Harcamalarım'…`, `merge: Silme ve aylık toplam`, `merge: CSV dışa aktarma ve veri notu`). `main`'de `flutter analyze` "No issues found!", `flutter test` `+96: All tests passed!`.
- Toplam süre: 23 dk 41 sn (ilk işin oluşmasından son birleştirmeye). Toplam maliyet 5.29 USD (abonelik içi; `total_cost_usd` ölçümü).
- Düzeltme turları: 1 doğrulama düzeltmesi (1. iş: `flutter analyze` "The name 'MyApp' isn't a class", `flutter create`'in bıraktığı `test/widget_test.dart`; geliştiricinin `rm test/widget_test.dart` komutu izinle reddedilmişti). İnceleme düzeltmesi 0; beş incelemenin hepsi eşiği ilk turda geçti (`Quality.passed: true`).
- İlyas'a gelen kapı: 2 (`kapsam`, `plan`; `plan` "düzelt" yüzünden iki kez açıldı). `birlestirme` kapısı hiç gelmedi.
- Reddedilen araç çağrıları: 2. (1) 1. iş geliştirmesi `Bash: rm test/widget_test.dart` (izinli komutlar yalnız `flutter`/`dart`); geliştirici başka yoldan denemedi, doğrulama düzeltmesinde dosyayı yeniden yazarak çözdü. (2) 4. iş geliştirmesi `Glob: file_picker-13.4.1/lib/**/*.dart` (paket önbelleği çalışma klasörü dışında); `Grep` ile devam etti.
- Rol dosyaları için öneriler (dosyalar değiştirilmedi): `gelistirici.md`'ye "dosya silemezsin; gereksiz dosyanın içeriğini geçerli koda çevir ya da görev tanımında belirt" cümlesi; `mimar-gorev.md`'de ilk işin görevinde `test/widget_test.dart`'ın silinmesi yerine "yeniden yazılır" denmesi (bu koşuda 1 boş tur buna gitti). Mimar 1. işte `flutter_localizations`'ı `## Yeni bağımlılık` altına yazdı; rol "SDK yazılmaz" diyor ama köprü istisna saydığı için zararsız. Paket kaynağını okumak isteyen geliştiriciye paket önbelleğinin kapalı olduğu `gelistirici.md`'de söylenebilir.

İş başına kullanım (doğrulama ve birleştirme köprünündür, ajan koşusu yok):

| # | Aşama | Madde | Neden | Sonuç | `usage.model` | Girdi | Çıktı | Önbellek okuma | Önbellek yazma | `costUsd` | Süre (sn) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `research` | — | `initial` | `done` | `claude-sonnet-5-5` | 14 | 5292 | 77544 | 20967 | 0.2113 | 83 |
| 2 | `scope` | — | `initial` | `approved` | `claude-sonnet-5-5` | 6 | 1841 | 19046 | 6096 | 0.0447 | 16 |
| 3 | `plan` | — | `initial` | `revised` | `claude-opus-5-5` | 6 | 6218 | 22481 | 10012 | 0.2090 | 61 |
| 4 | `plan` | — | `revise` | `approved` | `claude-opus-5-5` | 6 | 5215 | 28936 | 11363 | 0.2010 | 42 |
| 5 | `spec` | 1 | `initial` | `done` | `claude-opus-5-5` | 6 | 4703 | 24824 | 13516 | 0.2072 | 45 |
| 6 | `develop` | 1 | `initial` | `done` | `claude-sonnet-5-5` | 22 | 7557 | 241811 | 34183 | 0.2365 | 107 |
| 7 | `verify` | 1 | `initial` | `failed` | — (köprü) | — | — | — | — | — | — |
| 8 | `develop` | 1 | `verifyFix` | `done` | `claude-sonnet-5-5` | 12 | 2797 | 70889 | 7237 | 0.0640 | 33 |
| 9 | `verify` | 1 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 10 | `review` | 1 | `initial` | `done` | `claude-opus-5-5` | 10 | 3123 | 129788 | 42165 | 0.4258 | 29 |
| 11 | `merge` | 1 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 12 | `spec` | 2 | `initial` | `done` | `claude-opus-5-5` | 8 | 6306 | 48442 | 15636 | 0.2609 | 58 |
| 13 | `develop` | 2 | `initial` | `done` | `claude-sonnet-5-5` | 32 | 24026 | 519804 | 48577 | 0.4866 | 200 |
| 14 | `verify` | 2 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 15 | `review` | 2 | `initial` | `done` | `claude-opus-5-5` | 8 | 4447 | 91963 | 35446 | 0.3909 | 44 |
| 16 | `merge` | 2 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 17 | `spec` | 5 | `initial` | `done` | `claude-opus-5-5` | 8 | 2129 | 47649 | 14199 | 0.1657 | 19 |
| 18 | `develop` | 5 | `initial` | `done` | `claude-sonnet-5-5` | 10 | 2290 | 57131 | 12306 | 0.0779 | 43 |
| 19 | `verify` | 5 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 20 | `review` | 5 | `initial` | `done` | `claude-opus-5-5` | 8 | 1504 | 34952 | 6301 | 0.0875 | 14 |
| 21 | `merge` | 5 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 22 | `spec` | 3 | `initial` | `done` | `claude-opus-5-5` | 10 | 7399 | 76184 | 26301 | 0.3737 | 67 |
| 23 | `develop` | 3 | `initial` | `done` | `claude-sonnet-5-5` | 22 | 17460 | 364992 | 49162 | 0.4078 | 135 |
| 24 | `verify` | 3 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 25 | `review` | 3 | `initial` | `done` | `claude-opus-5-5` | 8 | 2691 | 74862 | 30449 | 0.3124 | 24 |
| 26 | `merge` | 3 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 27 | `spec` | 4 | `initial` | `done` | `claude-opus-5-5` | 16 | 7647 | 169000 | 28458 | 0.4145 | 69 |
| 28 | `develop` | 4 | `initial` | `done` | `claude-sonnet-5-5` | 36 | 15484 | 640079 | 45799 | 0.4021 | 144 |
| 29 | `verify` | 4 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |
| 30 | `review` | 4 | `initial` | `done` | `claude-opus-5-5` | 8 | 4194 | 71986 | 26944 | 0.3139 | 39 |
| 31 | `merge` | 4 | `initial` | `done` | — (köprü) | — | — | — | — | — | — |

| Ajan | Girdi | Çıktı | Önbellek okuma | Önbellek yazma | `costUsd` | Süre (sn) | Tur |
|---|---|---|---|---|---|---|---|
| `arastirmaci` | 14 | 5292 | 77544 | 20967 | 0.2113 | 83 | 17 |
| `gelistirici` | 134 | 69614 | 1894706 | 197264 | 1.6749 | 663 | 175 |
| `inceleyici` | 42 | 15959 | 403551 | 141305 | 1.5305 | 151 | 41 |
| `mimar` | 60 | 39617 | 417516 | 119485 | 1.8320 | 360 | 95 |
| `sef` | 6 | 1841 | 19046 | 6096 | 0.0447 | 16 | 3 |
| **toplam** | 256 | 132323 | 2812363 | 485117 | 5.2934 | 1272 | 331 |

Mimarın yol haritası (düzeltmeden sonra, `cikti/yol-haritasi.md`):

```markdown
# Yol haritası

## Özellikler
1. İskelet ve boş liste ekranı: uygulamayı açınca Türkçe başlıklı ana ekranda "henüz harcama yok" mesajını görürüm.
2. Harcama ekleme ve kalıcı liste: formda tutarı girer, kategori seçer, bugün gelen tarihi değiştirip kaydederim; harcamalarım yeniden eskiye listelenir ve uygulamayı kapatıp açınca kaybolmaz.
3. Silme ve aylık toplam: onay verdikten sonra harcama silerim; seçili ayın toplamını görür, aylar arasında geçince liste ve toplam o aya göre değişir.
4. CSV dışa aktarma ve veri notu: tüm harcamalarımı CSV olarak seçtiğim yere kaydederim ve ana ekranda verilerin yalnız bu cihazda tutulduğunu söyleyen notu görürüm.

## Sıra gerekçesi
İskelet önce gelir, çünkü yerelleştirme, tema ve izin denetimi sonraki her işin zeminidir; İlyas'ın notu gereği bu iş yalnız boş liste ekranıdır. Uygulama ancak ekleme ve kalıcılık birlikte olunca gerçekten kullanılabilir hale gelir, bu yüzden ikisi tek işte. Silme ve aylık toplam, hazır liste ve depoya yapılan küçük eklemelerdir. CSV dışa aktarma gerçek veriye ve oturmuş veri biçimine ihtiyaç duyduğu için sona kalır. Veri kaybı uyarısı da bu riske çözüm olan dışa aktarmayla birlikte gelir.

```

Bir görev tanımı (`cikti/ozellikler/01-iskelet-ve-bos-liste-ekrani/gorev.md`):

```markdown
# Görev: İskelet ve boş liste ekranı

## Amaç
Uygulamayı açtığımda Türkçe, Material 3 temalı bir ana ekran görürüm. Ekranın başlığı "Harcama Defteri", ortasında "Henüz harcama yok" mesajı vardır. Sonraki işlerin üzerine kurulacağı proje iskeleti, `tr_TR` yerelleştirmesi ve izin denetimi bu işle hazır olur.

## Kabul ölçütleri
1. `flutter analyze` hiç bulgu vermez (hata, uyarı ya da bilgi yok).
2. `test/ekran/ana_ekran_test.dart` uygulamanın kök widget'ını açar. Üst çubukta "Harcama Defteri" başlığını ve tam olarak bir kez "Henüz harcama yok" metnini bulur. `flutter test` ile geçer.
3. `test/app_test.dart` iki şeyi denetler: `MaterialApp` için `locale` değeri `Locale('tr', 'TR')` olmalı, teması `useMaterial3: true` olmalı. Ayrıca `debugShowCheckedModeBanner` kapalı olmalı.
4. `test/android_izin_test.dart`, `android/app/src/main/AndroidManifest.xml` dosyasını okur ve içinde `android.permission.INTERNET` geçmediğini doğrular. `flutter test` ile geçer.
5. `test/pubspec_test.dart`, `pubspec.yaml` dosyasını okur ve iki şeyi doğrular:
   - `environment` altında `sdk` ile `flutter` alt sınırı yazılı.
   - `dependencies` altında yalnız `flutter`, `flutter_localizations` ve `cupertino_icons` var. `cupertino_icons` kaldırılırsa listede o da olmaz.
6. Varsayılan sayaç uygulaması ve onun testi (`test/widget_test.dart`) projede kalmaz. `flutter test` tüm testleri geçer.

## Dokunulacak yerler
- `*`

## Yeni bağımlılık
- `flutter_localizations`: Flutter SDK'nın parçasıdır, üçüncü taraf kod getirmez ve sürüm sabitlemesi gerekmez. Mimari, `app.dart` içinde `tr_TR` yerelleştirmesi istiyor. Bu paket olmazsa Material bileşenleri Türkçe metin vermez ve uygulama "tr_TR desteklenmiyor" uyarısı basar. 2. işteki tarih seçici için de kaçınılmaz. `cikti/mimari.md` "Bağımlılıklar" listesinde adı geçmediği için buraya yazıldı.

## Notlar
- İskeleti proje kökünde kur: `flutter create . --project-name harcama_defteri --platforms android,ios`.
  - Kökteki `README.md`, `AGENTS.md`, `.gitignore`, `.gitattributes` ve `cikti/` korunmalı. `flutter create` var olan dosyaların üzerine yazmaz; `--overwrite` kullanma.
  - `.gitignore` dosyasına gerekiyorsa Flutter'ın eksik kalıplarını (ör. `android/` altındaki `local.properties`, `*.keystore`) ekle. Mevcut satırları silme.
- Yapıda `cikti/mimari.md` "Yapı" bölümüne uy:
  - `lib/main.dart` yalnız `runApp` çağırır. Bu işte veritabanı açılmaz.
  - `lib/app.dart`, `HarcamaDefteriApp` adlı kök widget'tır. Şunları kurar:
    - `MaterialApp(title: 'Harcama Defteri', ...)`
    - Material 3 teması
    - `locale: Locale('tr', 'TR')` ve `supportedLocales: [Locale('tr', 'TR')]`
    - `GlobalMaterialLocalizations`, `GlobalWidgetsLocalizations` ve `GlobalCupertinoLocalizations` delegeleri
  - `lib/ekran/ana_ekran.dart`, `AnaEkran` adlı ekrandır. `Scaffold` ve `AppBar` içerir; gövdede ortalanmış "Henüz harcama yok" metni durur.
- Testler `test/` altında, `lib/` ile aynı düzende durur: ekran testi `test/ekran/` içinde. Proje düzeyindeki denetimler (`app_test`, `android_izin_test`, `pubspec_test`) `test/` kökünde durur.
- Dosya denetimi yapan testler yolu proje köküne göre verir: `File('android/app/src/main/AndroidManifest.xml')`. `flutter test` kökten çalışır. `pubspec.yaml` dosyasını ek paket olmadan okumak için basit satır taraması yeterli. `yaml` paketi doğrudan bağımlılık olarak eklenmez.
- İzin denetimi yalnız `main` manifestini kapsar. `flutter create` hata ayıklama için `android/app/src/debug/` ve `profile/` manifestlerine `INTERNET` ekler. Bunlar sürüm derlemesine girmediği için dokunma.
- Kurulu Flutter sürümünü `flutter --version` ile oku ve `pubspec.yaml` içine `environment.flutter` alt sınırı olarak yaz (mimari: "kesin sürüm iskelet kurulurken sabitlenir"). Okuduğun sürümü `gelistirme.md` dosyasına not et.
- Bu işte `sqflite`, `path`, `intl` ve `file_picker` eklenmez. `lib/model/`, `lib/veri/` ve `lib/servis/` henüz açılmaz. Bunlar 2. işin konusu.
- Veri bilgilendirme notu bu işte yok. `kararlar.md`'deki İlyas'ın notu gereği 4. işe taşındı.
- Önceki inceleme yok.

## Kararlar
- 1. işte depo ve model yok. `AnaEkran` henüz depo almaz ve boş mesajı sabit gösterir: İlyas'ın notu bu işi yalnız iskelet ve boş liste ekranıyla sınırlıyor. Depo arayüzü ve `BellekHarcamaDeposu` 2. işte gelir ve `AnaEkran` o zaman depoya bağlanır.
- Boş liste mesajının metni "Henüz harcama yok", uygulama başlığı "Harcama Defteri" olur: sonraki işlerin widget testleri bu metinlere dayanır.
- Paket adı `harcama_defteri`, platformlar `android` ve `ios`: mimari yalnız mobil hedefliyor, masaüstü ve web klasörleri gereksiz.

## İtirazlar
Yok
```

## Plandan sapmalar
- Görev 5 Step 1: makinede çalışan köprü sürecini uygulayan ajan durduramadı (izin verilmedi); İlyas'a bırakıldı. Görev 8 başlarken eski süreç zaten çalışmıyordu.
- Görev 7 sonrası küçük düzeltme (`fix(bridge): roadmap approval check before refseq validation`): plan onaylanmadan `refSeq`'li istek 400 yerine planın istediği `409 "Yol haritası henüz onaylanmadı."` alır.
- Görev 8 Step 4: istek 1. iş birleşir birleşmez gönderildi; o anda 2. işin `spec`'i başlamıştı, bu yüzden düzeltme 2. işten sonra, 3. ve 4. işten önce koştu.

## Sorunlar
- Çözülen: yok.
- Açık: yok.

## Ertelenen bulgular
- Deneme koşularının `init` satırında `additional_directories` dolu geldi (deneme klasörünün üst yolu). Köprü `init` satırını saklamadığı için Görev 8 koşusunda görülemedi; koşu davranışında bir etkisi gözlenmedi.

- Görev 4 incelemesinden (küçük, kod değişmedi): `Pubspec.Packages` yalnız iki boşluk girintili anahtarları okur (plan böyle; `flutter create` ve `pub add` iki boşluk yazar). `ReviewDocuments` `**Hüküm:**` gibi kalın yazılmış satırı tanımaz; hüküm okunamaz ve iş kapıya gider (güvenli yön). `Markdown.Section` `#1 öncelik` gibi boşluksuz satırı başlık sayar (plan `##Öneri` eşleşsin diye istiyor). `DecisionLog` tarihi işin `UpdatedAt` değerinin kayıtlı ofsetiyle yazar; UTC ise 21:00'den sonraki karar önceki güne düşer.

- Görev 6 incelemesinden: maddenin her ilk geliştirmesinden önce (plan gereği) çalışan `git clean -fdX`, imza dosyaları proje klasöründeyse `android/key.properties`, `*.jks`, `*.keystore` gibi yok sayılan dosyaları da siler; geri alınamaz. Mimar temizliği `.dart_tool/`, `build/` gibi klasörlerle daraltabilir.

- Son (bütün dal) incelemesinden, Görev 8'de tetiklenmeyenler: (1) art arda ikinci kırmızı doğrulamadan sonra proje `failed` kalır; tek çıkış `retry`, o da aynı kodu yeniden doğrular (başarısız işte kapı olmadığı için "düzelt" yok). (2) Eklenti paketi eklenince `flutter pub get` izlenen üretilmiş dosyaları (ör. `generated_plugin_registrant`) değiştirebilir; alan denetimi yalnız `pubspec.lock`'u muaf tutar, düzeltilemeyen bir "alan dışı dosya" nedeni iki boş tura yol açabilir (bu koşuda `sqflite`, `file_picker` eklendi ama olmadı; görevler `android/`, `ios/` yollarını listeliyordu ya da `*` idi). (3) Köprü bir dosyayı yazıp commit'lemeden ölürse ağaç kirli kalır, `retry` elle temizlenene dek `409` döner. (4) Düzeltme turu değişiklik üretmezse işçi dalda kalmak yerine `main`'e döner (zararsız). (5) Çakışmayla düşen birleştirmenin yalnız `retry` yolu var.

## İlyas'tan beklenen
- K5'in kabulü. Deneme projesi `harcama-defteri` birleşti; `ProjectsRoot` altındaki `harcama-defteri` klasöründe incelenebilir.
- Köprü şu an uygulayan ajanın oturumundan arka planda çalışıyor (yeni kod, v4 veritabanı). Oturum kapanınca durabilir; kalıcı kullanım için kendin başlat.
- Telefondaki K4 uygulamasının yeni değerlerle (`plan`/`spec` aşaması, `revised` durumu, `plan` kapısı) çökmeden açıldığını denemedim; K5b'den önce bir kez bakılmalı (A43).

## Mimara sorular
- `cupertino_icons`: `flutter create` bu paketi `dependencies` altına ekliyor. `QualityGate`'in paket istisnaları yalnız `flutter`, `flutter_test`, `flutter_localizations`, `flutter_lints`. Denemedeki mimar `cupertino_icons`'ı `## Bağımlılıklar` altına kendisi yazdı (`- \`cupertino_icons\`: \`flutter create\` bunu varsayılan olarak ekliyor…`), bu yüzden sorun çıkmadı. Mimar yazmazsa ilk özellik "Onaylı olmayan paket: cupertino_icons." nedeniyle kendiliğinden birleşmez. İstisna listesine eklemek mi, `mimar-plan.md`'ye bir cümle mi? Plana uydum, kodda istisna eklemeyeceğim. Yanıtlandı: Görev 6 eki, uygulandı.
- Onaylanmış yeni paket kalıcı değil: bir özellikte görev tanımı `## Yeni bağımlılık` ile bir paket bildirir (neden 6), İlyas birleştirme kapısında onaylar. Ama paket `cikti/mimari.md` `## Bağımlılıklar` listesine girmiyor. Sonraki özellikte aynı paket `pubspec.yaml`'da durduğu için `QualityGate` onu neden 5 ("Onaylı olmayan paket: …", düzeltilebilir) sayar; inceleme düzeltme turları geliştiriciyi onaylı paketi kaldırmaya iter, iş 2 boş turdan sonra kapıya gelir. Seçenekler: (a) onay kararında köprü paketi `mimari.md`'ye ekler, (b) `main`'deki `pubspec.yaml`'da zaten olan paketler onaylı sayılır, (c) mimar görev tanımında yeniden bildirir. Plan bunu tanımlamadığı için kodda bir şey yapmadım; Görev 8'de gerçek koşu yeni paket gerektirirse rapora yazacağım. Yanıtlandı: Görev 6 eki, uygulandı.
- `QualityGate`: `## Dokunulacak yerler` boşken `pubspec.lock` yine izinli sayılıyor ("bölüm boşsa her dosya alan dışıdır" iki türlü okunabilir). Doğru mu? Yanıtlandı: Görev 6 eki, uygulandı.
