# K1 köprü çekirdeği — rapor

Plan: `docs/superpowers/plans/2026-11-25-k1-kopru-cekirdegi.md`

## Durum

**Bitti — İlyas'ın kabulünü bekliyor.** Görev 1–7 commit'li ve push edildi.

## Kaldığı yer

- Son biten: Görev 7 (gerçek koşu ve kabul). Commit: `docs(bridge): readme and first real run`. Önceki: Görev 6 `cece1fa`, Görev 5 `0249c26`, Görev 4 `3d32b93`, Görev 3 `a4c3bf1`, Görev 2 `8460e15`, Görev 1 `ee14f95`.
- Sıradaki: yok (K1 bitti). İlyas'ın kabulü ve Tailscale adımı; sonra mimarın K2/K3 planları.
- Yarım kalan: yok.

## Plandan sapmalar

- Görev 1: deneme koşuları ortamdan yalnız iki `ANTHROPIC_*` değişkeni değil, bütün `ANTHROPIC_*` ve `CLAUDE*` değişkenleri çıkarılarak yapıldı. Neden: ajan masaüstü uygulamasının içinde çalışıyor; ortamda ana oturuma ait `ANTHROPIC_BASE_URL`, `CLAUDE_CODE_*` değişkenleri vardı. Köprünün başlatacağı süreci temsil etmek için temiz ortam gerekiyordu. Köprünün kendisi (Görev 5) de aynı nedenle `CLAUDE_CODE_*`/`CLAUDECODE` değişkenlerini çıkaracak; böylece köprü bir Claude oturumunun içinden başlatılsa bile çocuk süreç kendi girişini kullanır.
- Görev 1: `alt-ajan.jsonl` ve `hata.jsonl` rol dosyalarıyla değil nötr bir sistem istemiyle alındı; rol dosyalarıyla araştırmacı isteği kendisi reddetti ve gerçek alt ajan/izin reddi satırı oluşmadı. Ek örnek `giris-yok.jsonl` (düşmüş giriş).
- `net10.0` SDK'sı yok; `net8.0` hedeflendi (plan bunu öngörüyor).
- Görev 2: `dotnet new xunit` şablonunun eklediği `coverlet.collector` onaylı paket listesinde olmadığı için kaldırıldı. Test paketleri şablonun sürümleri: `Microsoft.NET.Test.Sdk` 17.8.0, `xunit` 2.5.3, `xunit.runner.visualstudio` 2.5.3 (onaylı listede). `SystemClock` (`IClock` gerçeklemesi) `Application/IClock.cs` içinde. `ProjectId` deseni `$` yerine `\z` ile bitiyor (sondaki `\n` kabul edilmesin diye; teste `"a\n"` eklendi).
- Görev 3: alt ajan adı önce satırdaki `subagent_type` alanından, yoksa `Agent`/`Task` `tool_use.id` eşlemesinden, o da yoksa `alt-ajan` olarak okunuyor (örnekler alanı doğrudan taşıdığı için). `thinking` blokları ve boş `text` olay üretmiyor. Araç özeti girdideki `query`, `url`, `pattern`, `file_path`, `path`, `command`, `description`, `prompt` alanlarından ilk dolu olan; hiçbiri yoksa ham JSON. Sonuç satırında `result` boşsa olay metni "Koşu bitti." / "Ajan hata bildirdi.". Planın testlerine ek: `giris-yok` örneği `Error` + `IsFinal`, tuhaf biçimli satırlar istisna atmaz, eşleme/varsayılan alt ajan adı.
- Görev 4: saklanan enum metinleri camelCase (`queued`, `waitingGate`, `research`, `status`…; API ile aynı), dönüşüm `Domain/Names.cs`. `TryMoveAsync` izinsiz geçişte (`JobTransitions.CanMove` yanlış) `InvalidOperationException` fırlatır; durum eşleşmezse plandaki gibi `null`. `CreateAsync` olayının ajanı `kopru`. Veritabanı WAL kipinde. `EventHub`'a testler için `SubscriberCount(jobId)` eklendi; kanal bir olayı atlayarak getirirse aradakiler depodan tamamlanır (ek güvence). `ListByStatusAsync` eski → yeni sıralar (açılışta kuyruğa sırayla girmesi için).
- Paket: `Microsoft.Data.Sqlite` 8.0.11 (onaylı listede; MIT; SQLite deposu için).
- Görev 5:
  - `ClaudeCliRunner` ortamdan iki `ANTHROPIC_*` değişkeni yerine bütün `ANTHROPIC_*`, `CLAUDE_CODE_*` ve `CLAUDECODE` değişkenlerini çıkarır (Görev 1'deki neden: köprü bir Claude oturumunun içinden başlatılırsa ana oturumun `ANTHROPIC_BASE_URL` gibi değişkenleri çocuk koşuyu bozar).
  - `Bridge__ClaudePath` varsayılanı `claude`: PATH'te önce `claude.exe`, sonra `claude.cmd` aranır; npm `claude.cmd` bulunursa yanındaki `node_modules\@anthropic-ai\claude-code\bin\claude.exe` doğrudan başlatılır.
  - İstem = fikir metninin kendisi (ek sarmalama yok); rol talimatları sistem istemi dosyasında. Sistem istemi dosyası koşudan sonra silinir.
  - Çıkış kodu 0 değil ama sonuç satırı hatasızsa: "Koşu hata koduyla bitti (çıkış kodu N)." (planda bu durum tanımlı değildi). `is_error` sonucu çıkış kodu 0 olsa da `Failed`.
  - Koşu başlatılamazsa (ör. `claude` bulunamadı): `Failed`, "Koşu başlatılamadı: <istisna iletisi>".
  - Köprü kapanırken koşan iş `Running` bırakılır (süreç ağacı öldürülür); açılış kurtarması onu "Köprü yeniden başladı, koşu yarıda kaldı." ile `Failed` yapar.
  - `SessionId` işe koşu bitiminde (kapı, hata ya da iptal geçişiyle aynı transaction'da) yazılır; koşu sürerken ayrı bir yazma yok.
  - `JobQueue`'ya işçinin kullandığı `BeginRun`/`EndRun`/`DequeueAsync` (internal) eklendi. İşçi geçersiz `projectId`'yi ve `ProjectsRoot` dışına çıkan yolu ikinci kez denetler ("Proje kimliği geçersiz.").
  - `BridgeOptions`'a `TempDir` ve `RunTimeout` (30 dk) eklendi; `Validate()` Görev 6'da kullanılacak. `RolesDir` varsayılanı: çalışan dosyadan yukarı doğru `roles/degismez-kurallar.md` taşıyan ilk klasör (repo içindeki `bridge/roles`).
- Görev 5 Step 4 (elle, `dotnet test` dışında): `ClaudeCliRunner` scratchpad'deki atılabilir bir konsoldan, rol dosyalarıyla ve "İki cümleyle Ankara'yı anlat." istemiyle çalıştırıldı: çıkış 0, `Status` 3090 ms'de, `Message` 6548 ms'de, `Result` 6585 ms'de geldi (akış canlı), atlanan satır 0, stderr boş, Türkçe karakterler doğru. Bu, ajanın masaüstü uygulamasındaki oturumunun içinden başlatıldı; ortam temizliği sayesinde çocuk süreç kendi abonelik girişini kullandı.

- Görev 6:
  - Ayarlar `app.Build()` sonrasında DI'daki `BridgeOptions` üzerinden doğrulanır (test sunucusunun ayarları da görülsün diye); geçersizse nedenler stderr'e Türkçe yazılır ve `InvalidOperationException` ("Köprü ayarları geçersiz, servis açılmadı: …") fırlatılır. Rol dosyalarının varlığı da denetlenir.
  - Belirteç karşılaştırması iki tarafın SHA-256 özeti üzerinden `CryptographicOperations.FixedTimeEquals` ile (uzunluk da sızmaz).
  - Ek doğrulama iletileri (planda yoktu): boş gövde "İstek gövdesi boş olamaz.", `approve` alanı yoksa "Karar (approve) belirtilmeli.", iptal edilemeyen iş "Bu iş iptal edilemez." (409), bulunamayan iş `404 {"error":"İş bulunamadı."}`.
  - Karar ve iptal olaylarının ajanı `kullanici`; metin "Onaylandı." / "Onaylandı: <not>" / "Reddedildi: <not>" / "İptal edildi.". Onayda not isteğe bağlı.
  - Koşan işin iptali: `JobQueue.TryCancel` ile süreç durdurulur, uç durum `Running`'den çıkana dek en çok 10 sn bekleyip işi döner (`200`, `cancelled`).
  - SSE `Content-Type: text/event-stream; charset=utf-8`, `Cache-Control: no-cache`; `Last-Event-ID` başlığı; akış istemci kapatana dek açık kalır (iş bitince kapanmaz).
- Paket: `Microsoft.AspNetCore.Mvc.Testing` 8.0.11 (onaylı listede; MIT; `WebApplicationFactory` ile API testleri için; yalnız test projesinde).

- Görev 7: `setx` yerine eşdeğeri `[Environment]::SetEnvironmentVariable(..., 'User')` kullanıldı (değer komut satırına ve ekrana düşmesin diye). İlk denemede PowerShell 5.1'de `RandomNumberGenerator.GetBytes(int)` bulunmadığı için bir an 1 karakterlik değer yazıldı; hemen 48 karakterlik değerle değiştirildi. Değer hiçbir yere yazılmadı; günlükler, SSE kayıtları ve veritabanında arandı, bulunmadı.
- Görev 7 Step 4: köprü kapatma, Ctrl+C yerine `Stop-Process -Force` ile yapıldı (arka planda çalışan sürece Ctrl+C gönderilemiyor). Bu, zarif kapanıştan daha sert bir durum; sonucu aşağıda.

## Gerçek koşu (Görev 7)

Ortam: köprü `dotnet run` ile `http://127.0.0.1:5080`'te, `Bridge__ProjectsRoot = C:\FounderOS\projeler`, belirteç 48 karakter (kullanıcı ortam değişkeni). İş: `projectId: "deneme"`, girdi "Serbest çalışanlar için fatura ve tahsilat takibi yapan mobil uygulama".

- **Süre:** iş 14:58:44'te sıraya girdi, `gate` 15:00:21'de geldi: ~1 dk 37 sn.
- **Olaylar:** 27 olay — `status` 3, `tool` 21, `message` 1, `result` 1, `gate` 1. Ajanlara göre: `sef` 12, `web-fetch` 12 (alt ajan, iki kez çağrıldı), `kopru` 3. Araçlar: `ToolSearch`, 6 `WebSearch`, 2 `Agent`, 12 `WebFetch`. Atlanan satır yok.
- **Akış:** olaylar koşu sürerken `curl -N` ile canlı geldi.
- **Yeniden bağlanma (Step 3):** koşu sürerken ilk bağlantı 4 sn sonra kesildi (son `id: 10`), `Last-Event-ID: 10` ile yeniden bağlanıldı: `11`–`24` geldi; iki bağlantının birleşimi 1–24, boşluk ve yineleme yok.
- **Çıktı dosyası:** `C:\FounderOS\projeler\deneme\cikti\arastirma-75e3ffe2-ae55-476e-bbbe-00d5fec3a51e.md`, 6372 bayt, 28 satır, BOM'suz UTF-8; altı başlık: Özet, Rakipler, Şikâyetler, Talep sinyali, Riskler, Öneri. Türkçe karakterler doğru (₺ dahil).
- **Karar (Step 4):** `approve: true, note: "kabul denemesi"` → `approved`, `decisionNote` dolu.
- **Kapanışta kurtarma (Step 4):** ikinci iş ("Küçük kafeler için stok ve sipariş takibi yapan uygulama") `running` iken köprü süreci öldürüldü ve yeniden başlatıldı: iş `failed`, hata tam olarak "Köprü yeniden başladı, koşu yarıda kaldı.", son olay `error` (seq 8).
- **Abonelik kullanımı:** koşular `claude.ai` girişiyle (Max) çalıştı, `apiKeySource: "none"`; akışta `rate_limit_event` satırları `status: "allowed"` dedi. Bu iki koşu ve Görev 1/5 denemeleri sınıra takılmadı. Çıktıdaki `total_cost_usd` abonelikte bilgi amaçlı bir tahmin, ücret değil.

Araştırma dosyasının ilk 20 satırı:

```markdown
## Özet
Fikir şu: serbest çalışanlar (yazılımcı, tasarımcı, danışman, avukat vb.) için kesilen makbuz ve faturaları, kimin ödediğini, kimin geciktirdiğini ve ne kadar alacak kaldığını tek ekranda gösteren bir mobil uygulama. Çözdüğü sorun belge düzenlemek değil, parayı tahsil etmek. Kullanıcılar takibi şu an e-posta, tablo, takvim ve hafızayla dağınık biçimde yapıyor. Türkiye'de serbest meslek erbabı ciro sınırı olmadan e-SMM düzenlemek zorunda (Paraşüt'ün aktardığına göre, GİB metninden doğrulanmadı). Bu nedenle uygulama ya e-SMM'yi kendisi kesmek ya da mevcut araçlarla bağlantı kurmak zorunda kalacak.

## Rakipler
- **Paraşüt**: KOBİ ve serbest meslek için ön muhasebe ve e-SMM. "e-Fatura Programı" 1.800 ₺ + KDV tek seferlik ödeniyor (aylık 150 ₺ + KDV'ye denk), içinde 120 kontör hediye. "e-Fatura + Ön Muhasebe" aylık 670 ₺ + KDV, yıllığı 8.040 ₺ + KDV. Mobil uygulama yalnızca ikinci pakette var. Kontör fiyatı 100 adet için 400 ₺ + KDV, 12 ay geçerli. Bunlara ayrıca mali mühür ekleniyor; sayfadaki 2026 fiyatları birbiriyle çelişiyor: 1.740 TL ve 2.040 TL. Bıraktığı boşluk: genel bir muhasebe aracı, serbest çalışan için ağır ve pahalı. Fiyat sayfasında tahsilat hatırlatması geçmiyor; başka bir sayfası müşteriye otomatik hatırlatma e-postası gönderdiğini söylüyor, ama o sayfayı açmadım. https://www.parasut.com/on-muhasebe-fiyatlari/makbuzlu ve https://www.parasut.com/kullanim-kilavuzu/e-serbest-meslek-makbuzuna-gecmenin-maliyeti-nedir
- **Ruul**: Faturayı serbest çalışan adına kesiyor, ödemeyi kart ya da havaleyle topluyor ve bir iş günü içinde aktarıyor. Ödeme Takipçisi müşteriye en çok üç hatırlatma e-postası gönderiyor. Ücret: kayıt ve aylık ücret yok. Sayfadaki bağlantı metnine göre ödenen fatura başına %5, ayrıntılı fiyat sayfasını açmadım. Bıraktığı boşluk: aracı olarak her faturadan pay alıyor, yurt dışı müşteriye odaklı. Kullanıcının kendi e-SMM'sini ve yurt içi alacaklarını takip etmiyor. https://ruul.io/tr/odeme-tahsilati
- **Tahsilat Takip**: Türkçe ve İngilizce, KOBİ ve serbest çalışan için ödeme takibi. Vadeden önce ve gecikmede SMS ve e-posta hatırlatması, nakit akışı panosu sunuyor. Fiyat bulunamadı, yalnızca 30 gün ücretsiz deneme yazıyor. Bıraktığı boşluk: belge kesmiyor. Product Hunt'ta 2 oy var ve hiç yorum yok, yani tutunmadığı görülüyor. https://www.producthunt.com/products/tahsilat-takip
- **e-Uyum (Uyumsoft)**: Ücretsiz iOS uygulaması; e-Fatura, e-Arşiv, e-SMM ve e-MM düzenleyip listeliyor. Fiyat: uygulama ücretsiz, hizmet ücreti bulunamadı. Bıraktığı boşluk: yalnızca belge düzenliyor, tahsilat ve gecikme takibi yok. App Store'da puan gösterecek kadar değerlendirme yok. https://apps.apple.com/app/id1489134985

## Şikâyetler
- Paraşüt'ün Şikayetvar sayfasında 388 şikâyet var, memnuniyet puanı 56/100, ortalama yanıt süresi 55 saat. Öne çıkan konular: geciken ya da kalıp yanıtlı destek, banka entegrasyonunun ödemeleri göstermemesi, iptal edilemeyen üyelik, kullanılmayan kontörlerin iade edilmemesi. Örnek şikâyet başlığı: "Banka Entegrasyonu Sorunu Ödemeleri Gösteremiyor Ve Destek Yanıt Vermiyor". https://www.sikayetvar.com/parasut
- Serbest çalışanlar faturaları Gmail, tablo, takvim ve notlarla takip ediyor; yazının ifadesiyle "Nothing worked together." Kimin borçlu olduğunu ve ne kadar alacak kaldığını net söyleyemiyorlar. Hatırlatma göndermenin müşteri ilişkisini bozmasından da çekiniyorlar. Bu yazı bir ürün tanıtımı ve "50 görüşme" iddiasının yöntemi verilmemiş, yani zayıf kaynak. https://dev.to/priya__008/i-interviewed-50-freelancers-about-late-payments-almost-everyone-was-solving-the-wrong-problem-22o4

## Talep sinyali
- Gelir vergisi mükellefi sayısı Aralık 2025'te 3.006.533'e çıktı, bir yılda %15,3 arttı. Serbest meslek ayrıca verilmemiş, dolayısıyla pazar büyüklüğü doğrudan bilinmiyor. https://www.bloomberght.com/gelir-vergisi-mukellefi-sayisi-3-milyonu-asti-3765941
- e-SMM'nin ciro sınırı olmadan zorunlu olması, hedef kitlenin zaten dijital belge kullandığını gösteriyor. Kaynak bir satıcı blogu, GİB metninden doğrulanmadı. https://www.parasut.com/blog/e-smm-zorunlulugu
- Türkçe, tahsilata odaklı tek rakip olan Tahsilat Takip'in neredeyse hiç ilgi görmemesi, bu ihtiyacın tek başına satın alınacak bir ürün olmayabileceğine işaret ediyor.
- Arama hacmi ve topluluk büyüklüğü verisi bulamadım. Toplam sinyal zayıf.

## Riskler
```

## Sorunlar

Çözülen:
- İlk denemede `claude -p` çıkış 1: `"is_error":true,"result":"Failed to authenticate: OAuth session expired and could not be refreshed"`; `claude auth status` → `loggedIn: false`. İlyas `claude auth login` ile yeniden girdi; ardından `loggedIn: true, authMethod: "claude.ai", subscriptionType: "max"` ve bütün koşular çıkış 0.

Açık:
- **Köprü sert biçimde öldürülünce çocuk `claude` süreci yaşamaya devam ediyor.** Görev 7'de `FounderOs.Bridge.exe` (`Stop-Process -Force`) öldürüldükten 13 sn sonra çocuk `claude.exe` hâlâ çalışıyordu; elle durduruldu. İş yine doğru biçimde `failed` oldu, ama yetim koşu aboneliği kullanmaya ve proje klasöründe okumaya devam eder. Zarif kapanışta (`Ctrl+C`) süreç ağacı öldürülüyor; sert kapanış (çökme, Görev Yöneticisi, bilgisayarın uykudan dönmesi) için Windows Job Object (`JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`) gerekir. Plan kapsamı dışında olduğu için yapılmadı; mimara soruldu.

## Ertelenen bulgular

- `claude.cmd` yalnız `node_modules\@anthropic-ai\claude-code\bin\claude.exe`'yi çağırıyor. Görev 5'te uygulandı: `claude.cmd` verilirse yanındaki `claude.exe` başlatılıyor.
- `result.subtype` hata durumunda da `"success"`; hata tespiti `is_error` ile yapılmalı (Görev 3).
- Alt ajan `assistant` satırları `subagent_type` alanını doğrudan taşıyor; Görev 3 adı önce buradan, yoksa `tool_use.id` eşlemesinden okuyacak.
- `thinking` blokları metinsiz geliyor; olay üretmeyecek.

## İlyas'tan beklenen

1. Kabul: `bridge/README.md`'deki adımlarla köprüyü kendi penceresinde başlatıp bir iş göndermek, akışı izlemek ve karar vermek.
2. Bilgisayara ve telefona Tailscale kurup aynı hesaba girmek.
3. Bilgisayarın Tailscale adresini `Bridge__Urls`'e eklemek (`http://127.0.0.1:5080;http://<tailscale-ip>:5080`) ve köprüyü yeniden başlatmak.
4. Telefon tarayıcısından `http://<tailscale-ip>:5080/api/health` adresinin `{"status":"ok"}` döndürdüğünü görmek.
5. Not: `Bridge__Token` ve `Bridge__ProjectsRoot` kullanıcı ortam değişkeni olarak ayarlandı; yeni açılan pencereler görür. Belirteç değeri hiçbir yere yazılmadı; telefona aktarmak için `[Environment]::GetEnvironmentVariable('Bridge__Token','User')` ile okunabilir.
6. `claude` girişi bu oturumda bir kez düşmüştü (OAuth süresi dolmuş, yenilenememişti). Köprü koşuları giriş düşerse `failed` + "Ajan hata bildirdi: Failed to authenticate…" ile biter; o durumda `claude auth login` gerekir.

## Mimara sorular

1. **Liste dışı araçlar:** `--allowedTools Read,Glob,Grep,WebSearch,WebFetch` ve `dontAsk` ile araştırma koşusu `Agent` (alt ajan) ve `ToolSearch` araçlarını izin reddi olmadan kullandı (`samples/arac.jsonl`). Alt ajan aynı izin listesine tabi (Bash/PowerShell/Write reddedildi), yani dosya yazamıyor; ama araç listesinin "başka araç eklenmez" kuralı pratikte `Agent`'ı dışarıda tutmuyor. `--disallowedTools Agent` eklensin mi, yoksa alt ajan kabul mü (spec şef/alt ajan ayrımını zaten bekliyor)?
2. **Kullanıcı ayarlarının sızması:** çocuk koşuya kullanıcının global eklentileri, hook'ları (superpowers `SessionStart` çıktısı sistem istemine giriyor) ve MCP sunucuları giriyor. Sabit komuta `--strict-mcp-config` ve `--setting-sources project` (ya da eşdeğeri) eklenmesi düşünülsün mü? Görev 5 plandaki sabit komutla yazıldı.
3. **Yetim çocuk süreç:** köprü sert biçimde ölürse `claude` çocuğu yaşamaya devam ediyor (Sorunlar > Açık). K2'den önce Windows Job Object ile çocukları köprüye bağlamak (P/Invoke, yeni paket gerekmez) plana eklensin mi?
4. **Koşu sırasında `SessionId`:** `SessionId` işe koşu bitince yazılıyor. K2'de `--resume` ile kaldığı yerden sürdürme düşünülüyorsa init satırı gelir gelmez yazmak için `IJobStore`'a bir yöntem eklemek gerekir.
