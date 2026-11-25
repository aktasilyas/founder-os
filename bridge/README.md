# Founder OS köprüsü

Windows bilgisayarda çalışan küçük bir .NET servisi. Bir fikirden proje açar ve onu altı aşamalı bir hattan geçirir: araştırma → kapsam → geliştirme → doğrulama → inceleme → birleştirme. Her ajan aşaması `claude -p` ile koşar; doğrulama ve birleştirmeyi köprü kendisi yapar; olaylar canlı akar (SSE), çıktılar proje klasörüne yazılır ve git'e commit edilir. İki kapıda senin kararın beklenir: kapsam onayı ve birleştirme onayı. Ajan kuralları: `AGENTS.md`. Tasarım: `../docs/superpowers/specs/2026-11-25-ajan-takimi-ilk-dilim-design.md`. Plan: `../docs/superpowers/plans/2026-11-25-k2-takim-ve-asamalar.md`.

## Gerekenler

- .NET 8 çalışma zamanı ve bir .NET SDK (8 ya da 9).
- `git` PATH'te (proje klasörleri git deposudur; köprü commit, dal ve birleştirmeyi kendisi yapar, uzak depo eklemez).
- Flutter SDK PATH'te (geliştirici aşaması `flutter`/`dart` komutlarını çalıştırır).
- Claude Code CLI kurulu ve **abonelikle giriş yapılmış**: bir PowerShell penceresinde `claude auth login`, ardından `claude auth status` → `"loggedIn": true`. Köprü API anahtarı kullanmaz; çocuk süreçten `ANTHROPIC_*`, `CLAUDE_CODE_*` ve `CLAUDECODE` değişkenleri çıkarılır.

## Ortam değişkenleri

| Değişken | Zorunlu | Varsayılan | Not |
|---|---|---|---|
| `Bridge__Token` | evet | — | En az 32 karakter. İstekler `Authorization: Bearer <değer>` taşır. Repoya ve günlüklere yazılmaz. |
| `Bridge__ProjectsRoot` | evet | — | Proje klasörlerinin kökü, ör. `C:\FounderOS\projeler`. Her proje `<kök>\<projectId>` içinde bir git deposudur. |
| `Bridge__DbPath` | hayır | `%LOCALAPPDATA%\FounderOS\bridge.db` | SQLite dosyası. Eski dosya (K1: v1, K2: v2) ilk açılışta v3'e geçer; eski işler ve olaylar korunur. |
| `Bridge__ClaudePath` | hayır | `claude` | PATH'te `claude.exe`, sonra `claude.cmd` aranır; npm sarmalayıcısıysa yanındaki `claude.exe` kullanılır. |
| `Bridge__Urls` | hayır | `http://127.0.0.1:5080` | Birden çok adres `;` ile. |
| `Bridge__RolesDir` | hayır | repo içindeki `bridge/roles` | Beş rol dosyası (`degismez-kurallar.md`, `arastirmaci.md`, `sef.md`, `gelistirici.md`, `inceleyici.md`) buradan okunur. |
| `Bridge__TemplatesDir` | hayır | repo içindeki `bridge/templates/proje` | Yeni proje klasörünün şablonu. |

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

Geliştirme komutları: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.

## Telefon eşleştirmesi

Köprü her açılışta 6 haneli bir kod üretir ve konsola tek satır yazar: `Eşleştirme kodu: 123456 (10 dakika geçerli)`. Telefon `POST /api/pair` ile `{"code":"123456"}` gönderir; doğruysa `200 {"token":"…"}` döner ve kod tükenir. Yanlış, süresi dolmuş (açılıştan 10 dakika sonra) ya da tükenmiş kod `403 {"error":"Kod yanlış ya da süresi dolmuş."}` verir; 5 yanlış denemeden sonra kod geçersizleşir (doğru kod da reddedilir). Yeni kod yalnız köprü yeniden başlatılınca üretilir. Bu uç belirteçsizdir; kod başka hiçbir yerde yazılmaz, belirteç hiç yazılmaz.

## Aktif proje sınırı

Aktif proje: arşivsiz ve evresi `working`, `awaitingDecision` ya da `failed` olan proje; `merged` ve `stopped` sayılmaz. İki aktif projeyle `POST /api/projects` şunu döner ve klasör açmaz:

```json
{"error":"En çok 2 aktif proje olabilir.","rule":"activeProjects","active":[{"id":"…","name":"…"},{"id":"…","name":"…"}]}
```

Gövdeye `overrideReason` (kırpılmış, boş değil, en çok 500 karakter) eklenirse proje açılır ve ilk işe `kullanici` ajanıyla `status` olayı yazılır: `Sınır aşıldı: <gerekçe>`. Boş ya da boşluktan ibaret gerekçe sınırı aşmaz (`409`); 500 karakterden uzunu `400`. Sınır kodda tek sabittedir (`ProjectLimits.MaxActiveProjects`).

## Aşamalar ve kapılar

| Aşama | Ajan (olaylarda) | Araçlar | Çıktı (proje klasöründe) | Commit | Sonra |
|---|---|---|---|---|---|
| `research` | `arastirmaci` | `Read,Glob,Grep,WebSearch,WebFetch` | `cikti/arastirma.md` | `docs: arastirma` | kendiliğinden `scope` |
| `scope` | `sef` | `Read,Glob,Grep,WebSearch,WebFetch` | `cikti/kapsam.md` | `docs: kapsam` | **kapı `kapsam`** |
| `develop` | `gelistirici` | `Read,Glob,Grep,Edit,Write,Bash` (Bash yalnız `flutter`, `dart`; `pub publish` reddedilir) | kod + `cikti/gelistirme.md`, `cikti/degisiklik.patch` | `feat: ilk özellik`, `docs: degisiklik` (dal `ozellik/<işin ilk 8 hanesi>`) | kendiliğinden `verify` |
| `verify` | `kopru` (ajan yok) | — (köprü `flutter pub get`, `flutter analyze`, `flutter test` koşar; her biri en çok 10 dakika, biri düşerse sonrakiler koşmaz) | `cikti/dogrulama.md` | `chore: dogrulama` (aynı dalda; komutların değiştirdiği `pubspec.lock` gibi dosyalar da girer) | geçerse kendiliğinden `review`; düşerse iş `failed` ("Doğrulama başarısız: <komut>" + çıktının sonu), `retry` doğrulamayı yeniden koşar. Proje kökünde `pubspec.yaml` yoksa komut koşmaz, "Doğrulama komutu tanımlı değil; testler koşulmadı." olayıyla geçer |
| `review` | `inceleyici` | `Read,Glob,Grep` | `cikti/inceleme.md` | `docs: inceleme` (aynı dalda) | **kapı `birlestirme`** |
| `merge` | `kopru` (ajan yok) | — | — | `merge: ilk özellik` (`--no-ff`, `main`'e) | biter |

Süre sınırı: `develop` 45 dakika, diğerleri 30. Aynı anda tek koşu çalışır. Her aşama başında proje klasörünün ağacı temiz olmalıdır; değilse iş "Proje klasöründe commit edilmemiş değişiklik var; aşama başlatılmadı." ile düşer.

Proje evresi (`phase`): `working` (bir aşama sırada ya da koşuyor), `awaitingDecision` (kapıda; `gate` alanı hangi kapı), `stopped` (bir kapı reddedildi), `failed` (son iş hata verdi ya da iptal edildi; `retry` ile sürer), `merged` (birleştirme bitti).

İş durumları: `queued` → `running` → `done` (kapısız aşama) ya da `waitingGate` → `approved`/`rejected`; ayrıca `failed`, `cancelled`. Olay türleri: `status`, `message`, `tool`, `gate`, `result`, `error`. Ajan adları: `arastirmaci`, `sef`, `gelistirici`, `inceleyici`, `kopru` (köprü), `kullanici` (karar ve iptal); alt ajan çıkarsa kendi adıyla görünür.

## Uçlar

| Uç | Ne yapar |
|---|---|
| `GET /api/health` | belirteçsiz; `{"status":"ok","activeProjectLimit":2}` (sayı `ProjectLimits.MaxActiveProjects` sabitinden) |
| `POST /api/pair` | belirteçsiz; `{"code":"123456"}` → `200 {"token":"…"}` ya da `403 {"error":"Kod yanlış ya da süresi dolmuş."}` (bkz. Telefon eşleştirmesi) |
| `POST /api/projects` | `{"id","name","idea"}` → `201`, `Location: /api/projects/{id}`; klasörü şablondan kurar, ilk commit'i atar, `research` işini sıraya koyar. `id`: küçük harf, rakam ve `-`, en çok 40 karakter, harf ya da rakamla başlar. `name` en çok 80, `idea` en çok 8000 karakter. İsteğe bağlı `overrideReason` (en çok 500 karakter) aktif proje sınırını aşar (bkz. Aktif proje sınırı). Hatalar: `400 {"error":"…"}`; aynı kimlik `409 {"error":"Bu kimlikle bir proje zaten var.","rule":"projectIdTaken"}`; dolu klasör ya da sınır da `409` |
| `GET /api/projects` | arşivlenmemiş projeler, yeni → eski: `id, name, idea, createdAt, archivedAt, phase, stage, gate, branch, lastEventAt, lastActivity` (`lastEventAt` = projenin son olayının zamanı; `lastActivity` = `message` dışındaki son olay `{"agent","type","text","ts","stage"}`, olay yoksa `null`; ayrıntı yanıtında da vardır); `?archived=true` ile yalnız arşivliler |
| `GET /api/projects/{id}` | aynı alanlar + `jobs` (eski → yeni); arşivli proje de okunur; bilinmeyen proje `404` |
| `DELETE /api/projects/{id}` | projeyi arşivler → `204` (zaten arşivliyse de `204`); bilinmeyen proje `404 "Proje bulunamadı."`; koşan ya da sıradaki işi varsa `409 "Projenin süren işi var; önce iptal et."`. Yalnız `archivedAt` yazılır; işler, olaylar ve proje klasörü kalır. Arşivli projenin kimliğiyle yeni proje açılamaz (`409`), zinciri ilerlemez |
| `GET /api/projects/{id}/events` | SSE, projenin bütün işleri (sonradan açılanlar dahil): `id: <globalId>`, `event: <tür>`, `data: {"jobId","seq","ts","agent","type","text","stage","globalId"}`; `Last-Event-ID` = son görülen `globalId`; 15 sn'de bir `: ping` |
| `GET /api/jobs?projectId=` | iş listesi, yeni → eski |
| `GET /api/jobs/{id}` | iş (`result`, `error`, `decisionNote` dahil) |
| `GET /api/jobs/{id}/events` | SSE, yalnız o iş: `id: <seq>`, `Last-Event-ID` = `seq` |
| `POST /api/jobs/{id}/decision` | `{"approve":true|false,"note":"…"}` (ret için `note` zorunlu); iş `waitingGate` değilse `409`. Onay hattı ilerletir (kapsam → geliştirme, inceleme → birleştirme); ret durdurur |
| `POST /api/jobs/{id}/cancel` | `queued`/`running` → `cancelled`; değilse `409` |
| `POST /api/jobs/{id}/retry` | projenin son işi `failed`/`cancelled` ise aynı aşamayı yeni bir işle sıraya koyar → `201` + yeni iş; değilse `409 "Bu iş yeniden denenemez."`. Proje klasöründe commit edilmemiş değişiklik varsa iş açılmaz: `409 "Proje klasöründe commit edilmemiş değişiklik var. Önce klasörü temizle ya da commit et."` |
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

Projenin evresini ve işlerini oku (`phase`, `stage`, `gate`, `branch`; kapıdaki işin kimliği `jobs` listesinin sonundadır):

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

## Yeniden deneme ve kurtarma

- Köprünün bütün commit'leri (birleştirme dahil) makinenin git ayarından bağımsız olarak `Founder OS <kopru@founder-os.local>` kimliğiyle atılır.
- Ajanın izni olmayan bir araç çağrısı akışta kısa bir `tool` olayı olarak görünür: `Reddedildi: <araç>` (alt ajandaysa alt ajanın adıyla).
- `retry` yalnız projenin **son** işi `failed` ya da `cancelled` ise çalışır. `develop` yeniden denenirse yeni işin kimliğinden yeni bir dal açılır; eski dal (yarım kalan iş `wip: yarım kalan geliştirme` commit'iyle) olduğu gibi durur. Düşen ya da iptal edilen `develop` koşusunda köprü `main`'e dönmez, dalda kalır (dalda eklenen `.gitignore` yüzünden yok sayılan dosyalar `main`'de izlenmeyen dosya olarak kalıp `retry`'ı kirli ağaçla engellemesin diye); yeni dal yine `main`'den açılır.
- Proje klasöründe commit edilmemiş değişiklik varsa `retry` yine `201` döner ama yeni iş hemen düşer; önce klasörü elle temizle ya da commit et (`git status`), sonra yeniden dene.
- Köprü koşu sırasında kapanırsa yeniden açılışta o iş "Köprü yeniden başladı, koşu yarıda kaldı." ile `failed` olur (yarım geliştirme dalda saklanır, klasör `main`'e döner); sıradaki işler kuyruğa geri girer, işi bitmiş ya da onaylanmış projeler kaldıkları yerden ilerler. Yarıda kalan işi `retry` ile yeniden başlat.
- Geliştirici hiçbir dosya değiştirmezse iş "Geliştirici hiçbir değişiklik yapmadı." ile düşer ve inceleme açılmaz.

## Telefondan erişim (Tailscale)

1. Bilgisayara ve telefona Tailscale kur, ikisinde de aynı hesapla giriş yap.
2. Bilgisayarın Tailscale adresini öğren: `tailscale ip -4`.
3. Köprüyü o adreste de dinlet:

```powershell
[Environment]::SetEnvironmentVariable('Bridge__Urls','http://127.0.0.1:5080;http://<tailscale-ip>:5080','User')
```

4. Köprüyü yeni bir pencerede yeniden başlat. Windows Güvenlik Duvarı izin sorarsa yalnız **Özel** ağa izin ver.
5. Telefon tarayıcısından `http://<tailscale-ip>:5080/api/health` aç; `{"status":"ok"}` görmelisin.
