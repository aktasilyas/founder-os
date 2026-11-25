# K2 takım ve aşamalar — rapor

Plan: `docs/superpowers/plans/2026-11-25-k2-takim-ve-asamalar.md`

## Durum

**Sürüyor — Görev 1–5 bitti.**

## Kaldığı yer

- Görev 1 (koşu yalıtımı, süreç bağlama, geliştirici izinleri). Commit `9402135` `feat(bridge): isolate runs and bind child processes to the bridge`.
- Görev 2 (aşamalar, proje kaydı ve şema v2). Commit'ler: `d30bcc9` `feat(bridge): stages, projects and schema v2 migration`; `672079b` `test(bridge): add v1 database fixture` (ilk commit'te `bridge/.gitignore`'daki `*.db` kuralı test verisini dışarıda bırakmıştı; `!tests/FounderOs.Bridge.Tests/Fixtures/*.db` istisnası eklendi); rapor `3ff3d0d`.
- Görev 3 (git istemcisi ve proje iskeleti). Commit `d49dd3c` `feat(bridge): git client and project scaffolder`; rapor `f80ca83`.
- Görev 4 (aşama işçisi ve zincir). Commit `b5cf284` `feat(bridge): staged worker and pipeline chaining`; rapor `4e7ca70`.
- Son biten: Görev 5 (proje API'si). Commit `<GOREV5>` `feat(bridge): project api, project event stream and retry` (kod, testler, rapor); hash bu satıra ayrı bir rapor commit'iyle yazıldı.
- Sıradaki: Görev 6 (gerçek uçtan uca koşu, `bridge/README.md`). README hâlâ K1 uçlarını (`POST /api/jobs`) anlatıyor; Görev 6 güncelleyecek.
- Yarım kalan: yok.

## Görev 5 sonuçları

- `Api/ProjectEndpoints.cs`: plandaki tablo.
  - `POST /api/projects` `{"id","name","idea"}` → `201`, `Location: /api/projects/{id}`, gövde proje ayrıntısı (aşağıda; `jobs` tek `research` işi). Doğrulama sırası: gövde yok ("İstek gövdesi boş olamaz.") → kimlik ("Proje kimliği geçersiz.") → ad (kırpılır; "Proje adı boş olamaz.", 80 sınırı "Proje adı en çok 80 karakter olabilir.") → fikir ("Fikir metni boş olamaz.", "Fikir metni en çok 8000 karakter olabilir."; fikir kırpılmadan saklanır).
  - **Oluşturma sırası ve hata durumları (karar):** tek bir kilit (`SemaphoreSlim`) altında: (1) kayıt varsa `409 "Bu kimlikle bir proje zaten var."`; (2) `ProjectScaffolder.CreateAsync` klasörü şablondan kurar — klasör var ve doluysa `409 "Proje klasörü zaten var."` (klasöre ve veritabanına dokunulmaz; ör. K1'den kalma `k2-surec-deneme`), git/dosya hatasında `500 "Proje klasörü kurulamadı: <ileti>"` (iskelet kendi açtığı klasörü siler, kayıt yazılmaz); (3) `CreateProjectAsync` proje + ilk işi tek transaction'da yazar (`CancellationToken.None`: klasör kurulduktan sonra istemci koparsa da yazılır); yazılamazsa ya da `null` dönerse kurulan klasör silinir (`ProjectScaffolder.TryDelete`, artık `public static`); (4) iş kuyruğa girer. Böylece işçi klasörsüz iş görmez; kayıtsız klasör ya da klasörsüz kayıt kalmaz. Kilit, aynı kimlikle eşzamanlı iki isteğin ikisinin de iskelet kurmasını önler.
  - `GET /api/projects` yeni → eski, her biri **özet**: `id, name, idea, createdAt, phase, stage, gate, branch` (`jobs` yok). `GET /api/projects/{id}` aynı alanlar + `jobs` (eski → yeni, K1 iş biçimi). Bilinmeyen proje `404 "Proje bulunamadı."`.
  - Türetme (`Api/Contracts.cs` `ProjectDetail.Of`): `phase` = `ProjectPhases.Of(son iş)` (camelCase: `working`/`awaitingDecision`/`stopped`/`failed`/`merged`); `stage` son işin aşaması; `gate` son iş `waitingGate` ise `StageProfiles.Of(aşama).Gate` (`kapsam`/`birlestirme`), değilse `null`; `branch` = `JobWorker.LatestDevelopBranch(işler)` (yeni ortak yardımcı; işçinin `review`/`merge` için dal bulduğu kural: son `develop` işinin `ozellik/<ilk 8 hane>` adı), `develop` işi yoksa `null`. İşi olmayan proje (pratikte oluşmaz) `phase`/`stage` `null` döner.
  - `GET /api/projects/{id}/events`: SSE, kayıt `id: <globalId>`, `event: <tür>`, `data` = K1 alanları (`jobId, seq, ts, agent, type, text`) + `stage` + `globalId`; `Last-Event-ID` = `globalId`; 15 sn `: ping`. Akış projenin bütün işlerini (sonradan açılanlar dahil) taşır.
- `Application/EventHub.cs`: `SubscribeProjectAsync(projectId, afterGlobalId)` ve `ProjectSubscriberCount`. Önce canlı kanala kayıt, sonra depodan `ReadProjectEventsAsync`; canlı olay yalnız uyandırır: `GlobalId` son verilenden büyükse ve iş projeye aitse (iş→proje eşlemesi abone başına önbellekli; bilinmeyen iş için bir `GetAsync`) son verilenden sonrası depodan okunur. Yazmalar tek yazıcıyla sıralı commit'lendiğinden yayınlanan bir olayın öncekileri okunabilir durumdadır: boşluk yok, yineleme yok (`GlobalId` ile atılır), sıra `GlobalId`. Yayınlanmamış olaylar (ör. depo içinden yazılan "Sıraya alındı") da bu yolla akışa girer. İş akışı (`SubscribeAsync`) değişmedi. `PublishStoredAsync(jobId)`: işin depodaki olaylarını yayınlar (yeni işin "Sıraya alındı" olayı canlı abonelere hemen gitsin diye; abonelikler yinelemeyi atar).
- `Api/ServerSentEvents.cs`: K1 iş akışındaki SSE döngüsü (başlıklar, ping, iptal) ortak yardımcıya taşındı; iş ve proje akışı onu kullanır. İş akışının biçimi aynı (`id: <seq>`).
- `Api/JobEndpoints.cs`:
  - `POST /api/jobs` kalktı (geçici iskele kurma yolu da). Aynı yolda `GET /api/jobs` durduğu için çerçeve `405` dönüyordu; sözleşme `404` istediği için açıkça eşlendi: `404 {"error":"İş doğrudan açılamaz; proje oluşturun (POST /api/projects)."}`.
  - `POST /api/jobs/{id}/decision`: onaydan sonra `PipelineService.AdvanceAsync(projectId)` (`CancellationToken.None`), oluşan işin olayları yayınlanır. İlerletme hata verirse günlüğe yazılır, karar yine `200` (onay kalıcı; açılış kurtarması zinciri ilerletir). Ret zinciri ilerletmez.
  - `POST /api/jobs/{id}/retry`: bilinmeyen iş `404 "İş bulunamadı."`; iş `failed`/`cancelled` değilse ya da projenin son işi değilse `409 "Bu iş yeniden denenemez."`; değilse `CreateNextAsync(id, aynı aşama, işin girdisi)` → kuyruk → `201`, `Location: /api/jobs/{yeni}`, gövde yeni iş. "Son iş mi" denetimi deponun yazma transaction'ında (eşzamanlı iki deneme tek iş açar). `develop` yeniden denenirse yeni işin kimliğinden yeni dal açılır; eski dal (yarım `wip` commit'iyle) durur; `review`/`merge` son `develop` işinin dalını kullanır.
  - `GET /api/jobs`, `GET /api/jobs/{id}`, `GET /api/jobs/{id}/events`, `POST /api/jobs/{id}/cancel`, `GET /api/health` değişmedi.
- `Program.cs`: `app.MapProjectEndpoints()`. Yeni uçlar da `BearerTokenMiddleware` arkasında.
- `IJobStore.CreateAsync` (K1 yolu) API'den kalktı ama arayüzde duruyor: depo ve olay testleri (`SqliteJobStoreTests`, `EventHubTests`, bir `JobWorkerTests`) iş açmak için kullanıyor; belge yorumu güncellendi.
- **Kirli ağaçta `retry` (Görev 4 ertelenen bulgusu):** uç ağacı denetlemez, sözleşmedeki gibi `201` döner; yeni iş koşucu çağrılmadan "Proje klasöründe commit edilmemiş değişiklik var; aşama başlatılmadı." ile `failed` olur (proje `phase: failed`). Elle `git` (commit ya da temizlik) gerekir, sonra yeniden `retry`. Test: `Retry_on_a_dirty_tree_creates_a_job_that_fails_with_the_dirty_tree_message`.
- Testler: **343 yeşil** (319 → 343), üç kez koşuldu, üçü de yeşil (~13 sn). Kırmızı derleme hatasıyla görüldü (`SubscribeProjectAsync` yok); uygulamadan sonra ilk koşuda tek kırmızı `POST /api/jobs` → `405` idi (yukarıdaki açık eşleme).
  - Yeni `Api/ProjectEndpointsTests` (22 test satırı: 13 test + iki teori; `JobEndpointsTests` teorisi 4 → 3 satır; sahte koşucu + `BridgeFactory`'nin gerçek git'i; geliştirme senaryosu `lib/ozellik.dart` yazar): oluşturma `201` + iskelet + ilk commit; aynı kimlik `409` (hiçbir şey yazılmaz); dolu klasör `409` (klasör ve veritabanı aynen); 4 doğrulama satırı; ad 80/81 ve fikir 8000/8001 sınırı; **tam zincir** (akışta `stage` sırası `research`→`scope`, `globalId` kesin artan ve `id` ile aynı; `awaitingDecision` + `kapsam`; onay → `Last-Event-ID` ile bağlanan akışta `scope`→`develop`→`review`, `gelistirici` ve `inceleyici` olayları, `birlestirme`; `branch` = `ozellik/<develop işinin ilk 8 hanesi>`; onay → `merged`, `stage: merge`, `gate: null`, dosya `main`'de, birleştirme commit'i); ret (notlu) → `stopped`, iş sayısı 2; `Last-Event-ID` ile yeniden bağlanma boşluksuz ve yinelemesiz; başarısız (`giris-yok.jsonl`, `LoginExpired`) işte `retry` → `201` aynı aşama, zincir kapsam kapısına ilerler; son olmayan başarısız iş, başarılı iş ve kapıdaki iş → `409`; iptal edilmiş iş `retry` → `201`; kirli ağaçta `retry`; liste yeni → eski ve `jobs`'suz; bilinmeyen proje/iş `404`; `POST /api/jobs` → `404` ve klasör açılmaz; 5 proje ucu belirteçsiz `401` (gövdesiz).
  - `EventHubTests`'e 3 test: proje akışı `afterGlobalId` sonrasını oynatıp işler arası canlı sürer (yayınlanmamış "Sıraya alındı" depodan tamamlanır, iki kez yayınlanan olay bir kez gelir); depo okuması sürerken yayınlanan olay kaybolmaz ve yinelenmez (`SlowReadStore`); başka projenin olayı gelmez (`a` ve `ab` kimlikleri).

## Görev 5 — plandan sapmalar

- `POST /api/jobs` `404`'ü açık bir eşlemeyle (gövdede Türkçe ileti) veriliyor; uç kaldırılınca çerçeve `405` dönüyordu.
- `GET /api/projects` listesinde `jobs` yok (plan "her biri aşağıdaki özetle" diyor; özet = ayrıntının `jobs` dışındaki alanları olarak okundu).
- Planda olmayan iletiler: "Proje bulunamadı." (`404`), "Proje klasörü zaten var." (`409`, iskeletin iletisi), "Proje klasörü kurulamadı: <ileti>" (`500`), "İş doğrudan açılamaz; proje oluşturun (POST /api/projects)." (`404`).
- Ad kırpılarak saklanır; fikir kırpılmaz (K1 girdisi gibi).
- `retry` girdisi başarısız işin girdisidir (zincirin `AdvanceAsync`'i proje fikrini kullanır; ikisi aynı metin). Kirli ağaç denetimi uçta yapılmıyor (yukarıda).
- Karar ucu ilerletmeyi `CancellationToken.None` ile yapar ve ilerletme hatasında `200` döner (onay geri alınmaz).
- SSE döngüsü `Api/ServerSentEvents.cs`'e taşındı (plan dosya listesinde yoktu); `EventHub.PublishStoredAsync` ve `JobWorker.LatestDevelopBranch` eklendi.

Sözleşmesi değişen mevcut testler (Görev 5), hepsi `Api/JobEndpointsTests`:
- Yardımcı `NewJob` → `NewProject` (`{id, name, idea}`); `CreateJob` artık `POST /api/projects` ile proje açıp ilk işin kimliğini döner. Bunu kullanan `Research_is_done_then_scope_waits_at_gate_and_approval_is_final`, `Rejection_requires_a_note`, `Last_event_id_resumes_without_gaps_or_duplicates`, `Decision_on_running_job_is_409_and_cancel_stops_it` yalnız bu yönden değişti.
- `Missing_or_wrong_token_is_401_without_body`: belirteçsiz istek `POST /api/projects`'e.
- `Invalid_requests_are_400_with_turkish_message`: `POST /api/projects`; "Bilinmeyen aşama." satırları (`build`, `scope`) çıktı (aşama artık istekte yok), "Proje adı boş olamaz." satırı geldi.
- `Input_over_8000_characters_is_400`: `POST /api/projects`.
- `List_is_newest_first_and_filters_by_project`: bir projede iki araştırma işi açılamadığı için üç ayrı proje (`not-defteri`, `baska`, `ucuncu`); filtre tek iş döner.

## Görev 4 sonuçları

- `Application/PipelineService.cs` (`PipelineService(IJobStore, JobQueue)`): `AdvanceAsync(projectId)` projenin son işine `Pipeline.Next` uygular; aşama varsa `CreateNextAsync(sonİş, aşama, projeninFikri)` ile açar ve kuyruğa koyar. Teklik deponun tek yazma transaction'ına dayanır: art arda 3 çağrı ve 6 paralel çağrı → tek iş (Review Focus 3).
- `Application/FailureMessages.cs`: `LoginExpired`, `NoChanges`, `Describe` ("Failed to authenticate" ya da "OAuth", büyük/küçük harf duyarsız → `LoginExpired + "\n" + ham`; zaten önekliyse ikinci kez eklemez). İşin her hata metni `FailAsync` içinde `Describe`'dan geçer.
- `StreamJsonParser(string chiefAgent = "sef")`: ana ajan adı kurucudan; işçi aşamanın rol adını verir (`arastirmaci`, `sef`, `gelistirici`, `inceleyici`); alt ajanlar kendi adıyla kalır.
- `JobWorker` (yeni bağımlılıklar `IGitClient`, `PipelineService`) plandaki tabloyu uygular:
  - Ortak: klasör `ProjectsRoot` altında ve içinde `.git` olmalı, değilse "Proje klasörü bulunamadı ya da git deposu değil." (koşucu çağrılmaz). Her aşamadan önce `IsCleanAsync`; kirliyse "Proje klasöründe commit edilmemiş değişiklik var; aşama başlatılmadı." (Görev 3'ün ertelenen bulgusu).
  - İstem: proje fikri + boş satır + "Görevin rol dosyasında tanımlı; çalışma klasöründeki `cikti/` belgelerini oku." Sistem istemi: `degismez-kurallar.md` + boş satır + aşamanın rol dosyası (`WriteSystemPrompt(options, jobId, roleFile)`). Araçlar, izin/ret kuralları ve süre `StageProfiles`'tan.
  - `research`/`scope`: `main`'de değilse (ağaç temizken) `main`'e geçer; sonucu `cikti/arastirma.md` / `cikti/kapsam.md`'ye yazar; commit `docs: arastirma` / `docs: kapsam`; araştırma `Done` ("Araştırma tamamlandı.") + `AdvanceAsync`, kapsam `WaitingGate` (`kapsam`).
  - `develop`: `CreateBranchAsync("ozellik/<işin ilk 8 hanesi>")`; başarıda önce `CommitAllAsync("feat: ilk özellik")` (yalnız ajanın değişiklikleri) — `false` ise `main`'e dönüp `Failed` (`NoChanges`), inceleme açılmaz; değilse `DiffAsync("main", dal)` → `cikti/degisiklik.patch`, sonuç → `cikti/gelistirme.md`, commit `docs: degisiklik`, `Done` ("Geliştirme tamamlandı.") + `AdvanceAsync`. Dal açıkta kalır (inceleme onu okur).
  - Hata/iptal (`develop`): dal açılmışsa ve hâlâ o daldaysak `CommitAllAsync("wip: yarım kalan geliştirme")`, sonra `CheckoutAsync("main")`; iş `Failed`/`Cancelled`. Bu sırada git de hata verirse ileti hataya eklenir (Review Focus 4; gerçek git ile test edildi).
  - `review`: projenin son `develop` işinin dalına geçer (yoksa "Geliştirme dalı bulunamadı."); sonuç `cikti/inceleme.md`, commit `docs: inceleme`, `WaitingGate` (`birlestirme`).
  - `merge`: ajan yok; dal projenin son `develop` işinden; `CheckoutAsync("main")`, `MergeNoFfAsync(dal, "merge: ilk özellik")`, `Done` + "Ana dala birleştirildi." (`kopru`). Birleştirme başlamadan iptal istenmişse `Cancelled`.
  - `GitException` → `Failed`, "Git işlemi başarısız: <ileti>". Beklenmeyen başka hata (ör. çıktı dosyası yazılamadı) → "İş işlenemedi: <ileti>" ile `Failed` (K1'de iş `Running` kalıyordu).
  - Açılış: `Running` işler K1'deki gibi `Failed`; bunlardan `develop` olanların klasörü o işin dalındaysa yarım iş `wip` commit'iyle saklanıp `main`'e dönülür (köprü koşu ortasında ölürse de `main` temiz kalsın diye). Sonra `Queued` işler kuyruğa, ardından **her proje** için `AdvanceAsync` (son işi `Done`/`Approved` kalanlar ilerler, diğerlerinde etkisiz).
  - Aynı anda tek koşu ve K1 iptal anlamı değişmedi (kapanışta iş `Running` kalır, açılışta kurtarılır).
- **İskele nerede kurulur (karar):** işçi klasör açmaz. Görev 5'in `POST /api/projects` ucu `ProjectScaffolder` ile kuracak. Testler klasörü `ProjectScaffolder` ile (sahte ya da gerçek git) kurar. Geçici K1 yolu `POST /api/jobs`: klasör yoksa `ProjectScaffolder.CreateAsync(klasör, ad = kimlik, fikir = girdi)` ile kurar, varsa dokunmaz. K1'den kalma, git deposu olmayan klasörler (ör. `k2-surec-deneme`) bu yolla iş alırsa iş "Proje klasörü bulunamadı ya da git deposu değil." ile `failed` olur.
- `Program.cs`: `PipelineService` singleton.
- Testler: **319 yeşil** (283 → 319), iki kez daha koşuldu, ikisi de yeşil (~8 sn). Kırmızı derleme hatasıyla görüldü (`PipelineService` yok); uygulamadan sonra ilk koşuda hepsi yeşil.
  - Yeni: `PipelineServiceTests` (12), `FailureMessagesTests` (8), `StreamJsonParserTests.Chief_agent_name_comes_from_the_constructor_and_subagents_keep_their_names`; `JobWorkerTests`'e 12 test (+ sistem istemi teorisi 4 satır; yeniden adlandırılanlar aşağıda): `Full_chain_reaches_merge_through_two_gates`, `Develop_without_changes_fails_and_review_is_not_created`, `Failed_develop_keeps_partial_work_on_branch_and_main_clean` (gerçek git), `Cancelled_develop_saves_wip_on_branch_and_returns_to_main`, `Real_git_end_to_end_merges_the_feature_into_main` (gerçek git, sahte koşucunun geliştirme senaryosu `lib/ozellik.dart` yazar; birleştirme commit'i iki ebeveynli, dosya `main`'de, ağaç temiz), `Rejected_scope_does_not_advance`, `Git_failure_fails_job_with_git_message`, `Missing_project_folder_fails_without_running`, `Dirty_tree_before_research_fails_without_running`, `Startup_advances_project_whose_research_is_done`, `Startup_advances_project_whose_scope_is_approved`, `Startup_saves_interrupted_develop_on_branch_and_returns_to_main`.
  - Destek: `Support/FakeGitClient.cs` (dal, commit ve birleştirme kaydı; değişiklik = klasörün `.git` dışı anlık görüntüsü; `FailWhen` ile `GitException`), `Support/FakeAgentRunner.cs`'e `RunScript` (koşu başına satırlar, çıkış kodu, klasöre yazan `Act`, bekletme) ve `RoleOf(spec)` (sistem istemi hangi rol dosyasıyla bitiyor).

## Görev 4 — plandan sapmalar

- `research`/`scope` "`main`'de ve temiz olmalı": temizse ve başka daldaysa (ör. reddedilmiş incelemeden sonra dal açık kalmış) iş düşürülmez, `main`'e geçilir. Kirliyse düşer.
- `develop`'ta `NoChanges` denetimi için sıra değişti: plan "sonucu yaz, sonra `CommitAllAsync("feat: ilk özellik")`" diyor; ama `cikti/gelistirme.md` yazılınca commit hiçbir zaman `false` dönmezdi. Önce ajanın değişiklikleri `feat: ilk özellik` ile commit edilir, sonra fark ve `gelistirme.md` + `degisiklik.patch` `docs: degisiklik` ile. Böylece `feat` commit'i yalnız kodu taşır.
- Her aşamadan önce `IsCleanAsync` (plan yalnız `research`/`scope` için istiyordu); `develop` dalı açmadan önce de denetlenir, çünkü `git switch` çakışmayan yerel değişiklikleri yeni dala taşır.
- Açılışta yarıda kalmış `develop` için `wip` + `main`'e dönüş (plan yalnız koşu içi hata/iptal için istiyordu).
- `BridgeOptions.RunTimeout` kaldırıldı: süre artık aşama profilinden (`develop` 45, diğerleri 30 dk); ayar hiçbir yapılandırmada kullanılmıyordu.
- Karar ucu (`POST /api/jobs/{id}/decision`) henüz `AdvanceAsync` çağırmıyor (plan bunu Görev 5'e koyuyor). Görev 5'e dek onaydan sonra zincir yalnız köprü yeniden açılınca ya da `AdvanceAsync` elle çağrılınca ilerler.
- Aşama başlangıç/bitiş olay metinleri planda yoktu: "Araştırma/Kapsam/Geliştirme/İnceleme koşusu başladı.", "Birleştirme başladı.", "Araştırma tamamlandı.", "Geliştirme tamamlandı.", "Ana dala birleştirildi.". Commit iletisindeki "<aşama>" Türkçe ad olarak yazıldı: `docs: arastirma`, `docs: kapsam`.
- `JobWorker.BranchName(job)` ve aşama sabitleri (`StageDirective`, commit iletileri) herkese açık; Görev 5'in `branch` alanı için kullanılabilir.

Sözleşmesi değişen mevcut testler (Görev 4):
- `JobWorkerTests`: `Successful_run_waits_at_gate_and_writes_result_file` → `Research_is_done_and_chains_to_scope_which_waits_at_kapsam_gate` (araştırma artık `Done`, kapı kapsamda; dosya `cikti/arastirma.md`, ana ajan `arastirmaci`); `Error_result_fails_with_cli_message` → `Expired_login_fails_with_login_message` (hata `LoginExpired` ile başlar, ham ileti içinde); `Error_result_with_zero_exit_still_fails` (`StartsWith` → `Contains`); `Second_job_does_not_start_before_first_finishes` ve `Startup_fails_running_jobs_and_requeues_queued_jobs` (beklenen `WaitingGate` → `Done`; projeler iskeletle kurulur); `Runner_receives_turkish_prompt_tools_and_system_prompt` → `Each_stage_gets_its_tools_prompt_and_role_agent` (istem = fikir + yönerge, dört aşama); `System_prompt_is_rules_blank_line_researcher_without_bom` → `System_prompt_is_rules_blank_line_role_without_bom` (4 rol, teori); `Cancel_during_run_cancels_job`, `Exit_without_result_line_fails_without_gate`, `Timeout_fails_with_timeout_message`, `Stderr_is_appended_to_error_and_cut_to_500`, `Invalid_project_id_fails_without_running` yalnız kurulum yönünden (iskeletli proje; geçersiz kimlik testi K1 `CreateAsync` ile) değişti. İşçi kurucusu ve test kurulumu (`FakeGitClient`, `PipelineService`, `TemplatesDir`) güncellendi.
- `JobEndpointsTests`: `Job_runs_to_gate_and_approval_is_final` → `Research_is_done_then_scope_waits_at_gate_and_approval_is_final` (araştırma akışı "Araştırma tamamlandı." ile biter, `done`; kapı ve onay kapsam işinde); `Rejection_requires_a_note` ve `Last_event_id_resumes_without_gaps_or_duplicates` kapsam işinde (yeni yardımcı `WaitForScopeGate`); `List_is_newest_first_and_filters_by_project` koşucuyu bekletir (zincir yeni iş açmasın, liste 3 iş kalsın).
- `Support/BridgeFactory`: temizlik `TempDir.ForceDelete` (proje klasörleri artık git deposu; salt-okunur nesne dosyaları `Directory.Delete`'i düşürüyordu).

## Görev 3 sonuçları

- `Application/IGitClient.cs`: `GitException` ve plandaki sekiz yöntemli `IGitClient` (imzalar plandaki gibi).
- `Infrastructure/GitCliClient.cs`: `git`'i `ProcessStartInfo` + `ArgumentList` ile kabuksuz çalıştırır; stdout/stderr UTF-8 (BOM'suz), stdin hemen kapanır. Her çağrıda sabit `-c` ayarları: `core.quotepath=false`, `core.autocrlf=false`, `core.safecrlf=false`, `core.pager=`, `commit.gpgsign=false`, `i18n.commitEncoding=utf-8`, `i18n.logOutputEncoding=utf-8`. Ortam: üst süreçten gelen bütün `GIT_*` değişkenleri çıkarılır (bir hook içinden çağrılsa `GIT_DIR` sızmasın), `GIT_TERMINAL_PROMPT=0`, `GIT_EDITOR=true`, `GIT_SEQUENCE_EDITOR=true`, `GIT_PAGER=`, `GIT_ASKPASS=`, `GCM_INTERACTIVE=never`. Commit ve merge `-m` ile, merge ayrıca `--no-edit`; ikisi de `--no-verify` (proje deposundaki hook'lar çalışmaz). Sıfırdan farklı çıkışta `GitException` (stderr'in ilk 500 karakteri; stderr boşsa komut adı ve çıkış kodu). Klasör yoksa ya da `git` başlatılamazsa da `GitException`. İptalde süreç ağacı öldürülür.
  - `InitAsync`: klasörü açar, `git init -q -b main`.
  - `CommitAllAsync`: `add -A`, ardından `status --porcelain --untracked-files=no` boşsa `false`; değilse `commit -q --no-verify -m`. Boş depoda (henüz commit yok) da çalışır.
  - `CreateBranchAsync`: `switch -q -c <ad> main` (hangi daldan çağrılırsa çağrılsın `main`'den açar). `CheckoutAsync`: `switch -q <ad>`.
  - `DiffAsync`: `diff --no-color --no-ext-diff <base>...<head> --` (üç nokta: dalın ortak atadan beri getirdiği fark).
  - `MergeNoFfAsync`: `merge -q --no-ff --no-edit --no-verify -m <ileti> <dal>`; başarısızsa ve `MERGE_HEAD` varsa `merge --abort` yapılır, sonra hata atılır (çakışmada ağaç temiz, geçerli dalda kalır).
  - `CurrentBranchAsync`: `branch --show-current`. `IsCleanAsync`: `status --porcelain --untracked-files=all` boşsa `true` (yok sayılan dosyalar sayılmaz).
  - Dal/ref adı boşsa ya da `-` ile başlıyorsa `GitException` (seçenek enjeksiyonu: `--orphan`, `--output=x` gibi).
  - **Commit kimliği:** her commit/merge öncesi aynı klasörde `git config --get user.name` ve `user.email` (çıkış kodu 1 hata sayılmaz). İkisi de doluysa makinenin kimliği; biri eksikse `-c user.name=Founder OS -c user.email=kopru@founder-os.local`. Bu makinede `user.name=aktasilyas` tanımlı; proje commit'leri bu kimlikle atılır.
  - Uzak depo eklenmez, `push`/`fetch` yöntemi yok.
- `Application/ProjectScaffolder.cs` (`ProjectScaffolder(BridgeOptions, IGitClient)`): şablonu özyinelemeli kopyalar (`.gitignore` ve `cikti/.gitkeep` dahil). NUL baytı olmayan ve geçerli UTF-8 olan her dosya metin sayılır: `{{PROJE_ADI}}` ve `{{FIKIR}}` tek geçişte (regex) doldurulur — ad ya da fikir içindeki `{{…}}` ikinci kez açılmaz —, satır sonları LF'ye çevrilir, UTF-8 BOM'suz yazılır. Diğer dosyalar bayt bayt kopyalanır. Sonra `InitAsync` + `CommitAllAsync("chore: project skeleton")`.
  - Klasör var ve doluysa `InvalidOperationException("Proje klasörü zaten var.")`, klasöre dokunulmaz. **Var ve boşsa kullanılır.** Yoksa üst klasörleriyle açılır. Klasörü bu çağrı açtıysa ve kurulum (kopya, init, commit) hata verirse klasör silinir; önceden var olan boş klasör silinmez.
- `BridgeOptions.TemplatesDir`: varsayılan `DefaultTemplatesDir()`, `RolesDir` gibi `AppContext.BaseDirectory`'den yukarı doğru `templates/proje/AGENTS.md` taşıyan ilk klasör. `Validate()` artık beş rol dosyasını (`RoleFiles`: `degismez-kurallar.md`, `arastirmaci.md`, `sef.md`, `gelistirici.md`, `inceleyici.md`) tek tek denetler — "Rol dosyası bulunamadı (<klasör>): <eksikler>" — ve şablonu ("Proje şablonu bulunamadı: <klasör>", ölçüt `AGENTS.md`'nin varlığı).
- `Program.cs`: `IGitClient` → `GitCliClient`, `ProjectScaffolder` singleton olarak kaydedildi (Görev 4 kullanacak; henüz kimse çağırmıyor).
- Testler: **283 yeşil** (257 → 283). Yeni: `Infrastructure/GitCliClientTests` (12, gerçek `git`), `Application/ProjectScaffolderTests` (6), `Application/BridgeOptionsTests` (8). Destek: `Support/TempDir` (`%TEMP%\founder-os-bridge-tests\<önek>-<guid>`, silmeden önce salt-okunur öznitelikleri temizler), `Support/GitRaw` (doğrulama için istemciden bağımsız `git`). Test projesi `bridge/templates/proje/**` dosyalarını çıktıya `templates/proje/` olarak bağlar (`.gitignore` ve `cikti/.gitkeep` dahil kopyalandığı doğrulandı); `BridgeFactory` `Bridge:TemplatesDir`'i buraya ayarlar. Kimlik testleri `GitCliClient`'ın ortam sözlüğüyle `GIT_CONFIG_GLOBAL` (boş/kişili geçici dosya) ve `GIT_CONFIG_NOSYSTEM=1` verir; makinenin genel ayarına dokunulmaz.
- Kırmızı aşaması derleme hatasıyla görüldü (`GitCliClient`, `ProjectScaffolder` yok); uygulama sonrası ilk koşuda hepsi yeşil.

## Görev 3 — plandan sapmalar

- **`core.autocrlf=false` her çağrıda:** bu makinede genel `core.autocrlf=true`. Plan bir şey demiyordu. Seçim: depoya dosya diskte nasılsa öyle girer; `IsCleanAsync` ve fark makinenin ayarından bağımsız ve öngörülebilir, "LF will be replaced by CRLF" uyarıları stderr'e düşmez. Bedeli: ajan bir dosyayı CRLF yazarsa depoda CRLF kalır (Flutter araçları LF yazar). Test: `Line_endings_are_stored_as_written_and_tree_stays_clean`.
- **İskelet LF'ye çevrilir:** bu repo `autocrlf=true` ile açıldığı için `bridge/templates/proje/` dosyaları diskte CRLF olabilir; iskelet makineden bağımsız olsun diye metin dosyaları LF yazılır.
- `GitCliClient` kurucusu isteğe bağlı bir ortam sözlüğü alır (yalnız testlerin kimlik senaryosu için; DI'da boş).
- `--no-verify`, `commit.gpgsign=false`, `GIT_*` temizliği, ref adı denetimi ve çakışmada `merge --abort` plan dışı sertleştirmelerdir.
- `Validate()` iletisi "Rol dosyaları bulunamadı: <klasör>" → "Rol dosyası bulunamadı (<klasör>): <eksikler>" oldu (eski iletiye bağlı test yoktu).

Sözleşmesi değişen K1/K2 testleri: yok (yalnız `Support/BridgeFactory` `Bridge:TemplatesDir` ayarı ve test csproj'una şablon bağlantısı eklendi; `JobWorkerTests` seçenekleri varsayılan `TemplatesDir`'i kullanıyor, değişmedi).

## Görev 2 sonuçları

- `Domain`: `Stage` 5 değer (`research`, `scope`, `develop`, `review`, `merge`), `JobStatus.Done`; `Running→Done` eklendi (64 çiftte 8 izinli). `Pipeline.Next`, `Project`, `ProjectPhase`/`ProjectPhases.Of`, `StageProfile`/`StageProfiles.Of` (Global Constraints tablosu hücre hücre). `BridgeEvent.GlobalId` (= `events.rowid`); `AppendEventAsync`, `TryMoveAsync` ve okumalar döndürüyor.
- `IJobStore`: `GetProjectAsync`, `ListProjectsAsync` (yeni → eski), `CreateProjectAsync` (proje + ilk `research` işi + "Sıraya alındı" tek transaction'da; kimlik varsa `null`), `CreateNextAsync` (denetim yazma transaction'ı içinde, `BEGIN IMMEDIATE`; 8 paralel çağrıda tek iş), `ReadProjectEventsAsync`.
- Şema v2 (`Infrastructure/Schema.sql`, boş veritabanı doğrudan v2): `projects(id, name, idea, created_at)`, `jobs.project_id REFERENCES projects(id)`, yeni CHECK'ler. Sürüm `PRAGMA user_version`. `Infrastructure/Migrations.cs`: `user_version = 0` ve `jobs` tablosu varsa v1 sayılır; `foreign_keys` kapalıyken tek transaction'da `projects` açılır (her farklı `project_id` için ad = kimlik, fikir ve zaman = ilk işin), `jobs` yeni tabloya `rowid`'siyle kopyalanır, eskisi silinir, yenisi adlandırılır, indeksler yeniden kurulur; `foreign_key_check` boş değilse geri alınır. v2'de hiçbir şey yazılmaz; daha yeni sürüm (`>2`) `InvalidOperationException` ile reddedilir. `events` ve tetikleyicilerine dokunulmaz.
- **Test verisi `Fixtures/bridge-v1.db`:** `git show 9402135:bridge/src/FounderOs.Bridge/Infrastructure/Schema.sql` (K1 şeması) ve `tests/FounderOs.Bridge.Tests/Fixtures/bridge-v1-data.sql` ile Android SDK'daki `sqlite3` 3.44.4 üzerinden üretildi: `sqlite3 bridge-v1.db ".read v1.sql" ".read bridge-v1-data.sql"`. İçerik: proje `eski-fikir`, iki `research` işi (`approved` notlu, `failed` "Köprü yeniden başladı…"), 8 olay, Türkçe karakterli metinler; WAL kipinde (K1 gibi). `bridge/.gitattributes`'a `binary` satırı eklendi; test çıktısına kopyalanır, testler geçici dosyaya kopyalayıp açar.
- Testler: **257 yeşil** (128 → 257; artışın çoğu teori satırı: `PipelineTests` 40, `ProjectPhasesTests` 40+6, `JobTransitionsTests` 64). Yeni: `PipelineTests`, `ProjectPhasesTests`, `StageProfilesTests`, `MigrationTests` (8), `SqliteJobStoreTests`'e 11 test.
- Kullanıcının gerçek veritabanına (`%LOCALAPPDATA%\FounderOS\bridge.db`, v1) dokunulmadı; köprü bir sonraki açılışta onu v2'ye geçirecek.

## Görev 2 — plandan sapmalar

- `StageProfile` plandaki altı alana ek olarak `AllowedTools` ve `DisallowedTools` taşıyor (sona eklendi; plandaki konum sırası korunuyor). Neden: Görev 1'de bulunan geliştirici izin kuralları (`Bash(flutter *)`, `Bash(dart *)`; ret `Bash(flutter pub publish *)`, `Bash(dart pub publish *)`) aşama profilinden gelsin. Diğer aşamalarda `AllowedTools = Tools`, `DisallowedTools` boş. `merge`: ajan `kopru`, rol/çıktı/kapı `null`, araç listeleri boş, süre 30 dk.
- `jobs.project_id` artık `projects(id)`'ye yabancı anahtar (plan açıkça istemiyordu; geçişteki proje satırları bunu karşılıyor ve `foreign_key_check` ile doğrulanıyor).
- K1 yolu `POST /api/jobs` (Görev 5'te kalkacak) için karar: `CreateAsync` proje kaydı yoksa geçişteki kuralla açar (ad = kimlik, fikir = girdi), varsa dokunmaz. Ayrıca bu uç yalnız `research` aşamasını kabul eder; `scope` vb. "Bilinmeyen aşama." ile `400` (yeni aşamalar işçide henüz araştırma gibi koşardı).
- `Schema.sql`'deki `PRAGMA journal_mode = WAL` koda alındı (transaction içinde değiştirilemiyor); `IF NOT EXISTS`'ler kalktı (sürüm denetimi yerini aldı). v2 `jobs` tanımı `Schema.sql` ve `Migrations.cs`'de iki kez yazılı; aynı biçimde oldukları test ediliyor (`Fresh_database_is_created_at_v2_with_the_same_shape_as_a_migrated_one`).
- `CreateNextAsync` saat geri gitse bile yeni işin `created_at` değerini projenin son işinden küçük yazmaz (son iş sırası bozulmasın diye).
- `JobWorker` değişmedi (K1 davranışı: `research` → `WaitingGate`); Görev 4'e bırakıldı.

Sözleşmesi değişen K1 testleri: `JobTransitionsTests` (49 → 64 çift, `Running→Done` izinli), `JobEndpointsTests.Invalid_requests_are_400_with_turkish_message` (`scope` satırı eklendi), `Support/TempDb` (`CopyFixture`, `OpenRaw`), `Support/SlowReadStore` (yeni üyeler).

## Görev 1 sonuçları

Ayrıntı ve tablolar: `bridge/spike/K2.md`. Örnekler: `bridge/spike/samples/yalitim.jsonl`, `gelistirici.jsonl`, `disari-yazma.jsonl`.

- **Sabit komut eki (A24):** `--safe-mode --restricted --setting-sources "" --strict-mcp-config --disable-slash-commands`. `init` satırında hook yok, MCP 0, yalnız 4 yerleşik eklenti, skill ve komut 0; `apiKeySource: "none"`, abonelik girişi çalışıyor.
- **`Agent`/`ToolSearch` (A25):** `--tools "Read,Glob,Grep,WebSearch,WebFetch"` ile ikisi de `init.tools`'ta yok, çağrılmadı; araştırma yine sonuç verdi (2 `WebFetch`, ~16 sn).
- **Geliştirici izinleri:** araç adı `Bash`. Kurallar: `--tools "Read,Glob,Grep,Edit,Write,Bash"`, `--allowedTools "Read,Glob,Grep,Edit,Write,Bash(flutter *),Bash(dart *)"`, `--disallowedTools "Bash(flutter pub publish *),Bash(dart pub publish *)"`. Gerçek koşu Flutter projesini kurdu, test yazdı, `flutter analyze` ve `flutter test` yeşil. `publish` (argümansız da), `git add/commit/checkout/remote`, `mkdir`, `rm`, `npm`, `curl`, `powershell`, `..\` yönlendirmesi reddedildi.
- **Klasör dışına yazma (Review Focus 1):** seçilen bayraklarla `Write`/`Edit` "is outside" hatasıyla, Bash yönlendirmesi izin reddiyle durdu; `..\disari.txt` ve `C:\Windows\Temp\disari.txt` oluşmadı. **Durdurma kuralı tetiklenmedi.**
- **Köprü ölünce çocuk süreç (A23, Review Focus 2), Step 7:** köprü `bin\Debug\net8.0\FounderOs.Bridge.exe` olarak başlatıldı (`Bridge__Token` ve `Bridge__ProjectsRoot` kullanıcı ortam değişkenlerinden), `projectId: "k2-surec-deneme"` işi gönderildi, `claude.exe` çocuğu görüldü (komut satırında yeni bayraklar vardı), iş `running` iken `Stop-Process -Force` ile köprü öldürüldü: **çocuk `claude.exe` 148 ms içinde yok oldu**, torun süreç kalmadı. Köprü yeniden başlatılınca iş "Köprü yeniden başladı, koşu yarıda kaldı." ile `failed` oldu. Ardından ikinci bir iş ("İki cümleyle Ankara'yı anlat.") yeni komut satırıyla uçtan uca koştu ve `waitingGate` ile bitti (boş `--setting-sources ""` argümanı .NET'ten doğru geçiyor). Köprü durduruldu; açık köprü ya da `claude` süreci bırakılmadı.
- Testler: 128 yeşil (125 + 3 yeni).

## Plandan sapmalar

- **Yalıtım bayrak kümesi plandakinden geniş:** plandaki `--safe-mode --strict-mcp-config` yerine `--safe-mode --restricted --setting-sources "" --strict-mcp-config --disable-slash-commands`. Neden: (1) `--safe-mode` tek başına 20 skill ve 56 komutu bırakıyor, eklenti listesi `init`'te görünüyor; (2) `--restricted` olmadan geliştirici `Write` aracıyla `..\disari.txt` ve `C:\Windows\Temp\disari.txt` dosyalarını **yazabildi** (karşılaştırma denemesi; iki dosya hemen silindi). `--restricted` `claude --help`'te bulunan, planda adı geçmeyen bir bayrak; plan "Görev 1 makinede doğrular, seçilen bayrak kümesi sabit komut eki olur" dediği için eklendi. (3) `--setting-sources ""` kullanıcının `~/.claude/settings.json` izinlerinin ve proje klasörüne yazılabilecek `.claude/settings.json` dosyasının koşuya girmesini engelliyor.
- Step 4 rol dosyasıyla koşulduğunda geliştirici araç çağırmadan reddetti; teknik ölçüm için aynı bayraklarla nötr bir sistem istemiyle yeniden koşuldu (K1'deki `hata.jsonl` gibi). `disari-yazma.jsonl` nötr koşudur.
- Step 3'teki gerçek geliştirici koşusu `git` ya da başka komut denemedi; ret davranışı aynı bayrak ve kurallarla iki ayrı izin denemesiyle ölçüldü (sonuçlar `K2.md` tablosunda; örnek dosyası olarak kaydedilmedi).
- `yalitim.jsonl` plandaki bayraklarla değil seçilen bayrak kümesiyle alındı; plandaki kümenin `init` karşılaştırması `K2.md` tablosunda.
- Step 7'de köprü `dotnet run` yerine derlenmiş `FounderOs.Bridge.exe` ile başlatıldı (öldürülen süreç doğrudan köprü olsun diye). İş, kullanıcının gerçek veritabanına ve `ProjectsRoot` altına `k2-surec-deneme` projesi olarak yazıldı (K1 Görev 7'deki gibi); iki iş: biri `failed` (kurtarma), biri `waitingGate`.
- Sözleşmesi değişen test: `ClaudeCliRunnerTests.Arguments_are_the_fixed_command` (yeni bayraklar, `--tools`, `--disallowedTools` yokluğu). `JobWorkerTests.Runner_receives_turkish_prompt_tools_and_system_prompt`'a `Tools` ve boş `DisallowedTools` denetimi eklendi. Yeni: `Tools_and_allowed_rules_come_from_separate_lists_and_disallowed_is_written_when_present`, `ChildProcessJobTests` (2 test).
- `ClaudeCliRunner` artık `IDisposable` (Job Object tutamacını DI kapanışta kapatır). `ChildProcessJob.Add` bitmiş süreçte bir şey yapmaz; canlı süreç eklenemezse `Win32Exception` atar, koşucu bunu uyarı olarak günlüğe yazar ve koşuyu sürdürür.

## Sorunlar

Çözülen:
- A23: köprü sert ölünce çocuk `claude` yaşıyordu → Job Object (`JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`) ile 148 ms'de ölüyor.
- A24: kullanıcı eklenti/hook/MCP sızması → yalıtım bayrakları.
- A25: `Agent`/`ToolSearch` → `--tools` ile koşuda yoklar.

Açık: yok.

Görev 2: sorun çıkmadı (testler ilk uygulamada yeşil; kırmızı aşaması derleme hatasıyla görüldü).

Görev 4: sorun çıkmadı (kırmızı derleme hatasıyla görüldü; uygulamadan sonra 319 test ilk koşuda ve iki tekrarda yeşil).

Görev 5: `POST /api/jobs` kaldırılınca `404` yerine `405 Method Not Allowed` döndü (aynı yolda `GET` eşli) — açık `404` eşlemesiyle çözüldü. Açık sorun yok.

## Ertelenen bulgular

- **(Görev 5) Kirli ağaçta `retry`:** uç `201` döner, yeni iş hemen "commit edilmemiş değişiklik var" ile düşer; köprünün ağacı temizleme ya da kirli değişiklikleri saklama seçeneği yok. Telefondan çözülemez; elle `git` gerekir. Sık görülürse `retry` öncesi ağaç denetimi (`409` + açıklayıcı ileti) ya da köprünün araştırma/kapsam çıktısını yeniden commit etmesi düşünülebilir.
- **(Görev 5) Proje akışı canlı olayda depoyu okur:** projeye ait her yeni olay abone başına bir `ReadProjectEventsAsync` sorgusu yapar. Tek kullanıcı ve birkaç abone için önemsiz.
- **(Görev 5) `IJobStore.CreateAsync`:** API'den kalktı, arayüzde test kolaylığı için duruyor. Kaldırılırsa depo/olay testleri `CreateProjectAsync`'e taşınmalı.
- **(Görev 5) Proje oluşturma kilidi süreç içi:** aynı makinede iki köprü aynı veritabanı ve `ProjectsRoot` ile koşarsa kilit korumaz (K1'den beri tek köprü varsayımı).
- **(Görev 5) Silinmiş proje klasörü:** kayıt var, klasör yoksa yeni iş "Proje klasörü bulunamadı ya da git deposu değil." ile düşer; `retry` aynı sonucu verir. Klasörü yeniden kurma ucu yok.

- **(Görev 4) Şablonun `.gitignore`'u Flutter çıktısını dışlamıyor:** `bridge/templates/proje/.gitignore` yalnız `.env` ve `*.local` içeriyor. Geliştirici `flutter create`/`flutter test` çalıştırınca `build/`, `.dart_tool/` gibi klasörler oluşur ve köprü `feat: ilk özellik` commit'ine (`git add -A`) bunları da alır; `degisiklik.patch` de şişer (`flutter create` kendi `.gitignore`'unu proje kökü yerine alt klasöre yazarsa). Şablon mimarın; Görev 6'daki gerçek koşudan önce bakılmalı.
- **(Görev 4) Araştırma/kapsam çıktısı yazıldıktan sonra commit git hatası verirse** dosya commit'lenmeden kalır; iş `failed` olur ve aynı projede sonraki aşama ya da `retry` "commit edilmemiş değişiklik var" ile durur. Elle `git` gerekir. Seyrek; Görev 5'in `retry`'ı için not.
- **(Görev 4) Reddedilen inceleme:** `review` `rejected` olunca klasör geliştirme dalında kalır (ağaç temiz). Sonraki bir `research`/`scope` işi temiz ağaçta kendisi `main`'e geçer; başka bir şey gerekmiyor ama klasörü elle açan kişi dalı görür.
- **(Görev 4) Birleştirme iptal edilemez:** iptal yalnız birleştirme başlamadan önce görülür; `git merge` başladıktan sonra iş `done` olur.
- **(Görev 4) Ajanın `cikti/` dosyaları:** ajan (geliştirici) `cikti/` altına kendisi bir şey yazarsa `feat` commit'ine girer; aynı adlı çıktı dosyasını köprü üzerine yazar.

- **(Görev 3) `CheckoutAsync` kirli ağaçta:** `git switch` çakışmayan yerel değişiklikleri yeni dala taşır, çakışanda hata verir. Görev 4 `develop` hata/iptal yolunda önce `CommitAllAsync("wip: …")` yaptığı için `main`'e sızma beklenmez; yine de işçi aşama başında `IsCleanAsync` denetlemeli (plan `research`/`scope` için bunu istiyor).
- **(Görev 3) Uzun yollar:** Flutter projelerinde Windows'un 260 karakter sınırına takılan dosya olursa `git add` hata verebilir; `core.longpaths=true` eklenmedi. `ProjectsRoot` kısa (`C:\FounderOS\projeler`) olduğu için şimdilik sorun beklenmez.
- **(Görev 3) Git yokluğu açılışta denetlenmiyor:** `git` kurulu değilse ilk proje oluşturmada "git başlatılamadı" `GitException`'ı çıkar; `Validate()` `git`'i aramıyor.

- **(Görev 2) `GlobalId` = `events.rowid`:** SQLite, açık `INTEGER PRIMARY KEY`'i olmayan tablolarda `VACUUM` sırasında rowid'leri yeniden numaralayabilir. Olaylar silinmediği ve köprü `VACUUM` çalıştırmadığı için şimdilik sorun değil; ileride `events`'e açık bir `id INTEGER PRIMARY KEY` eklenirse bu güvenceye bağlanır (tablo yeniden kurulup tetikleyiciler yeniden yazılmalı).
- **(Görev 2) Geçişte ad = kimlik:** v1'den gelen projelerin adı kimlikleri (`k2-surec-deneme` gibi); arayüzde okunaklı ad gerekirse elle düzeltme ya da ad değiştirme ucu gerekir.
- **(Görev 2) Geçişte yedek yok:** v1→v2 tek transaction'da; başarısız olursa geri alınır, ama dosya yedeği alınmıyor. Gerçek veritabanı küçük olduğu için açılışta `bridge.db.v1.bak` kopyası alınması istenirse kolay eklenir.

- **Salt-okunur komutlar kuralsız izinli:** `git status`, `git log` benzeri, `ls`, `cat`, `echo`, `which`, `head`/`tail` geliştiricide `--allowedTools`'ta olmadan çalışıyor (Claude Code bunları güvenli sayıyor). Klasör dışını okuma (`cat ../x`) ve yazma reddedildi. Plan "`git` reddedilir" diyor; yazan `git` komutları reddediliyor, okuyanlar değil. Görev 4'te ajanın `git status` görmesi sorun mu, mimar karar versin.
- `flutter *` kuralı her `flutter` alt komutunu açıyor (`flutter pub add`, `flutter pub get` ağa çıkar, `flutter create` vb.). Plan bunu istiyor; paket ekleme yasağı yalnız rol dosyasında.
- Hiçbir yalıtım kipinde çalışma klasöründeki `AGENTS.md` sistem istemine kendiliğinden girmiyor; rollerin onu `Read` ile okuması gerekiyor (geliştirici koşusu ilk komutta okudu).
- `Bash` aracı Git Bash'e dayanıyor. Git Bash olmayan bir makinede araç adı farklı olabilir (`PowerShell`); şimdilik yalnız bu makine.
- Süreç başlatıldıktan sonra Job Object'e ekleniyor; arada çok kısa bir an var (çocuğun o an torun başlatması pratikte beklenmez). Askıda başlatma (`CREATE_SUSPENDED`) .NET `Process` ile mümkün değil.

## İlyas'tan beklenen

- Görev 5: yok. Bilgin olsun: K1'in `POST /api/jobs` ucu kalktı; iş artık `POST /api/projects` ile açılıyor. `bridge/README.md` hâlâ eski ucu anlatıyor, Görev 6 güncelleyecek. `ProjectsRoot` altında K1'den kalma klasörlerle aynı kimlikte proje açılamaz (`409 "Proje klasörü zaten var."`).

- Görev 4: yok. Bilgin olsun: Görev 5'e dek köprü çalıştırılırsa `POST /api/jobs` ile açılan iş araştırmadan sonra kendiliğinden kapsama geçer; kapsam onayından sonraki aşama ancak köprü yeniden açılınca başlar (karar ucu Görev 5'te zinciri ilerletecek). K1'den kalma `k2-surec-deneme` klasörü git deposu olmadığından orada yeni iş "Proje klasörü bulunamadı ya da git deposu değil." ile düşer.
- Görev 3: yok.
- Görev 2: yok. Bilgin olsun: köprü bir sonraki açılışta `%LOCALAPPDATA%\FounderOS\bridge.db` dosyasını v2'ye geçirecek (eski işler ve olaylar korunur; geri dönüş için önceden elle kopya almak istersen köprüyü başlatmadan önce al).
- Görev 1: yok. İstersen `C:\FounderOS\projeler\k2-surec-deneme` deneme klasörünü ve veritabanındaki iki deneme işini silebilirsin; zararsızlar.

## Mimara sorular

1. Salt-okunur `git` komutları (`git status`, `git log`, `git diff`) geliştiricide izinli kalabilir mi, yoksa `--disallowedTools`'a `Bash(git *)` eklensin mi? (Eklenirse `flutter --version && git status` gibi bileşik komutların da reddedilmesi beklenir; bu denenmedi.)
2. `--restricted` sabit komuta eklendi (klasör dışına yazmayı yalnız o durduruyor). `bridge/AGENTS.md` kural 10 ve plan Global Constraints'teki bayrak listesi buna göre güncellensin mi?
3. (Görev 2) `POST /api/jobs` Görev 5'e dek yalnız `research` kabul ediyor ve eksik proje kaydını kendisi açıyor. Uygun mu, yoksa Görev 5'ten önce de kapatılsın mı?
4. (Görev 2) `jobs.project_id → projects(id)` yabancı anahtarı eklendi. Plan bunu açıkça istemiyordu; kalsın mı?
5. (Görev 3) Proje depolarında `core.autocrlf=false` (dosya diskte nasılsa depoda öyle) seçildi. Proje deposuna bir `.gitattributes` (`* text=auto eol=lf`) koymak istenirse bu şablonun (`bridge/templates/proje/`) işi; eklensin mi?
6. (Görev 3) Commit kimliği makinede tanımlıysa makinenin kimliği (`aktasilyas`) kullanılıyor; köprünün attığı commit'lerin her zaman "Founder OS" kimliğiyle ayırt edilmesi istenir mi?
7. (Görev 4) Şablonun `.gitignore`'una Flutter çıktıları (`build/`, `.dart_tool/`, `.flutter-plugins*`, `*.iml`, `.idea/`) eklensin mi? Eklenmezse ilk `feat` commit'i ve `degisiklik.patch` derleme çıktısı taşıyabilir.
8. (Görev 4) İskele kararı: işçi klasör açmıyor, klasör yoksa ya da git deposu değilse işi düşürüyor; klasörü proje oluşturma (Görev 5 `POST /api/projects`, geçici olarak K1 `POST /api/jobs`) açıyor. Uygun mu?
9. (Görev 4) `research`/`scope` başka bir dalda temiz ağaç bulursa `main`'e geçiyor (plan "main'de olmalı" diyordu; düşürmek yerine geçmek seçildi). Uygun mu?
10. (Görev 5) `GET /api/projects` listesi `jobs` taşımıyor (özet); K3 listede iş ayrıntısı isterse eklenir. Uygun mu?
11. (Görev 5) Kirli ağaçta `retry` `201` dönüp yeni işin hemen düşmesine izin veriyor. Uçta önceden denetleyip `409` ile açıklamak mı istenir?
12. (Görev 5) `POST /api/jobs` için gövdeli `404` ("İş doğrudan açılamaz; proje oluşturun …") uygun mu, yoksa gövdesiz `404` mü?
