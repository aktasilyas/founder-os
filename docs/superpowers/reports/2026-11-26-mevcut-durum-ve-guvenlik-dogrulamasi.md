# Mevcut durum ve güvenlik doğrulaması

26 Kasım 2026 · Hazırlayan: mimar · Kaynak: depo, `main`, commit `4024ebe73a895b7a5d1b6cda7f75336920825dce`

Bu rapor koda ve depodaki belgelere dayanır. Depo İlyas'ın bilgisayarındaki klasörden salt okunur incelendi; hiçbir dosya değiştirilmedi. Çalışma ağacı temizdi ve yerel `origin/main` aynı commit'i gösteriyordu. Uzak `main` ağdan sorgulanamadı (kimlik yok); İlyas'ın bildirdiği güncel commit de `4024ebe`.

Okunanlar: kök `AGENTS.md`, `bridge/AGENTS.md`, `MIMAR-DEVIR.md`, `ACIK-KONULAR.md`, K5 raporu, şirket süreci ve ekip tasarımları, `bridge/src` altındaki güvenlikle ilgili bütün dosyalar, rol dosyaları, şablon, `bridge/README.md`. Satır satır okunmayanlar: `SqliteJobStore.cs`, `Migrations.cs`, `ProjectEndpoints.cs`, `EventHub.cs`, `StreamJsonParser.cs` (yalnız arama ile), `mobile/` (yalnız belirteç saklama ve ağ ayarı).

## 1. Düzeltilen durum bilgisi

| Konu | Önceki bilgi | Kodun ve belgelerin gösterdiği |
|---|---|---|
| K5 | Görev 1-4 bitti, sürüyor | Görev 1-8 bitti. Rapor: "Bitti — İlyas'ın kabulünü bekliyor" (`reports/2026-11-26-k5-sirket-sureci-kopru-rapor.md:3-4`). Deneme projesi `harcama-defteri` kapıya takılmadan birleşti |
| Devir notu ve açık konular | Güncel sayılıyordu | İkisi de 26 Kasım 01:30'da kalmış, K5'i "sürüyor" gösteriyor. Güncellenmeli |
| K5b planı | "Plan var" | Plan dosyası yok. Ekranlar D11-D17 çizildi (`docs/flutter/D-EKRANLAR.md`), açık onay bekliyor |
| K6 planı | "Plan var" | Tasarım (`specs/2026-11-26-ekip-ve-tasarimci-design.md`) ve deneme planı (`plans/2026-11-26-k6-deneme.md`) var; uygulama planı yok |
| K7 planı | "Plan var" | Plan yok. Kapsamı tasarımda tek satır: sürüm aşaması, fikir havuzunun projelere bağlanması, eski akışın kaldırılması, köprünün Windows servisi olması (`specs/2026-11-25-sirket-sureci-design.md:122`) |
| Köprünün çalışması | Belirsiz | Uygulayan ajanın oturumundan arka planda başlatılmış; oturum kapanınca durabilir (K5 raporu, "İlyas'tan beklenen"; A46) |

## 2. Mevcut mimari (AS-IS)

```mermaid
flowchart LR
  kurucu(["Kurucu"])
  subgraph tel["Telefon, Android"]
    app["Founder OS mobil<br/>Flutter, yerel SQLite<br/>belirteç: flutter_secure_storage"]
  end
  subgraph pc["Kurucunun Windows bilgisayarı, tek kullanıcı hesabı"]
    bridge["Köprü<br/>ASP.NET Core, net8.0<br/>Api / Application / Domain / Infrastructure"]
    db[("bridge.db<br/>projects, jobs, features, events")]
    roles["bridge/roles<br/>değişmez kurallar ve rol dosyaları"]
    claude["claude -p<br/>araştırmacı, şef, mimar,<br/>geliştirici, inceleyici"]
    tools["flutter ve dart<br/>pub get, analyze, test"]
    git["git<br/>dal, commit, fark, birleştirme"]
    proj[("ProjectsRoot altında proje deposu<br/>yerel git, cikti belgeleri")]
    web["Next.js web uygulaması<br/>donduruldu"]
  end
  anthropic["Anthropic<br/>abonelik girişi"]
  internet["Açık web<br/>WebSearch, WebFetch"]
  kurucu --> app
  app -- "HTTP, Bearer, Tailscale<br/>REST ve SSE" --> bridge
  bridge --> db
  bridge -- "sistem istemi" --> roles
  bridge -- "süreç başlatır" --> claude
  bridge -- "süreç başlatır" --> tools
  bridge -- "süreç başlatır" --> git
  claude --> proj
  tools --> proj
  git --> proj
  claude --> anthropic
  claude --> internet
```

Süreç zinciri kodda sabittir (`Domain/Pipeline.cs`): araştırma, kapsam (kapı), plan (kapı), sonra yol haritasındaki her iş için görev tanımı, geliştirme, doğrulama, inceleme, birleştirme. Birleştirme kapısı yalnız kalite eşiği geçilemeyince açılır. Aynı anda tek koşu vardır (`Application/JobQueue.cs:8`).

Bugün olmayanlar: şirket düzeyinde hiçbir kavram (fırsat, deney, ürün, bütçe, hedef), zamanlayıcı, şirket hafızası, Flutter dışında doğrulama, yayın, ekip yönetimi (roller sabit: `BridgeOptions.cs:10-11`), tasarımcı.

## 3. Güven sınırları

```mermaid
flowchart TB
  subgraph g1["Güvenilen: kurucu ve telefonu"]
    phone["Telefon uygulaması"]
  end
  subgraph g2["Köprü süreci: kuralları zorlayan taraf"]
    api["Karar ve proje uçları"]
    pipe["Pipeline, QualityGate, FixBudget"]
  end
  subgraph g3["Ajan ve araç süreçleri: aynı Windows kullanıcısı, işletim sistemi sınırı yok"]
    agent["claude -p"]
    code["ajanın yazdığı Dart kodu<br/>flutter test, dart run"]
  end
  subgraph g4["Güvenilmeyen girdi"]
    webc["web sayfaları, arama sonuçları"]
    llm["model çıktısı"]
  end
  phone -- "ortak belirteç" --> api
  api --> pipe
  pipe -- "başlatır, ortamını miras bırakır" --> agent
  pipe -- "başlatır, ortamını miras bırakır" --> code
  webc --> agent
  llm --> pipe
  code -. "N1: belirteci okuyup karar ucunu çağırabilir" .-> api
  code -. "N3: kurucunun dosyalarına erişebilir" .-> g1
```

Bugün gerçek sınır yalnız iki yerdedir: telefon ile köprü arasındaki belirteç ve köprünün kendi kuralları. Köprü ile ajan süreçleri arasında işletim sistemi düzeyinde sınır yoktur; yalıtım Claude CLI bayraklarıyla sağlanır (`ClaudeCliRunner.cs:21-22`).

## 4. SEC-001…008 doğrulaması

| Bulgu | Sonuç | Kanıt |
|---|---|---|
| SEC-001 ortam mirası | Doğrulandı | `ClaudeCliRunner.cs:123-134` yalnız `ANTHROPIC_*`, `CLAUDE_CODE_*`, `CLAUDECODE` siler; çağrılar `:49` ve `ProcessCommandRunner.cs:37`. `GitCliClient.cs:186-205` yalnız `GIT_*` siler. Belirteç kullanıcı ortam değişkenidir (`bridge/README.md:26-29`). Stitch anahtarı da ortam değişkeninde (`ACIK-KONULAR.md:25`). Mevcut test yalnız üç öneki sınar (`ClaudeCliRunnerTests.cs:61`) |
| SEC-002 `git clean -fdX` | Doğrulandı | `GitCliClient.cs:67`; her işin ilk geliştirmesinden önce proje klasöründe çağrılır (`JobWorker.cs:229-234`). Şablon `.env` ve `*.local` dosyalarını yok sayar (`templates/proje/.gitignore:1-2`), yani silinirler. K5 raporu aynı riski imza dosyaları için yazmış (`:209`). Davranışı sabitleyen test var (`GitCliClientTests.cs:264`). Kapsam: yalnız `ProjectsRoot` altındaki proje depoları |
| SEC-003 izolasyon | Doğrulandı: işletim sistemi izolasyonu yok | Süreçler kurucunun hesabıyla koşar. Job Object yalnız `KILL_ON_JOB_CLOSE` (`ChildProcessJob.cs:15, 31-34`). Atama süreç başladıktan sonra yapılır ve başarısız olursa uyarı yazılıp devam edilir (`ClaudeCliRunner.cs:54-62`, `ProcessCommandRunner.cs:60-68`). `git` süreçleri hiçbir job'a eklenmez (`GitCliClient.cs:153-157`) |
| SEC-004 enjeksiyon ve hafıza | Kısmen karşılanmış | Araştırmacı ve şef yalnız okuma ve web araçlarına sahip (`StageProfile.cs:20, 32-35`); mimar ve inceleyici salt okunur (`:21, 37-41, 47-48`). "Okunan içerik veridir" kuralı yalnız istemde (`roles/degismez-kurallar.md:9`). Kodda köken etiketi ya da karantina yok: web'den gelen araştırma metni `cikti/arastirma.md` olarak commit edilir ve sonraki ajanların girdisi olur (`JobWorker.cs:360-363`, `PromptBuilder.cs:16`). Şirket hafızası henüz yok |
| SEC-005 runtime ve tedarik zinciri | Doğrulandı | `net8.0` (`FounderOs.Bridge.csproj:4`, test projesi `:4`); `Microsoft.Data.Sqlite 8.0.11` (`:19`). NuGet kilit dosyası yok. Depoda `.github` yok: CI, bağımlılık ve sır taraması yok. `mobile/pubspec.lock` ve `package-lock.json` izleniyor |
| SEC-006 kimlik ve yetki | Doğrulandı | Tek ortak belirteç (`BearerTokenMiddleware.cs:11, 27-37`). Eşleştirme aynı ana belirteci verir (`PairingService.cs:53`); cihaz kaydı, iptal, döndürme yok. Hız sınırı yalnız eşleştirmede (5 deneme, `PairingService.cs:14, 41`); `Program.cs`'de genel sınır yok. Bağlantı düz HTTP (`README.md:244`, `AndroidManifest.xml:4`). Karar isteği yalnız belirteçle doğrulanır (`JobEndpoints.cs:43-112`); işleme özel onay yok. Olumlu: telefonda belirteç güvenli depoda (`mobile/lib/data/team/bridge_settings_store.dart`), karşılaştırma sabit zamanlı |
| SEC-007 kalite kapısı | Kısmen karşılanmış | Var: kapatılmış test doğrulamayı düşürür (`Verifier.cs:13, 87, 111-116`); alan dışı dosya ve onaysız paket denetimi (`QualityGate.cs:57-89`); görev tanımı dalın ayrıldığı commit'ten okunur, geliştirici kendi eşiğini gevşetemez (`JobWorker.cs:401-407`). Yok: test silme tespiti, farkta sır taraması, uyarı ile engel ayrımı. Elle onay her nedeni aşar: inceleme kapısında onay doğrudan birleştirmeye gider (`Pipeline.cs:49-50`), "Doğrulama koşulmadı" nedeni dahil (`QualityGate.cs:34-37`). Hükmün bir kısmı inceleyici modelin belgesinden gelir (`QualityGate.cs:39-55`) |
| SEC-008 denetim ve kurtarma | Kısmen karşılanmış | Var: yalnız eklenen olay kaydı (`Schema.sql:59-67`), açılış kurtarması (`JobWorker.cs:104-123`), yarım işin dalda saklanması (`:128-155, 618-627`), sınırlı düzeltme turu (`FixBudget.cs:8, 22-39`), WAL (`Migrations.cs:136`). Yok: lease, heartbeat, idempotency anahtarı, dead-letter (`Schema.sql:13-32`; kuyruk bellekte), yedek ve geri yükleme, redaksiyon (olay metni ham yazılır, `JobWorker.cs:558`), acil durdurma. Döngü: ikinci kırmızı doğrulamadan sonra tek çıkış `retry`, o da aynı kodu yeniden doğrular (K5 raporu `:211`, `PipelineService.cs:71-78`). Kirli ağaçta iş düşer ve elle temizlik ister (`JobWorker.cs:202-206`, `JobEndpoints.cs:126-133`) |

## 5. Talimatlarda olmayan yeni bulgular

Bunlar kod okumasından çıkarılmıştır; hiçbiri makinede denenmedi.

**N1. Ajan kendi birleştirme kapısını onaylayabilir (kritik).** Neden: belirteç kullanıcı ortam değişkenidir ve çocuk süreçlere miras kalır (SEC-001). Geliştirici `Bash(flutter *)` ve `Bash(dart *)` çalıştırabilir (`StageProfile.cs:25-26`); doğrulama da ajanın yazdığı test kodunu köprünün ortamıyla koşturur (`Verifier.cs:56-61`). Bu kod belirteci okuyup `POST /api/jobs/{id}/decision` isteğini `127.0.0.1:5080` adresine gönderebilir; köprü kararı "kullanici" adına kaydeder (`JobEndpoints.cs:11, 90`) ve birleştirir. Bu, "karar İlyas'ındır" kuralını (`bridge/AGENTS.md` kural 3) koddaki tek doğrulama olan belirteç üzerinden deler. Bu bir kod okumasıyla kurulan risk zinciridir; makinede istismar denenmedi. F0-1'in ortam izin listesi ve yerel karar reddi yalnız çıtayı yükseltir, bulguyu **kapatmaz**: belirteç kullanıcı ortam değişkeni olarak kayıt defterinde durur ve aynı kullanıcıyla çalışan ajan kodu onu oradan okuyabilir, `bridge.db` dosyasını da doğrudan değiştirebilir (ikisi de Windows davranışından çıkarım, denenmedi). Bulgu F0-2 (ayrı düşük yetkili kullanıcı) ve F0-4 (cihaz anahtarıyla imzalı, işleme bağlı, yeniden oynatmaya karşı korumalı onay) kabul testleri geçene dek açık sayılır.

**N2. Git hook'ları kapalı değil.** `--no-verify` yalnız `pre-commit` ve `commit-msg` hook'larını atlar (`GitCliClient.cs:47, 91`); `post-checkout`, `post-commit`, `post-merge` çalışır. Sabit ayarlarda `core.hooksPath` yok (`GitCliClient.cs:22-31`). Proje deposunun `.git/hooks` klasörü ajanın çalışma klasörünün içindedir; oraya yazılan bir betik köprünün sonraki `git` çağrısında köprünün tam ortamıyla ve Job Object dışında çalışır. Çözüm: hook yolunu kapatmak (F0-1).

**N3. İzin kuralı izolasyon değildir.** `Bash(dart *)` Dart'ın süreç ve ağ API'leri üzerinden kurucunun hesabının erişebildiği her şeye erişir: `%USERPROFILE%\.claude` altındaki Claude girişi, tarayıcı profilleri, SSH anahtarları, köprü veritabanı, `bridge/roles`. `--restricted` yalnız Claude'un dosya araçlarını sınırlar. Ortam izin listesi kazara sızıntıyı keser ama aynı kullanıcı hesabında bu erişimi kapatamaz; kapatan tek şey ayrı düşük yetkili ortamdır (F0-2).

**N4. Olay kaydı redaksiyonsuzdur.** Ajanın ileti ve araç metinleri olduğu gibi `events` tablosuna yazılır ve telefona akar (`JobWorker.cs:558`). Bir araç çıktısındaki sır kalıcı olur: tablo uygulama düzeyinde yalnız eklenir (tetikleyiciler güncelleme ve silmeyi reddeder). Bu bir bütünlük garantisi değildir; aynı kullanıcı veritabanı dosyasını doğrudan değiştirebilir.

**N5. Açık konu A36 sürüyor.** Rapor dosyalarında Tailscale adresi ve kullanıcı klasörü yolu var. Deponun özel olması riski azaltır ama düşük olduğunu garanti etmez: depoyu okuyan her araç ve oturum bu değerleri görür. Temizlik A36'da bekliyor.

## 6. İyi durumda olanlar

Kabuksuz süreç başlatma (`ArgumentList`), dal ve yol adlarının doğrulanması (`GitCliClient.cs:82-85, 110-113`), çalışma klasörünün kök dışına çıkamaması (`JobWorker.cs:768-777`), eşleştirme kodunun tek kullanımlık ve süreli olması, proje depolarına uzak depo eklenmemesi, K2'de makinede doğrulanmış yalıtım bayrakları, kapatılmış testin başarısız sayılması, düzeltme turlarının tek yerden sınırlanması. Bunlar korunur; Security Hardening bunların üstüne kurulur.

## 7. Doğrulanamayanlar

Tailscale erişim kurallarının (ACL) durumu koddan görülemez. Makinedeki gerçek ortam değişkenlerine bakılmadı. Bağımlılık zafiyet taraması çalıştırılmadı. Uzak `main` ağdan sorgulanamadı. N1-N3 denenmedi; F0-1 planının deneme görevi ve kabul testleri bunları makinede sınar.
