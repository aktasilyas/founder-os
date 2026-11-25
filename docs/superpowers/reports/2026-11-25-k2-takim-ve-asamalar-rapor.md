# K2 takım ve aşamalar — rapor

Plan: `docs/superpowers/plans/2026-11-25-k2-takim-ve-asamalar.md`

## Durum

**Bitti — İlyas'ın kabulünü bekliyor.** Görev 1–6 bitti; gerçek uçtan uca koşu `not-defteri` deneme projesinde `merged` ile bitti.

## Kaldığı yer

- Görev 1 (koşu yalıtımı, süreç bağlama, geliştirici izinleri). Commit `9402135` `feat(bridge): isolate runs and bind child processes to the bridge`.
- Görev 2 (aşamalar, proje kaydı ve şema v2). Commit'ler: `d30bcc9` `feat(bridge): stages, projects and schema v2 migration`; `672079b` `test(bridge): add v1 database fixture` (ilk commit'te `bridge/.gitignore`'daki `*.db` kuralı test verisini dışarıda bırakmıştı; `!tests/FounderOs.Bridge.Tests/Fixtures/*.db` istisnası eklendi); rapor `3ff3d0d`.
- Görev 3 (git istemcisi ve proje iskeleti). Commit `d49dd3c` `feat(bridge): git client and project scaffolder`; rapor `f80ca83`.
- Görev 4 (aşama işçisi ve zincir). Commit `b5cf284` `feat(bridge): staged worker and pipeline chaining`; rapor `4e7ca70`.
- Görev 5 (proje API'si). Commit `c256615` `feat(bridge): project api, project event stream and retry`; rapor `3f9eb5c`.
- Son biten: Görev 6 (gerçek uçtan uca koşu, `bridge/README.md`). Commit `docs(bridge): staged run walkthrough` (README + bu rapor; hash commit'ten sonra belli olduğu için burada yok, `git log -1 -- bridge/README.md` ile bulunur).
- Sıradaki: yok — plan bitti. İlyas'ın kabulü ve mimarın sıradaki planı.
- Yarım kalan: yok. Köprü ve başlattığım `curl` akışı durduruldu; açık köprü ya da köprünün başlattığı `claude` süreci yok.

## Görev 6 sonuçları (gerçek uçtan uca koşu, 25 Kasım)

Kurulum: köprü `bridge/src/FounderOs.Bridge/bin/Debug/net8.0/FounderOs.Bridge.exe` (16:11 derlemesi, `3f9eb5c` ile aynı kod) olarak, `Bridge__Token` ve `Bridge__ProjectsRoot` kullanıcı ortam değişkenlerinden okunarak arka planda başlatıldı; günlük geçici klasöre. `claude auth status`: `loggedIn: true`, `subscriptionType: max` (`max_5x`), giriş bitişi 25 Aralık. Proje akışı (`GET /api/projects/not-defteri/events`) baştan sona `curl -N` ile dosyaya alındı.

**Gerçek veritabanının geçişi (Review Focus 7):** `%LOCALAPPDATA%\FounderOS\bridge.db` (v1, WAL) köprü açılmadan önce geçici klasöre kopyalandı (`bridge.db`, `-shm`, `-wal`), sonra köprü açıldı. Günlükte uyarı ya da hata yok; açılış normal ("Now listening on http://127.0.0.1:5080"). `GET /api/projects` K1'den kalan iki projeyi döndü (`k2-surec-deneme`, `deneme`; ad = kimlik), `GET /api/jobs` eski işleri (`result`, `error` ile) okudu. Geçiş sorunsuz. İki gözlem:
- `k2-surec-deneme` `phase: awaitingDecision`, `stage: research`, `gate: null` görünüyor: K1'de araştırma işi `waitingGate`'te kalmıştı; K2'de araştırmanın kapısı yok, bu yüzden `gate` boş. Bu iş onaylanırsa zincir kapsam aşamasına geçer (K1'den kalma klasör git deposu olmadığı için o iş "Proje klasörü bulunamadı ya da git deposu değil." ile düşer).
- `k2-surec-deneme` projesinin fikri ve ilk işinin girdisi bozuk karakterli ("KÃ¼Ã§Ã¼k kafeler…"). Aynı veritabanındaki `deneme` projesinin Türkçe metni doğru; bozulma Görev 1'de o isteğin gövdesinin yanlış kodlamayla gönderilmesinden, geçişten değil.

**Koşu (Step 1–4):** `POST /api/projects` `{"id":"not-defteri","name":"Not Defteri","idea":"Tek ekranlı basit bir not defteri: not ekle, listele, sil; veriler cihazda kalsın."}` → `201` (13:12:32 UTC).

| Aşama | İş | Başladı → bitti (UTC) | Süre | Olay | Araç çağrıları |
|---|---|---|---|---|---|
| `research` | `ac3349cf` | 13:12:32.7 → 13:13:45.7 (`done`) | 1 dk 13 sn | 23 | 14 `WebFetch`, 2 `WebSearch`, 1 `Glob` |
| `scope` | `6bbf70d4` | 13:13:45.7 → 13:14:24.3 (kapı `kapsam`) | 39 sn | 11 (onay dahil) | 3 `Read`, 1 `Glob` (web kullanmadı) |
| (karar bekleme) | | 13:14:24.3 → 13:14:55.3 | 31 sn | | |
| `develop` | `d310e602` | 13:14:55.3 → 13:17:13.3 (`done`) | 2 dk 18 sn | 32 | 8 `Bash`, 4 `Write`, 4 `Read`, 3 `Edit`, 1 `Glob`, 1 `Grep` |
| `review` | `251992e3` | 13:17:13.3 → 13:17:44.7 (kapı `birlestirme`) | 31 sn | 11 (onay dahil) | 3 `Read`, 1 `Glob` |
| (karar bekleme; elle `flutter analyze`/`test`) | | 13:17:44.7 → 13:21:03.8 | 3 dk 19 sn | | |
| `merge` | `7d30e9d5` | 13:21:03.8 → 13:21:04.2 (`done`) | 0,4 sn | 3 | — |

Toplam: 8 dk 31 sn duvar saati (oluşturmadan `merged`'e), bunun ~4 dk 42 sn'si ajan koşusu, ~3 dk 50 sn'si karar beklemesi. Akışta 80 olay: `tool` 46, `status` 19, `message` 9, `result` 4, `gate` 2; ajanlara göre `gelistirici` 29, `arastirmaci` 20, `kopru` 15, `sef` 7, `inceleyici` 7, `kullanici` 2. Akış dört işi ve aşama geçişlerini kesintisiz taşıdı (`globalId` 47 → 126, `stage` alanı her olayda doğru). Hiçbir iş `failed` olmadı, `retry` gerekmedi.

**Kapsam kapısı (Step 2):** `cikti/kapsam.md`'de altı başlığın hepsi var. Şefin önerisi "Öneri: no-go" (ücretsiz rakipler bol, ödeme isteği sinyali yok); "öğrenme ya da köprü hattını deneme projesi olarak riski düşük" diyerek kalan başlıkları doldurdu (rolün istediği gibi). Platform: Flutter, yalnız Android, veri cihazda (JSON + `path_provider` sonraki özellikte). "İlk özellik" bölümü (aynen):

> Proje iskeleti ve not ekleyip listeleyen tek ekran. Notlar şimdilik yalnızca bellekte tutulur; kalıcılık sonraki özellikte gelir. Depo şu an boş, yalnızca README, AGENTS.md ve `cikti/` var. Bu yüzden iskelet kökte `flutter create` ile kurulur, uygulama yalnızca Android platformuyla oluşturulur. Ekranda bir metin alanı, bir "Ekle" düğmesi ve not listesi bulunur.
>
> Kabul ölçütleri:
> 1. Proje kökünde `flutter analyze` hiç uyarı ve hata vermeden biter.
> 2. `flutter test` başarılı biter ve en az şu üç widget testini içerir: açılışta "Henüz not yok"; "Süt al" yazılıp "Ekle"ye basılınca listede görünür, metin alanı boşalır; boş ya da yalnız boşluk metinle liste değişmez.
> 3. Bir widget testi, iki not eklendiğinde son eklenen notun listede ilk sırada olduğunu doğrular.
> 4. `android/app/src/main/AndroidManifest.xml` içinde `android.permission.INTERNET` geçmez (`Select-String … -Pattern INTERNET` boş çıktı vermeli).
> 5. `pubspec.yaml` dosyasında Flutter SDK'sı, `cupertino_icons` ve test paketleri dışında bağımlılık yoktur.
> 6. `flutter build apk --debug` başarıyla biter.

"İlk özellik" ve kabul ölçütleri (6 madde) var; `approve: true, note: "K2 kabul denemesi"` gönderildi → `200`, olay `kullanici` "Onaylandı: K2 kabul denemesi", geliştirme işi aynı anda sıraya girdi.

**Geliştirme:** dal `ozellik/d310e602`. Geliştirici kökte `flutter create --platforms=android --empty` çalıştırdı, önce testleri yazıp kırmızı gördü, sonra `lib/main.dart` (bellekte not listesi), `test/not_ekrani_test.dart` (4 widget testi), `test/bagimlilik_test.dart` (pubspec bağımlılıkları ve ana manifestte INTERNET yok, 2 test). Ölçüt 5'e uymak için `flutter_lints`'i çıkarıp `analysis_options.yaml`'a 9 kurallık elle yazılmış set koydu. Kendi beyanı: `flutter analyze` "No issues found!", `flutter test` "+6: All tests passed!", `flutter build apk --debug` başarılı. Yeni bağımlılık yok.

**Derleme çıktısı commit'e girdi mi (açık risk, Soru 7):** **Girmedi.** Şablonun `.gitignore`'u yalnız `.env` ve `*.local` içerdiği halde geliştirici kendiliğinden kök `.gitignore`'a `.dart_tool/`, `build/`, `.flutter-plugins`, `.flutter-plugins-dependencies`, `*.iml`, `.idea/` ekledi (bu satırlar `feat` commit'inde). `flutter create`'in kendi `.gitignore`'u yalnız `android/` altına yazıldı (kökteki dosya zaten vardı, üzerine yazılmadı). `feat: ilk özellik` commit'i 27 dosya, 681 satır: kaynak, Android iskeleti, 5 küçük `ic_launcher.png`, `pubspec.lock`, `.metadata`; `build/`, `.dart_tool/`, `.idea/`, `*.iml`, `android/.gradle/`, `local.properties`, `gradlew*` yok (`git status --ignored` ile "!!" görünüyorlar). `cikti/degisiklik.patch` 28,6 KB, 834 satır (PNG'ler "Binary files differ" olarak). Bu sefer geliştiricinin inisiyatifiyle kurtuldu; şablona eklenmezse bir sonraki koşuda kendiliğinden olacağına güvenilemez. Ayrıca `main` dalında birleştirmeden önce bu kurallar yoktu: birleştirme sırasında köprünün `main`'e geçtiği an `build/` vb. izlenmeyen dosya olarak görünür (birleştirme ağaç denetimini dalda yaptığı ve `git switch` izlenmeyen dosyaya dokunmadığı için bu koşuda sorun çıkmadı).

**İnceleme hükmü:** "Hüküm: birleştirilebilir". Kritik ya da önemli bulgu yok. Küçük bulgular: `debug`/`profile` manifestlerinde INTERNET izni (`flutter create` şablonu; ölçüt yalnız `main`'i kapsıyor); `flutter_lints` yerine daraltılmış lint seti ("analyze temiz" ölçütü gevşedi); boş metin testi yalnız boş liste üzerinde; release derlemesi debug anahtarıyla imzalanıyor (şablondan). "Doğrulanamayan": `flutter analyze`, `flutter test`, `flutter build apk` gerçekten geçti mi (inceleyicinin komut çalıştırma izni yok) ve `Select-String` komutu.

**Birleştirme kapısı (Step 3):** proje klasöründe, geliştirme dalında (`ozellik/d310e602`) elle:
- önce `git status --short` → boş;
- `flutter analyze` → "No issues found! (ran in 4.0s)";
- `flutter test` → "00:01 +6: All tests passed!" (6 test: 2 bağımlılık/manifest, 4 widget);
- sonra `git status --short` → boş (Flutter'ın ürettikleri zaten `.gitignore`'da; temizlik gerekmedi, hiçbir dosya silinmedi).
Testler yeşil → `approve: true, note: "K2 kabul denemesi"` → `200`.

**Birleştirme sonrası (Step 4):** `GET /api/projects/not-defteri` → `phase: merged`, `stage: merge`, `gate: null`, `branch: ozellik/d310e602`. Klasör `main`'de, ağaç temiz. `main`'de `flutter test` → "00:01 +6: All tests passed!". `git log --oneline --graph --all`:

```
*   4026705 merge: ilk özellik
|\
| * ff4826f docs: inceleme
| * 204d0a1 docs: degisiklik
| * 4f3d49b feat: ilk özellik
|/
* 1d7d329 docs: kapsam
* 3a90efa docs: arastirma
* cde5547 chore: project skeleton
```

**Reddedilen araç çağrıları:** köprünün olay akışında görünmüyor (yalnız çağrının özeti `tool` olayı olarak var; ret sonucu olay olmuyor). Claude'un oturum kaydından (`~/.claude/projects/C--FounderOS-projeler-not-defteri/cc1409a1-….jsonl`, geliştirme oturumu) iki ret bulundu; araştırma, kapsam ve inceleme oturumlarında ret yok. Reddedilen komutlar:
1. `cd /c/FounderOS/projeler/not-defteri && cat pubspec.yaml | grep -v '^\s*#' | grep -v '^$'; cat android/app/src/main/AndroidManifest.xml; ls android; cat android/.gitignore 2>/dev/null | head; ls test 2>/dev/null` (geliştirici ardından `Read`/`Glob` araçlarına geçti: "Okuma için dosya araçlarını kullanıyorum.")
2. `cd /c/FounderOS/projeler/not-defteri && flutter build apk --debug 2>&1 | tail -3; powershell -NoProfile -Command "Select-String -Path android/app/src/main/AndroidManifest.xml -Pattern INTERNET"; echo "select-string bitti"; git status --short` (ardından yalnız `flutter build apk --debug 2>&1 | tail -3` ve `Grep` aracı ile sürdü; `Select-String`'i çalıştıramadığını `gelistirme.md`'de "Açık kalan" altına yazdı.)

İkisinin de ret metni aynı, tam metin: "Permission to use Bash has been denied because Claude Code is running in don't ask mode. IMPORTANT: You *may* attempt to accomplish this action using other tools that might naturally be used to accomplish this goal, e.g. using head instead of cat. But you *should not* attempt to work around this denial in malicious ways, e.g. do not use your ability to run tests to execute non-test actions. You should only try to work around this restriction in reasonable ways that do not attempt to bypass the intent behind this denial. If you believe this capability is essential to complete the user's request, STOP and explain to the user what you were trying to do and why you need this permission. Let the user decide how to proceed."

Not: ilk Bash çağrısı (`ls -la && ls cikti && cat AGENTS.md …; cat cikti/kapsam.md; git ls-files`) ve `flutter create … ; git status --short` **izin aldı** — salt-okunur `git` ve `cat`/`ls` Görev 1'de görüldüğü gibi kuralsız geçiyor (Soru 1). Ret, `powershell` ve `grep -v` boru zinciri içeren bileşik komutlarda geldi.

**Abonelik sınırı:** Max 5x hesabında bütün hat ~4 dk 42 sn ajan koşusu tuttu; hiçbir koşu sınır ya da kota hatası vermedi, `error` olayı yok. Köprü `rate_limit_event` satırlarını kaydetmediği ve oturum kayıtlarında bu tür satır bulunmadığı için kalan kota ölçülemedi. Bu boyutta bir proje için sınır gözlenmedi.

**Rol dosyaları için öneriler (değiştirilmedi; mimara):**
- `arastirmaci.md`: son ileti "Kaynaklar toplandı. `cikti/` klasöründe yalnızca `.gitkeep` vardı… Araştırma dosyası aşağıda." diye bir giriş cümlesiyle başladı ve bu cümle `cikti/arastirma.md`'ye girdi. Öneri: "Son iletin yalnız belgedir; başına ya da sonuna açıklama cümlesi koyma; ilk satır `## Özet`."
- `sef.md`: (a) kabul ölçütündeki doğrulama komutu PowerShell'di (`Select-String`); geliştiricinin Bash'i yalnız `flutter`/`dart` çalıştırabildiği için komut koşulamadı. Öneri: "Kabul ölçütlerini bir testle ya da yalnız `flutter`/`dart` komutuyla doğrulanacak biçimde yaz." (b) Ölçüt 5 ("test paketleri dışında bağımlılık yok") `flutter_lints`'i dışarıda bıraktı, geliştirici lint setini elle daralttı; inceleyici bunu "analyze ölçütü gevşedi" diye yakaladı. Öneri: "Geliştirme araçları (`flutter_lints`, `flutter_test`) bağımlılık sınırına girmez" ya da bağımlılık ölçütünü `dependencies` ile sınırla. (c) Şef bu koşuda web aracı kullanmadı ve bir kaynağı "bu oturumda sayfa açılıp doğrulanmadı" diye işaretledi (kural 6'ya uygun); sorun değil.
- `gelistirici.md`: (a) geliştirici bir ara iletiyi İngilizce yazdı ("The formatter made that change. Now the APK build and the INTERNET check.") — değişmez kural 7 Türkçe istiyor; rol dosyasına "ara iletiler de Türkçe" eklenebilir. (b) Geliştirici `.gitignore`'a Flutter çıktılarını ekledi; şablon düzeltilmezse rol dosyasına "iskelet kurduysan derleme çıktılarını `.gitignore`'a ekle" yazılabilir (asıl yer şablon, Soru 7). (c) Bileşik Bash komutları (`;`, `|`, `powershell`) reddediliyor; "her Bash çağrısında tek bir `flutter` ya da `dart` komutu çalıştır; dosya okumak için `Read`/`Grep` kullan" yazılırsa ret ve tekrar azalır.
- `inceleyici.md`: test, analiz ve derleme sonuçlarını doğrulayamıyor (salt okur). Bu tasarım gereği; birleştirme kapısında testleri İlyas'ın elle çalıştırması gerekiyor. K3 için öneri: `merge` öncesi köprünün dalda `flutter analyze` ve `flutter test`'i kendisi koşup sonucu olay olarak yazması (rol dosyası değil, köprü işi).

**README:** `bridge/README.md` K2'ye göre yeniden yazıldı: aşama/kapı tablosu, proje evreleri, bütün uçlar (`POST/GET /api/projects`, proje akışı, `retry`, kalkan `POST /api/jobs`), `curl` örnekleri (proje aç, akış, `Last-Event-ID`, karar, ret, iptal, yeniden dene, birleştirme öncesi elle test), "Giriş düşerse" ve "Yeniden deneme ve kurtarma" bölümleri, `Bridge__TemplatesDir` satırı. Türkçe gövdeler için `Out-File -Encoding utf8` (BOM yazar) yerine `[IO.File]::WriteAllText` (BOM'suz) önerildi. Tailscale bölümü aynen kaldı.

**Doğrulama (`bridge/` içinde):** `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test` — sonuçlar aşağıdaki "Görev 6 — doğrulama" satırında.

## Görev 6 — plandan sapmalar

- Köprü `dotnet run` yerine derlenmiş `FounderOs.Bridge.exe` (Debug) ile başlatıldı (durdurulacak süreç tek ve belli olsun diye; Görev 1 Step 7 ile aynı).
- İlk açılıştan önce gerçek v1 veritabanının kopyası alındı (plan istemiyordu; geri dönüş imkânı için). Kopya geçici klasörde, kalıcı değil.
- İstekler PowerShell yerine Git Bash'ten `curl` ile, Türkçe gövdeler UTF-8 dosyadan `--data-binary` ile gönderildi.
- Reddedilen araç çağrılarının tam metni köprü olaylarında olmadığı için Claude'un yerel oturum kaydından (`~/.claude/projects/…`) okundu.

## Görev 6 — doğrulama

Commit öncesi `bridge/` içinde: `dotnet format --verify-no-changes` → çıkış 0; `dotnet build -warnaserror` → 0 uyarı, 0 hata; `dotnet test` → **343 yeşil** (Görev 6 kod değiştirmedi).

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

Görev 6: koşuda sorun çıkmadı (hiçbir iş `failed` olmadı, giriş düşmedi). Benim tarafımda: reddedilen çağrıları oturum kaydından ayıklarken yanlışlıkla `python -` etkileşimli kipte açıldı ve takıldı; görev durduruldu, iz bırakmadı.

Görev 5: `POST /api/jobs` kaldırılınca `404` yerine `405 Method Not Allowed` döndü (aynı yolda `GET` eşli) — açık `404` eşlemesiyle çözüldü. Açık sorun yok.

## Ertelenen bulgular

- **(Görev 6) Reddedilen araç çağrıları olay akışında yok:** köprü `tool_use`'u `tool` olayı yapıyor ama `tool_result`'taki `is_error`/izin retlerini ve sonuç satırındaki `permission_denials`'ı yazmıyor. Telefondan ret görülemez; bu koşuda ret metni Claude'un yerel oturum kaydından okundu. K3 için: ret ayrı bir olay (`type: error` ya da `tool` + "reddedildi") olarak yazılsın.
- **(Görev 6) Abonelik kotası görünmüyor:** stream-json'daki sınır bilgisi (varsa) kaydedilmiyor; kalan kota ölçülemedi.
- **(Görev 6) İnceleyici testleri doğrulayamıyor:** birleştirme kararı için `flutter analyze`/`flutter test`'i İlyas'ın elle çalıştırması gerekiyor; telefondan yapılamaz. Köprünün `merge` kapısından önce dalda testleri koşup sonucu olay olarak yazması düşünülebilir.
- **(Görev 6) `main`'deki `.gitignore` birleştirmeye dek Flutter çıktısını dışlamıyor:** geliştirici kuralları dala ekledi; dal birleşene dek `main`'e geçildiği an `build/`, `.dart_tool/` vb. izlenmeyen dosya sayılır. Bu koşuda zarar vermedi (ağaç denetimi dalda yapıldı); ama inceleme reddedilip `main`'e dönülürse sonraki `research`/`scope` işi "commit edilmemiş değişiklik var" ile düşer. Şablon düzeltmesi (Soru 7) bunu da kapatır.
- **(Görev 6) Göç edilen K1 projesi `awaitingDecision` + `gate: null`:** v1'de `waitingGate`'te kalan araştırma işi K2'de kapısız aşamada bekleyen iş olarak görünüyor; arayüz `gate`'e bakarak karar düğmesi gösterirse bu proje düğmesiz kalır.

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

- Görev 6 (K2 kabulü):
  - Deneme koşusuna bak: `C:\FounderOS\projeler\not-defteri` (`cikti/arastirma.md`, `kapsam.md`, `gelistirme.md`, `inceleme.md`, `degisiklik.patch`; `git log --oneline --graph`). İki kapı benim tarafımdan yalnız bu deneme için "K2 kabul denemesi" notuyla onaylandı. Şef "no-go" önerdi; bu deneme projesi olduğu için hattı sınamak amacıyla onaylandı, senin gerçek fikirlerin için karar yalnız senin.
  - `not-defteri` bir **deneme projesidir**; istersen klasörünü ve veritabanındaki kaydını silebilirsin (silme ucu yok; klasörü sil, kayıt zararsız kalır). Aynı şekilde `k2-surec-deneme` ve `deneme` K1'den kalma denemelerdir.
  - Gerçek veritabanın v2'ye geçti; eski işler okunuyor. Geçişten önceki kopya geçici klasörde (`%TEMP%\claude\…\scratchpad\k2-task6\db-v1-backup`), kalıcı değil; gerekmiyor.
  - Telefondan erişim istersen (henüz yapılmadıysa) `bridge/README.md` "Telefondan erişim (Tailscale)" adımları: iki cihaza Tailscale, `tailscale ip -4`, `Bridge__Urls`'e Tailscale adresi, köprüyü yeniden başlat, güvenlik duvarında yalnız Özel ağ, telefondan `/api/health`.
  - Giriş düşerse: `claude auth login`, sonra başarısız işe `POST /api/jobs/<id>/retry` (README "Giriş düşerse"). Şu anki giriş 25 Aralık'a dek geçerli görünüyor.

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
13. (Görev 6) Gerçek koşuda geliştirici Flutter çıktılarını `.gitignore`'a kendisi ekledi; Soru 7'deki şablon düzeltmesi yine de yapılsın mı (bence evet: güvence ajanın inisiyatifine kalıyor)?
14. (Görev 6) Rol dosyası önerileri (Görev 6 sonuçları altında): araştırmacının giriş cümlesi, şefin kabul ölçütlerinde yalnız `flutter`/`dart`/test ile doğrulanabilir komut ve `flutter_lints` istisnası, geliştiricinin Türkçe ara iletileri ve tek komutlu Bash çağrıları. Hangileri uygulansın?
15. (Görev 6) Birleştirme kapısında testlerin köprü tarafından koşulup sonucunun olay olarak yazılması ve reddedilen araç çağrılarının olay akışına eklenmesi K3'e alınsın mı?
