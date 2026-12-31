# Founder OS köprüsü

Windows bilgisayarda çalışan küçük bir .NET servisi. Bir fikirden proje açar ve onu bir şirket sürecinden geçirir: araştırma → kapsam (kapı) → mimari ve yol haritası (kapı) → yol haritasındaki her iş için görev tanımı → geliştirme → doğrulama → inceleme → birleştirme. Her ajan aşaması `claude -p` ile koşar; doğrulama ve birleştirmeyi köprü kendisi yapar; olaylar canlı akar (SSE), çıktılar proje klasörüne yazılır ve git'e commit edilir. Senin kararın üç kapıda beklenir: `kapsam`, `plan` ve (yalnız kalite eşiği geçilemeyince) `birlestirme`. Ajan kuralları: `AGENTS.md`. Geri yükleme, derleme ve test komutunun tek kaynağı `../.github/ci/kopru.ps1` betiğidir; bu dosyadaki komutlar açıklamadır. Tasarım kayıtları arşivdedir.

## Gerekenler

- .NET 10 çalışma zamanı ve `global.json` dosyasındaki .NET SDK sürümü.
- `git` PATH'te (proje klasörleri git deposudur; köprü commit, dal ve birleştirmeyi kendisi yapar, uzak depo eklemez).
- Flutter SDK PATH'te (geliştirici aşaması `flutter`/`dart` komutlarını çalıştırır).
- Claude Code CLI kurulu ve **abonelikle giriş yapılmış**: bir PowerShell penceresinde `claude auth login`, ardından `claude auth status` → `"loggedIn": true`. Köprü API anahtarı kullanmaz; çocuk süreçler yalnız izin listesindeki ortam değişkenleriyle başlar (bkz. Süreç güvenliği), `ANTHROPIC_*`, `CLAUDE_CODE_*`, `CLAUDECODE` ve `Bridge__Token` geçmez.

## Ortam değişkenleri

| Değişken | Zorunlu | Varsayılan | Not |
|---|---|---|---|
| `Bridge__Token` | evet | — | En az 32 karakter. İstekler `Authorization: Bearer <değer>` taşır. Repoya ve günlüklere yazılmaz. |
| `Bridge__ProjectsRoot` | evet | — | Proje klasörlerinin kökü, ör. `C:\FounderOS\projeler`. Her proje `<kök>\<projectId>` içinde bir git deposudur. |
| `Bridge__DbPath` | hayır | `%LOCALAPPDATA%\FounderOS\bridge.db` | SQLite dosyası. v1–v5 dosyaları ilk açılışta v6'ya geçer (bkz. v6 geçişi). Eski işler ve olaylar korunur. |
| `Bridge__ClaudePath` | hayır | `claude` | PATH'te `claude.exe`, sonra `claude.cmd` aranır; npm sarmalayıcısıysa yanındaki `claude.exe` kullanılır. |
| `Bridge__Urls` | hayır | `http://127.0.0.1:5080` | Birden çok adres `;` ile. |
| `Bridge__RolesDir` | hayır | repo içindeki `bridge/roles` | Yedi rol dosyası (`degismez-kurallar.md`, `arastirmaci.md`, `sef.md`, `mimar-plan.md`, `mimar-gorev.md`, `gelistirici.md`, `inceleyici.md`) buradan okunur. |
| `Bridge__Models__<ajan>` | hayır | `arastirmaci`: `sonnet`, `sef`: `sonnet`, `mimar`: `opus`, `gelistirici`: `sonnet`, `inceleyici`: `opus` | Ajanın koşusuna `--model` ile verilen takma ad (`sonnet`, `opus`, `haiku`, `fable` ya da tam model adı), ör. `Bridge__Models__mimar=sonnet`. Tanımsız ajan için `--model` yazılmaz (abonelik varsayılanı). Geçersiz değer servisi açtırmaz. |
| `Bridge__EscalationModel` | hayır | `opus` | İkinci inceleme düzeltmesinde geliştiricinin kullandığı model. |
| `Bridge__TemplatesDir` | hayır | repo içindeki `bridge/templates/proje` | Yeni proje klasörünün şablonu. |
| `Bridge__AllowLocalDecisions` | hayır | `false` | Kapalıyken (varsayılan) kapıdaki karar isteği (`POST /api/jobs/{id}/decision`) bu bilgisayardan gelirse (uzak adres loopback ya da köprünün kendi adresiyle aynıysa; adres bilinmiyorsa da) `403` döner; karar telefondan verilir. `true` yalnız testler ve elle hata ayıklama içindir; bir üretim güvenlik kapısı değildir. Bu bir kimlik doğrulaması değildir: aynı kullanıcı veritabanını doğrudan değiştirebilir, N1 açık kalır; katman yalnız aynı makinedeki ajan kodunun en kısa yolunu (yerel HTTP isteği) kapatır. Köprü `X-Forwarded-For` ve benzeri başlıkları okumaz. Gerçek çözüm F0-2 (ayrı kullanıcı) ve F0-4 (imzalı, işleme bağlı onay). |
| `Bridge__Unattended` | hayır | — | Gözetimsiz başlatma bayrağı. Verilmemişse ya da `false` ise köprü olağan başlar; başka her değer (boş ve bozuk dahil) başlatmayı reddeder. Bkz. Süreç güvenliği. |

Belirteci bir kez üretip kullanıcı ortamına yazmak (değeri ekrana basmadan):

```powershell
$c='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'.ToCharArray(); $r=[Security.Cryptography.RandomNumberGenerator]::Create(); $b=New-Object byte[] 1; $s=''; while($s.Length -lt 48){$r.GetBytes($b); if($b[0] -lt 248){$s+=$c[$b[0]%62]}}; [Environment]::SetEnvironmentVariable('Bridge__Token',$s,'User')
```

```powershell
[Environment]::SetEnvironmentVariable('Bridge__ProjectsRoot','C:\FounderOS\projeler','User')
```

Yeni açılan pencereler bu değerleri görür. Ayarlar eksik ya da geçersizse servis açılmaz ve nedenini Türkçe yazar.

## Çalıştırma

`bridge/` içinde:

```powershell
dotnet run --project src/FounderOs.Bridge
```

## Geliştirici doğrulaması

Depo kökünden kilitli restore ön denetimini çalıştır. Betik NuGet HTTP audit önbelleği için her koşuda yazılabilir bir geçici dizin açar ve çıkarken temizler. Kilitli restore paketleri yeniden değerlendirir. Ağ ve audit uyarıları dahil her restore hatası doğrulamayı durdurur.

```bash
bash bridge/tests/restore-preflight.sh && (
    cd bridge &&
    dotnet format --verify-no-changes --no-restore &&
    dotnet build --no-restore -warnaserror &&
    dotnet test --no-build --no-restore
)
```

Windows PowerShell'de `bridge/` içinden aynı kilitli restore ve doğrulama adımlarını çalıştır:

```powershell
& {
    $previousCache = $env:NUGET_HTTP_CACHE_PATH
    $cachePath = Join-Path ([IO.Path]::GetTempPath()) ("founder-os-nuget-http-" + [guid]::NewGuid())
    New-Item -ItemType Directory -Path $cachePath -ErrorAction Stop | Out-Null
    try {
        $env:NUGET_HTTP_CACHE_PATH = $cachePath
        dotnet restore FounderOs.Bridge.sln --locked-mode --force-evaluate -warnaserror
        if ($LASTEXITCODE -ne 0) { throw 'Kilitli restore başarısız.' }
    } finally {
        $env:NUGET_HTTP_CACHE_PATH = $previousCache
        Remove-Item -LiteralPath $cachePath -Recurse -Force
    }
    dotnet format --verify-no-changes --no-restore
    if ($LASTEXITCODE -ne 0) { throw 'Biçim denetimi başarısız.' }
    dotnet build --no-restore -warnaserror
    if ($LASTEXITCODE -ne 0) { throw 'Derleme başarısız.' }
    dotnet test --no-build --no-restore
    if ($LASTEXITCODE -ne 0) { throw 'Testler başarısız.' }
}
```

## Telefon eşleştirmesi

Köprü her açılışta 6 haneli bir kod üretir ve konsola tek satır yazar: `Eşleştirme kodu: 123456 (10 dakika geçerli)`. Telefon `POST /api/pair` ile `{"code":"123456"}` gönderir; doğruysa `200 {"token":"…"}` döner ve kod tükenir. Yanlış, süresi dolmuş (açılıştan 10 dakika sonra) ya da tükenmiş kod `403 {"error":"Kod yanlış ya da süresi dolmuş."}` verir; 5 yanlış denemeden sonra kod geçersizleşir (doğru kod da reddedilir). Yeni kod yalnız köprü yeniden başlatılınca üretilir. Bu uç belirteçsizdir; kod başka hiçbir yerde yazılmaz, belirteç hiç yazılmaz.

## Aktif proje sınırı

Aktif proje: arşivsiz ve evresi `working`, `awaitingDecision` ya da `failed` olan proje; `merged` ve `stopped` sayılmaz. İki aktif projeyle `POST /api/projects` şunu döner ve klasör açmaz:

```json
{"error":"En çok 2 aktif proje olabilir.","rule":"activeProjects","active":[{"id":"…","name":"…"},{"id":"…","name":"…"}]}
```

Gövdeye `overrideReason` (kırpılmış, boş değil, en çok 500 karakter) eklenirse proje açılır ve ilk işe `kullanici` ajanıyla `status` olayı yazılır: `Sınır aşıldı: <gerekçe>`. Boş ya da boşluktan ibaret gerekçe sınırı aşmaz (`409`); 500 karakterden uzunu `400`. Sınır kodda tek sabittedir (`ProjectLimits.MaxActiveProjects`).

## Aşamalar ve kapılar

`<klasör>` = maddenin klasörü: `cikti/ozellikler/<iki haneli no>-<ad>` (ör. `cikti/ozellikler/03-not-silme`). Ajan dosya yazmaz (geliştirici hariç); `plan` ve `spec` çıktısını köprü ajanın son iletisinden bölüp kaydeder.

| Aşama | Ajan (olaylarda) | Araçlar | Model | Çıktı (proje klasöründe) | Commit | Sonra |
|---|---|---|---|---|---|---|
| `research` | `arastirmaci` | `Read,Glob,Grep,WebSearch,WebFetch` | `sonnet` | `cikti/arastirma.md` | `docs: arastirma` | kendiliğinden `scope` |
| `scope` | `sef` | aynı | `sonnet` | `cikti/kapsam.md` | `docs: kapsam` | **kapı `kapsam`** |
| `plan` | `mimar` | `Read,Glob,Grep` | `opus` | `cikti/mimari.md`, `cikti/yol-haritasi.md`, `cikti/kararlar.md` | `docs: plan` | **kapı `plan`** |
| `spec` | `mimar` | `Read,Glob,Grep` | `opus` | `<klasör>/gorev.md` | `docs: gorev <no>` | kendiliğinden `develop` |
| `develop` | `gelistirici` | `Read,Glob,Grep,Edit,Write,Bash` (Bash yalnız `flutter`, `dart`; `pub publish` reddedilir) | `sonnet`; ikinci inceleme düzeltmesinde `Bridge__EscalationModel` | kod + `<klasör>/gelistirme.md`, `<klasör>/degisiklik.patch` | `feat: <madde adı>` (düzeltmede `fix: <madde adı>`), `docs: degisiklik` (dal `ozellik/<no>-<işin ilk 8 hanesi>`) | kendiliğinden `verify` |
| `verify` | `kopru` (ajan yok) | — (köprü sırayla `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug` koşar; her biri en çok 10 dakika, biri düşerse sonrakiler koşmaz) | — | `<klasör>/dogrulama.md` | `chore: dogrulama` (aynı dalda) | geçerse kendiliğinden `review`; düşerse bkz. Düzeltme turları |
| `review` | `inceleyici` | `Read,Glob,Grep` | `opus` | `<klasör>/inceleme.md` | `docs: inceleme` (aynı dalda) | kalite eşiği geçerse kendiliğinden `merge`; geçmezse düzeltme turu ya da **kapı `birlestirme`** |
| `merge` | `kopru` (ajan yok) | — | — | — | `merge: <madde adı>` (`--no-ff`, yalnız `main`'e) | sıradaki bekleyen maddenin `spec` işi; madde kalmadıysa proje `merged` |

Süre sınırı: `develop` 45 dakika, diğerleri 30. Aynı anda tek koşu çalışır. Her aşama başında proje klasörünün ağacı temiz olmalıdır; değilse iş "Proje klasöründe commit edilmemiş değişiklik var; aşama başlatılmadı." ile düşer. Uzak depo yoktur, hiçbir şey gönderilmez.

**Doğrulama.** APK derleme adımı Android SDK gerektirir ve sonucu `dogrulama.md` dosyasına yazılır. APK proje klasöründeki `build/` altında olduğu yerde kalır.

**Yol haritası.** `plan` işi bitince mimarın `# Yol haritası` bölümü en çok 12 numaralı maddeye ayrıştırılır ve kaydedilir; bölüm yoksa, numaralı satır yoksa ya da 12'den çok madde varsa iş anlaşılır bir hatayla `failed` olur, yol haritası yazılmaz ve `retry` plan işini yeniden koşar. Plan kapısını onaylayınca zincir maddeleri sırayla işler (`fix` türü maddeler önce, sonra `feature` ve `request`, Seq artan). Madde durumu saklanmaz, işlerinden türetilir: `pending` (işi yok), `active` (işi var), `merged` (birleştirme bitti), `dropped` (çıkarıldı).

**Kapılar.** Yalnız `POST /api/jobs/{id}/decision` ile geçilir; ajan çıktısı hiçbir kapıyı geçirmez. `kapsam` ve `plan` kapılarında onay, ret ya da düzelt; `birlestirme` kapısında onay, ret ya da düzelt (yalnız yol haritası maddesine bağlı işte). Aynı kapıya ikinci karar `409`.

**Düzelt.** `{"action":"revise","note":"…"}`: not boş olamaz. `kapsam` ya da `plan` kapısında aynı aşama notla yeniden koşar (`reason: "revise"`); `birlestirme` kapısında geliştirici aynı dalda notla yeniden çalışır (`reason: "userFix"`) ve düzeltme sayaçları sıfırlanır. Maddesiz eski (K4) inceleme kapısında düzelt `409 "Bu kapıda düzeltme istenemez."` verir.

**Düzeltme turları.** Doğrulama düşerse ve sorun düzeltilebilirse geliştirici art arda en çok 1 kez daha çalışır (`reason: "verifyFix"`). İnceleme eşiği geçemezse en çok 2 düzeltme turu yapılır (`reason: "reviewFix"`; ikincisi `Bridge__EscalationModel` ile). Sonrası ya da düzeltilemeyen sorun İlyas'a gelir. Elle `retry` bu sayaçları sıfırlamaz; yalnız İlyas'ın düzelt kararı ve doğrulama kurtarması (`retry`'ın açtığı `userFix`) sıfırlar. Yarım kalan düzeltme koşusu dalda saklanır, `retry` aynı dalda sürer.

## Kendiliğinden birleştirme

İnceleme bitince köprü kalite eşiğini kendisi hesaplar; hepsi sağlanırsa iş kapıya uğramadan `main`'e birleşir (yalnız proje deposunun `main` dalı, uzak depo yok). Koşullar:

- Doğrulama gerçekten koşmuş ve geçmiş olmalı (proje kökünde `pubspec.yaml` yoksa doğrulama koşmaz, bu da eşiği geçirmez; kapatılmış `skip` test varsa doğrulama düşer).
- İnceleme belgesinde `Hüküm: birleştirilebilir` satırı olmalı; satır yoksa ya da okunamıyorsa birleşmez. `## Bulgular` altında `- [kritik]` ya da `- [önemli]` ile başlayan her satır birleşmeyi engeller (büyük/küçük harf ve `I`/`İ` farkı gözetilmez).
- Değişen dosyaların hepsi görev tanımındaki "Dokunulacak yerler" içinde olmalı (`cikti/` yolları sayılmaz; `pubspec.lock` her zaman serbest).
- `pubspec.yaml`'a eklenen her paket mimarideki "Bağımlılıklar" ya da (onay bekleyen) görevdeki "Yeni bağımlılık" listesinde olmalı. Görevde bildirilmiş ama mimaride olmayan paket İlyas'ın onayını bekler (kapı `birlestirme`); hiç bildirilmemiş paket düzeltme turu doğurur. `main`'de zaten olan paketler yeniden sorulmaz.

Eşik geçilemezse sorun düzeltilebilirse düzeltme turu (yukarıdaki sınırlar), değilse ya da hak bittiyse `birlestirme` kapısı. Kapıda onay birleştirir. Eski (K4) maddesiz işlerde inceleme her zaman kapıya gelir.

Proje evresi (`phase`): `working` (bir aşama sırada ya da koşuyor), `awaitingDecision` (kapıda; `gate` alanı hangi kapı: `kapsam`, `plan` ya da `birlestirme`), `stopped` (bir kapı reddedildi), `failed` (son iş hata verdi ya da iptal edildi; `retry` ile sürer), `merged` (bütün maddeler birleşti; yeni istek zinciri yeniden başlatır).

İş durumları: `queued` → `running` → `done` (kapısız aşama) ya da `waitingGate` → `approved`/`rejected`/`revised`; ayrıca `failed`, `cancelled`. İş nedenleri (`reason`): `initial`, `verifyFix`, `reviewFix`, `userFix`, `revise`. Olay türleri: `status`, `message`, `tool`, `gate`, `result`, `error`. Ajan adları: `arastirmaci`, `sef`, `mimar`, `gelistirici`, `inceleyici`, `kopru` (köprü), `kullanici` (karar ve iptal); alt ajan çıkarsa kendi adıyla görünür.

## v6 geçişi

Köprü ilk açılışta v1–v5 veritabanını tek transaction'da v6'ya geçirir. v4'te eklenen `plan` ve `spec` aşamaları, `revised` durumu, iş sütunları ve `features` tablosu ile v5'te eklenen `goals` tablosu güncel şemada bulunur. v6'da projelere `source_idea_id` eklenir. Eski projelerde bu sütun boş kalır, işler ve olaylar korunur. K4'ten kalan maddesiz işler K4 kurallarıyla yürür. Birleştirme kapısında bekleyen K4 projesi onaylanınca birleşir ve `merged` olur. Daha yeni şemalar reddedilir.

## Yedek

Komutları `bridge/` klasöründen çalıştır. Köprüyü önce kapatman önerilir.

```powershell
dotnet run --project src/FounderOs.Bridge -- yedek "C:\FounderOS\yedekler\köprü yedeği.db"
dotnet run --project src/FounderOs.Bridge -- geri-yukle "C:\FounderOS\yedekler\köprü yedeği.db" "C:\FounderOS\kurtarma\bridge.db"
```

`yedek`, yapılandırılmış `Bridge__DbPath` dosyasının commit edilmiş WAL içeriğini de kapsayan tutarlı bir kopyasını alır ve kaynak şema sürümünü korur. İki komut yalnız v5 ve v6 kabul eder. `geri-yukle` v5 yedeği geçici kopyada v6'ya yükseltip denetimlerden sonra boş bir hedefe yazar. Kurtarılan dosyayı kullanmak için köprüyü sonraki açışında `Bridge__DbPath` değerini o dosyaya ayarla.

Üst klasörler önceden var olmalı. Hedef ve yanındaki `-wal`, `-shm` ve `-journal` dosyaları bulunmamalı; biri varsa komut hiçbir dosyaya dokunmadan durur. Eski bir `-journal` (sıcak geri alma günlüğü), SQLite ilk açılışta onu yeni dosyaya uygulayacağı için kabul edilmez; yayın sırasında ortaya çıkarsa da komut yalnız kendi çıktısını geri alır. Kurucunun güvendiği ve dışarıdan başka bir yazanın yazmadığı klasörleri kullan. Eşzamanlı yayın güvencesi aynı protokolü izleyen çağrılar için geçerlidir. Dış yazanın yarışına karşı mutlak güvence yoktur. Komutlar web sunucusunu başlatmadan bir Türkçe sonuç satırı verir. Çıkış kodu başarıda `0`, hatada `1` olur.

## Uçlar

| Uç | Ne yapar |
|---|---|
| `GET /api/health` | belirteçsiz; `{"status":"ok","activeProjectLimit":2}` (sayı `ProjectLimits.MaxActiveProjects` sabitinden) |
| `POST /api/pair` | belirteçsiz; `{"code":"123456"}` → `200 {"token":"…"}` ya da `403 {"error":"Kod yanlış ya da süresi dolmuş."}` (bkz. Telefon eşleştirmesi) |
| `POST /api/projects` | `{"id","name","idea"}` → `201`, `Location: /api/projects/{id}`; klasörü şablondan kurar, ilk commit'i atar, `research` işini sıraya koyar. `id`: küçük harf, rakam ve `-`, en çok 40 karakter, harf ya da rakamla başlar. `name` en çok 80, `idea` en çok 8000 karakter. İsteğe bağlı `overrideReason` (en çok 500 karakter) aktif proje sınırını aşar (bkz. Aktif proje sınırı). Hatalar: `400 {"error":"…"}`; aynı kimlik `409 {"error":"Bu kimlikle bir proje zaten var.","rule":"projectIdTaken"}`; dolu klasör ya da sınır da `409` |
| `GET /api/projects` | arşivlenmemiş projeler, yeni → eski: `id, name, idea, createdAt, archivedAt, phase, stage, gate, branch, lastEventAt, lastActivity, roadmap` (`roadmap` = `{"total","merged","current":{"seq","title","kind"}|null}`; çıkarılanlar `total`'a girmez, `current` = koşan madde; maddesiz projede `{"total":0,"merged":0,"current":null}`) (`lastEventAt` = projenin son olayının zamanı; `lastActivity` = `message` dışındaki son olay `{"agent","type","text","ts","stage"}`, olay yoksa `null`; ayrıntı yanıtında da vardır); `?archived=true` ile yalnız arşivliler |
| `GET /api/projects/{id}` | aynı alanlar + `jobs` (eski → yeni), `features` (`[{"seq","kind","title","summary","refSeq","state"}]`, Seq artan; `kind`: `feature`, `fix`, `request`; `state`: `pending`, `active`, `merged`, `dropped`) ve `usage` (`{"total":{…},"byAgent":{"mimar":{…},…}}`; her kutu `inputTokens, outputTokens, cacheReadTokens, cacheWriteTokens, costUsd, durationMs, turns` toplamı, model yok; ajan = işin aşamasının ajanı, `plan` ve `spec` → `mimar`). Her işte ek olarak `featureSeq, reason, note, branch, model, usage, quality`. Arşivli proje de okunur; bilinmeyen proje `404`. K4'teki bütün alanlar aynı adla durur |
| `POST /api/projects/{id}/requests` | `{"text","refSeq","overrideReason"}` → `201` madde (`FeatureView`). `text` kırpılmış 1-500 karakter (`400 "İstek metni boş olamaz."`, `400 "İstek metni en çok 500 karakter olabilir."`). `refSeq` varsa birleşmiş bir maddeyi göstermeli (`400 "Düzeltme yalnız birleşmiş bir iş için istenebilir."`) ve tür `fix` olur (düzeltmeler sırada öne geçer); yoksa `request`. Madde adı metnin ilk 40 karakteri (kelime ortasında kesilmez, kesildiyse sonuna `…`), özet metnin kendisi. `409 "Bu proje durduruldu."` (proje `stopped` ya da arşivli); `409 "Yol haritası henüz onaylanmadı."` (onaylı `plan` işi yok). Proje `merged` ise zincir yeniden başlar (tek `spec` işi, eşzamanlı iki istek de tek iş açar); o anda iki aktif proje varsa `409` ve `{"rule":"activeProjects",…}` (bkz. Aktif proje sınırı), `overrideReason` ile aşılır ve son işe `kullanici` ajanıyla `Sınır aşıldı: …` olayı yazılır |
| `DELETE /api/projects/{id}/features/{seq}` | bekleyen maddeyi yol haritasından çıkarır → `204`. `409 "Yol haritası henüz onaylanmadı."`; işi olan ya da birleşmiş madde `409 "Başlamış iş yol haritasından çıkarılamaz."`; yok ya da zaten çıkarılmış madde `404 "Yol haritasında böyle bir iş yok."`. Çıkarılan madde `features`'ta `dropped` görünür |
| `DELETE /api/projects/{id}` | projeyi arşivler → `204` (zaten arşivliyse de `204`); bilinmeyen proje `404 "Proje bulunamadı."`; koşan ya da sıradaki işi varsa `409 "Projenin süren işi var; önce iptal et."`. Yalnız `archivedAt` yazılır; işler, olaylar ve proje klasörü kalır. Arşivli projenin kimliğiyle yeni proje açılamaz (`409`), zinciri ilerlemez |
| `GET /api/projects/{id}/events` | SSE, projenin bütün işleri (sonradan açılanlar dahil): `id: <globalId>`, `event: <tür>`, `data: {"jobId","seq","ts","agent","type","text","stage","globalId","featureSeq"}` (`featureSeq` kuruluş işlerinde `null`); `Last-Event-ID` = son görülen `globalId`; 15 sn'de bir `: ping` |
| `GET /api/jobs?projectId=` | iş listesi, yeni → eski |
| `GET /api/jobs/{id}` | iş (`result`, `error`, `decisionNote` dahil) |
| `GET /api/jobs/{id}/events` | SSE, yalnız o iş: `id: <seq>`, `Last-Event-ID` = `seq` |
| `POST /api/jobs/{id}/decision` | `{"action":"approve"|"revise"|"reject","note":"…"}` (eski istemci `{"approve":true|false,"note":"…"}` de gönderebilir; `action` varsa o geçerli). Ret ve düzelt için `note` zorunlu (`400`); iş `waitingGate` değilse `409`. Onay hattı ilerletir (kapsam → plan → maddeler, birleştirme kapısı → birleştirme); düzelt aynı aşamayı ya da geliştirmeyi notla yeniden açar; ret durdurur |
| `POST /api/jobs/{id}/cancel` | `queued`/`running` → `cancelled`; değilse `409` |
| `POST /api/jobs/{id}/retry` | projenin son işi `failed`/`cancelled` ise aynı aşamayı yeni bir işle sıraya koyar → `201` + yeni iş (`featureSeq`, `reason`, `note`, `model` ve dal taşınır; tur sayaçları sıfırlanmaz); değilse `409 "Bu iş yeniden denenemez."`. İsteğe bağlı gövde `{ "note": "<metin>" }` (kırpılır; boşsa yok sayılır; 2000 karakteri aşarsa `400 "Not en çok 2000 karakter olabilir."`, geçersiz JSON `400 "İstek gövdesi geçersiz."`). **Doğrulama kurtarması:** düşen iş `verify`, maddesi var ve sorun düzeltilebilirse (`quality.fixable`) doğrulama aynı kodla yinelenmez; maddenin dalında `develop` işi açılır (`reason: "userFix"`, `note` = gövdedeki not ya da "Doğrulama iki kez düştü; doğrulama raporundaki hataları düzelt."). Öteki işlerde not yok sayılır. Proje klasörü yoksa ya da git deposu değilse iş açılmaz: `409 "Proje klasörü bulunamadı ya da git deposu değil; bilgisayardan bakılmalı."`. Proje klasöründe commit edilmemiş değişiklik varsa iş açılmaz: `409 "Proje klasöründe commit edilmemiş değişiklik var. Önce klasörü temizle ya da commit et."` |
| `POST /api/jobs` | kalktı: `404 "İş doğrudan açılamaz; proje oluşturun (POST /api/projects)."` |

## curl ile kullanım

PowerShell'de belirteci bir değişkene al (`curl.exe` yaz; `curl` PowerShell'de başka bir komuttur):

```powershell
$T = [Environment]::GetEnvironmentVariable('Bridge__Token','User'); $B = 'http://127.0.0.1:5080/api'
```

Sağlık (belirteçsiz):

```powershell
curl.exe "$B/health"
```

Proje aç (gövdeyi BOM'suz UTF-8 bir dosyadan vermek Türkçe karakterleri korur; `[IO.File]::WriteAllText` BOM yazmaz):

```powershell
[IO.File]::WriteAllText("$PWD\proje.json", '{"id":"not-defteri","name":"Not Defteri","idea":"Tek ekranlı basit bir not defteri: not ekle, listele, sil; veriler cihazda kalsın."}'); curl.exe -X POST "$B/projects" -H "Authorization: Bearer $T" -H "Content-Type: application/json; charset=utf-8" --data-binary "@proje.json"
```

Projenin canlı akışını izle (bütün aşamalar tek akışta):

```powershell
curl.exe -N "$B/projects/not-defteri/events" -H "Authorization: Bearer $T"
```

Kopan bağlantıyı kaldığı yerden sürdür (son görülen `id:` değeriyle):

```powershell
curl.exe -N "$B/projects/not-defteri/events" -H "Authorization: Bearer $T" -H "Last-Event-ID: 79"
```

Projenin evresini, yol haritasını, kullanımını ve işlerini oku (`phase`, `stage`, `gate`, `branch`, `roadmap`, `features`, `usage`; kapıdaki işin kimliği `jobs` listesinin sonundadır):

```powershell
curl.exe "$B/projects/not-defteri" -H "Authorization: Bearer $T"
```

```powershell
curl.exe "$B/projects" -H "Authorization: Bearer $T"
```

Kapıda karar ver (`<id>` kapıdaki işin kimliği; kararı vermeden önce proje klasöründeki `cikti/kapsam.md` ya da `cikti/inceleme.md` ve `cikti/degisiklik.patch` dosyalarını oku):

```powershell
[IO.File]::WriteAllText("$PWD\karar.json", '{"approve":true,"note":"kapsam uygun"}'); curl.exe -X POST "$B/jobs/<id>/decision" -H "Authorization: Bearer $T" -H "Content-Type: application/json; charset=utf-8" --data-binary "@karar.json"
```

Ret (`note` zorunlu; hat durur, proje `stopped` olur):

```powershell
[IO.File]::WriteAllText("$PWD\karar.json", '{"approve":false,"note":"önce kapsam daralsın"}'); curl.exe -X POST "$B/jobs/<id>/decision" -H "Authorization: Bearer $T" -H "Content-Type: application/json; charset=utf-8" --data-binary "@karar.json"
```

Yol haritasına istek ekle (proje `merged` ise zinciri yeniden başlatır; `refSeq` birleşmiş bir maddenin düzeltmesini ister):

```powershell
[IO.File]::WriteAllText("$PWD\istek.json", '{"text":"Notları etikete göre süzme ekle"}'); curl.exe -X POST "$B/projects/not-defteri/requests" -H "Authorization: Bearer $T" -H "Content-Type: application/json; charset=utf-8" --data-binary "@istek.json"
```

Bekleyen maddeyi yol haritasından çıkar:

```powershell
curl.exe -X DELETE "$B/projects/not-defteri/features/3" -H "Authorization: Bearer $T"
```

İptal (`queued` ya da `running` iş):

```powershell
curl.exe -X POST "$B/jobs/<id>/cancel" -H "Authorization: Bearer $T"
```

Yeniden dene (başarısız ya da iptal edilmiş son iş):

```powershell
curl.exe -X POST "$B/jobs/<id>/retry" -H "Authorization: Bearer $T"
```

Birleştirme kapısında karar vermeden önce testleri kendin de çalıştırabilirsin; klasör o an geliştirme dalındadır ve ağacı değiştirmemek gerekir (Flutter'ın `build/` ve `.dart_tool/` gibi çıktıları `.gitignore`'da değilse ağaç kirlenir ve birleştirme "commit edilmemiş değişiklik" ile düşer):

```powershell
cd C:\FounderOS\projeler\not-defteri; git status --short; flutter analyze; flutter test; git status --short
```

## Deneme projelerini kaldırma

Denemeler için açılan projeyi listeden kaldır (`$B`, `$T` yukarıdaki gibi):

```powershell
curl.exe -X DELETE "$B/projects/<id>" -H "Authorization: Bearer $T"
```

Köprü kaydı silmez, yalnız arşivler (olay kaydı silinemez). Proje klasörü `C:\FounderOS\projeler\<id>` olduğu gibi kalır; istersen elle sil. Kimlik bir daha kullanılamaz.

## Giriş düşerse

Abonelik girişi süresi dolarsa ya da çıkış yapılırsa koşan aşama `failed` olur ve hata şu satırla başlar: "Bilgisayarda Claude girişi düşmüş. `claude auth login` ile yeniden giriş gerekli." Yapılacak:

1. Bilgisayarda bir PowerShell penceresinde `claude auth login`, ardından `claude auth status` → `"loggedIn": true`. Köprüyü yeniden başlatmak gerekmez.
2. Başarısız işi yeniden dene: `POST /api/jobs/<id>/retry`. Aynı aşama yeni bir işle sıraya girer; hat oradan sürer.

## Süreç güvenliği (F0-1)

Bu katmanlar kazara sızıntıyı ve en kısa kötüye kullanım yollarını kapatır; aynı Windows kullanıcısıyla çalışan ajan koduna karşı bir güvenlik sınırı değildir (N1 ve N3 açık; çözüm F0-2 ve F0-4). Köprü bu hâliyle gözetimsiz çalıştırılmaz.

- **Ortam izin listesi.** `claude`, `flutter`, `dart` ve `git` süreçleri boş bir ortamla başlar; köprünün ortamından yalnız `ChildEnvironment.Allowed` listesindeki adlar (Windows sistem yolları, `PATH`, `TEMP`, kullanıcı klasörleri, Java/Android/Flutter/Pub/Gradle/.NET yolları) harf duyarsız kopyalanır. `git` için ek olarak yalnız `ChildEnvironment.ExtraAllowed` (`GIT_TERMINAL_PROMPT`, `GIT_EDITOR`, `GIT_SEQUENCE_EDITOR`, `GIT_PAGER`, `GIT_ASKPASS`, `GCM_INTERACTIVE`, `GIT_CONFIG_GLOBAL`, `GIT_CONFIG_NOSYSTEM`, `HOME`). Listede olmayan her değişken (belirteç, API anahtarları, `STITCH_API_KEY` gibi) çocuğa geçmez.
- **Süreç kapsama.** Köprü açılışta kendini `KILL_ON_JOB_CLOSE` Job Object'ine alır; başaramazsa servis açılmaz (bunu kapatan ayar yoktur). Başlattığı her süreç ayrıca kendi job'ına eklenir; eklenemezse süreç ağacı öldürülür ve iş "Süreç köprünün Job Object'ine eklenemedi ve durduruldu." ile düşer; süreç 5 saniyede çıkmazsa ileti "…eklenemedi ve durdurulamadı." olur. Asıl hata günlüğe yazılır. Her `claude` ve doğrulama komutunun ayrıca kendi job'ı vardır: koşu nasıl biterse bitsin (hata, iptal, zaman aşımı dahil) ağacından kalan süreçler öldürülür ve en çok 5 saniye beklenir; Gradle gibi arka planda kalan yardımcılar da ölür, sonraki derleme yavaşlayabilir. Bitirilemezse iş "Koşunun süreçleri durdurulamadı; köprüyü yeniden başlat." ile düşer, yarım iş commit'lenmez ve köprü kapanana dek sıradaki her iş git'e dokunmadan aynı iletiyle düşer. Sınır: süreç başlatma ile job'a ekleme arasında doğan torun ve başka bir hizmete (görev zamanlayıcı, WMI) başlattırılan süreç yakalanmaz; B4 ve N1 açıktır. Köprü nasıl ölürse ölsün (`Stop-Process -Force` dahil) `claude`, `flutter`, `dart`, `git` ve onların torunları da ölür.
- **Git sertleştirme.** Her `git` çağrısı `-c core.hooksPath=NUL -c credential.helper=` taşır: proje deposundaki hook'lar çalışmaz, kimlik yardımcısı çağrılmaz. Depo ayarındaki filtre ve takma adlar bundan etkilenmez.
- **Silme yok.** Köprü proje klasöründen hiçbir şey silmez; eski `git clean -fdX` kaldırıldı. Önceki maddenin yok sayılan derleme çıktıları (`build/`, `.dart_tool/`) sonraki dala taşınır; temizlik F0-2'nin atılabilir çalışma alanına kalır. Proje kurulumu ya da kaydı yarıda kalırsa klasör de silinmez: hata klasörün adını söyler, aynı kimlikle yeniden deneme klasör dolu olduğu için `409` alır; klasörü sen kaldırırsın.
- **Yerel exclude.** Her aşamanın başında köprü `.git/info/exclude` içinde `# founder-os:begin` … `# founder-os:end` bloğunu tutar (sır kalıpları: `.env`, `.env.*` ama `.env.example` değil, `key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.pfx`, `*.pem`, `*.key`, `*.p8`, `*.mobileprovision`; ve makineye özgü Flutter dosyaları). Blok dışındaki satırlara dokunulmaz. `.git` gerçek bir klasör değilse yazılmaz ve iş düşer.
- **Yol kapısı.** Köprü commit'ten önce index'in boş olduğunu denetler; değilse "Index köprü dışında değiştirilmiş; commit atılmadı." ile düşer ve hiçbir şeye dokunmaz. `add -A`'dan sonra aşamalanan yolların herhangi bir bileşeni korumalı adsa (yukarıdaki sır kalıpları) commit atılmaz: "Korumalı dosya commit'e giremez: <yollar>". Korumalı bir dosyanın silinmesi engellenmez. Birleştirmede gerçek sonuç aynı denetimden geçer; ihlalde köprü yalnız kendi açtığı birleştirmeyi geri alır. Otomatik `reset` yoktur: index ve dosyalar olduğu gibi kalır, sonraki koşu temizlik denetiminde durur, dosyayı sen çıkarırsın (`git restore --staged <yol>`). Sınır: denetim uç ağaca bakar; dalın ara commit'lerinde eklenip silinmiş bir sır geçmişte kalır (geçmiş taraması F0-5).
- **Bağ reddi.** Köprü `add`, `switch` ve `merge`'den önce git'in dokunacağı yolları (izlenen, yeni ve hedef daldaki dosyalar) ve üst klasörlerini denetler. Biri dizin bağlantısı, sembolik bağ ya da (Windows'ta) sabit bağsa hiçbir şey değişmez ve iş "Proje klasöründe bağ bulundu; git işlemi yapılmadı: <yollar>" ile düşer. Bağı köprü silmez, sen kaldırırsın; depoya bilerek konmuş sembolik bağı olan proje de reddedilir. Yok sayılan klasördeki bağ, o yolda hedef dalın dosyası yoksa engellemez. Koşudan kalan süreçler git adımından önce bitirilir (bkz. Süreç kapsama). Commit yalnız taranmış ve değişmiş yolları ekler, commit'ten önce taramayı yineler ve eklenenle diskteki dosyayı karşılaştırır. Arada bir şey değiştiyse commit atılmaz ve iş yeniden taramanın bağ iletisi, "Dosyalar commit sırasında değişti; commit atılmadı: <yollar>" ya da git'in kendi hatasıyla düşer; index ve dosyalar olduğu gibi kalır. Sınır: `switch` ve `merge` için yarış koruması yalnız koşunun süreçlerinin bitmiş olmasıdır; tarama ile bu adımlar arasında başka bir sürecin kurduğu bağ yakalanmaz. B4 açıktır.
- **Yerel karar reddi.** Bkz. `Bridge__AllowLocalDecisions`: kapı kararı yalnız telefondan verilir; bilgisayardan gelen karar `403` alır.
- **Gözetimsiz başlatma reddi.** Köprü `--gozetimsiz` argümanıyla (değeri ne olursa olsun) ya da `false` dışında bir `Bridge__Unattended` değeriyle başlatılırsa "Köprü gözetimsiz başlatılamaz, servis açılmadı." yazar ve `1` koduyla çıkar; veritabanı açılmaz, kapı dinlenmez, eşleştirme kodu yazılmaz. Her yapılandırma kaynağı ayrı okunur: birindeki `false` ötekindeki bayrağı geçersiz kılmaz. `yedek` ve `geri-yukle` etkilenmez. Bu bir güvenlik sınırı değildir: bayrak verilmeden yapılan gözetimsiz başlatmayı yakalamaz ve aynı hesap bu denetimi değiştirebilir; N1 açık kalır.

## Yeniden deneme ve kurtarma

- Köprünün bütün commit'leri (birleştirme dahil) makinenin git ayarından bağımsız olarak `Founder OS <kopru@founder-os.local>` kimliğiyle atılır.
- Ajanın izni olmayan bir araç çağrısı akışta kısa bir `tool` olayı olarak görünür: `Reddedildi: <araç>` (alt ajandaysa alt ajanın adıyla).
- `retry` yalnız projenin **son** işi `failed` ya da `cancelled` ise çalışır. `develop` yeniden denenirse yeni işin kimliğinden yeni bir dal açılır; eski dal (yarım kalan iş `wip: yarım kalan geliştirme` commit'iyle) olduğu gibi durur. Düşen ya da iptal edilen `develop` koşusunda köprü `main`'e dönmez, dalda kalır (dalda eklenen `.gitignore` yüzünden yok sayılan dosyalar `main`'de izlenmeyen dosya olarak kalıp `retry`'ı kirli ağaçla engellemesin diye); yeni dal yine `main`'den açılır.
- Proje klasöründe commit edilmemiş değişiklik varsa `retry` iş açmaz, `409` döner; önce klasörü elle temizle ya da commit et (`git status`), sonra yeniden dene.
- Köprü koşu sırasında kapanırsa yeniden açılışta o iş "Köprü yeniden başladı, koşu yarıda kaldı." ile `failed` olur (yarım geliştirme dalda saklanır, klasör dalda kalır); sıradaki işler kuyruğa geri girer, işi bitmiş ya da onaylanmış projeler kaldıkları yerden ilerler. Yarıda kalan işi `retry` ile yeniden başlat.
- Geliştirici hiçbir dosya değiştirmezse iş "Geliştirici hiçbir değişiklik yapmadı." ile düşer ve inceleme açılmaz. Klasör geliştirme dalında kalır (`main`'e dönülmez); ağaç temiz olduğundan `retry` yeni işi açar.

## Telefondan erişim (Tailscale)

1. Bilgisayara ve telefona Tailscale kur, ikisinde de aynı hesapla giriş yap.
2. Bilgisayarın Tailscale adresini öğren: `tailscale ip -4`.
3. Köprüyü o adreste de dinlet:

```powershell
[Environment]::SetEnvironmentVariable('Bridge__Urls','http://127.0.0.1:5080;http://<tailscale-ip>:5080','User')
```

4. Köprüyü yeni bir pencerede yeniden başlat. Windows Güvenlik Duvarı izin sorarsa yalnız **Özel** ağa izin ver.
5. Telefon tarayıcısından `http://<tailscale-ip>:5080/api/health` aç; `{"status":"ok"}` görmelisin.
