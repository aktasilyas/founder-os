# K5 şirket süreci (köprü) — rapor

## Durum
Sürüyor. Görev 1-5 bitti.

## Kaldığı yer
- Son biten görev: Görev 5 (`feat(bridge): plan and spec stages, revise decision`, `fix(bridge): reject revise on legacy gates`).
- Sıradaki görev: Görev 6 (özellik döngüsü, düzeltme turları, kendiliğinden birleştirme), mimarın ekiyle başlar.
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

## Plandan sapmalar
- Yok.

## Sorunlar
- Çözülen: yok.
- Açık: yok.

## Ertelenen bulgular
- Deneme koşularının `init` satırında `additional_directories` dolu geldi (deneme klasörünün üst yolu). Büyük olasılıkla masaüstü uygulamasının oturumundan geçiyor; köprünün kendi başlattığı koşuda Görev 8'de bakılacak.

- Görev 4 incelemesinden (küçük, kod değişmedi): `Pubspec.Packages` yalnız iki boşluk girintili anahtarları okur (plan böyle; `flutter create` ve `pub add` iki boşluk yazar). `ReviewDocuments` `**Hüküm:**` gibi kalın yazılmış satırı tanımaz; hüküm okunamaz ve iş kapıya gider (güvenli yön). `Markdown.Section` `#1 öncelik` gibi boşluksuz satırı başlık sayar (plan `##Öneri` eşleşsin diye istiyor). `DecisionLog` tarihi işin `UpdatedAt` değerinin kayıtlı ofsetiyle yazar; UTC ise 21:00'den sonraki karar önceki güne düşer.

## İlyas'tan beklenen
- Makinede çalışan eski köprü sürecini durdur (Görev 5 Step 1). Ajanın bu süreci durdurma izni yoktu. Rol dosyaları artık yeni sürümde, ama süreç eski kodla çalışıyor; yeni bir koşu başlamadan önce durdurulmalı. Görev 8 köprüyü yeni kodla başlatacak.

## Mimara sorular
- `cupertino_icons`: `flutter create` bu paketi `dependencies` altına ekliyor. `QualityGate`'in paket istisnaları yalnız `flutter`, `flutter_test`, `flutter_localizations`, `flutter_lints`. Denemedeki mimar `cupertino_icons`'ı `## Bağımlılıklar` altına kendisi yazdı (`- \`cupertino_icons\`: \`flutter create\` bunu varsayılan olarak ekliyor…`), bu yüzden sorun çıkmadı. Mimar yazmazsa ilk özellik "Onaylı olmayan paket: cupertino_icons." nedeniyle kendiliğinden birleşmez. İstisna listesine eklemek mi, `mimar-plan.md`'ye bir cümle mi? Plana uydum, kodda istisna eklemeyeceğim.
- Onaylanmış yeni paket kalıcı değil: bir özellikte görev tanımı `## Yeni bağımlılık` ile bir paket bildirir (neden 6), İlyas birleştirme kapısında onaylar. Ama paket `cikti/mimari.md` `## Bağımlılıklar` listesine girmiyor. Sonraki özellikte aynı paket `pubspec.yaml`'da durduğu için `QualityGate` onu neden 5 ("Onaylı olmayan paket: …", düzeltilebilir) sayar; inceleme düzeltme turları geliştiriciyi onaylı paketi kaldırmaya iter, iş 2 boş turdan sonra kapıya gelir. Seçenekler: (a) onay kararında köprü paketi `mimari.md`'ye ekler, (b) `main`'deki `pubspec.yaml`'da zaten olan paketler onaylı sayılır, (c) mimar görev tanımında yeniden bildirir. Plan bunu tanımlamadığı için kodda bir şey yapmadım; Görev 8'de gerçek koşu yeni paket gerektirirse rapora yazacağım.
- `QualityGate`: `## Dokunulacak yerler` boşken `pubspec.lock` yine izinli sayılıyor ("bölüm boşsa her dosya alan dışıdır" iki türlü okunabilir). Doğru mu?
