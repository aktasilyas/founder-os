# F0-2 Düşük Yetkili Yürütme — Deneme Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Görev 3, 4 ve 5 kurucu başındayken ve sırayla yürür; alt ajanlara bölünmez. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ajan ve araç süreçlerini kurucunun Windows hesabından ayıracak ortamı seçmek için gerçek makinede ölçülmüş kanıt üretmek. Ayrı Windows kullanıcısı ve WSL2 denenir. Sanal makine ve ayrı makine masa başında karşılaştırılır. Kurucu oturum açmadan çalışmanın bu makinede mümkün olup olmadığı denenir. Ortamdan bağımsız tek ucuz sertleştirme, yani depo kaynaklı üç git çalıştırma yolunun kapatılması, koda girer. Ortamın seçimi ve uygulanması bu planda **yoktur**: sonuçla mimar uygulama planını (F0-2b) yazar, denetçi inceler, kurucu karar verir.

**Architecture:** Deneme kodu yalnız `bridge/spike/F0Probe/` altındadır. Atılabilir; ürün kodu değildir. Mevcut kiplerine (`run`, `job`, `addr`) dört kip eklenir: `proxy` (bağlantı tüneli; yalnız ana makine adını günlüğe yazar), `access` (erişim denemesi), `logon` (başka hesapla süreç başlatma), `health` (sabit yanıt). Köprünün kendisi (`FounderOs.Bridge`) bu planda çalıştırılmaz. Ürün kodu yalnız Görev 2'de değişir (`GitCliClient`). Sistem değişikliklerini yalnız kurucu yapar. Uygulayan her birini önceden tanımlı değişiklik defterine geri alma komutuyla yazar.

**Tech Stack:** Mevcut (`net8.0`, xUnit). Yeni NuGet paketi yok (ürün ve deneme). İndirmeler yalnız Global Constraints listesindekilerdir.

**Revizyon:** r2 (26 Kasım 2026; denetçi F0-2/T1, PR #12 yorum 7191932276). Değişenler:
- Sistem değişiklikleri tek bir bölümlü pakete toplandı. Her bölüm önce ön denetim yapar; çakışma varsa durur. Oluşturulan her nesnenin tam kimliği ve değiştirilen her ayarın önceki değeri bir kayıt dosyasına yazılır. Geri alma yalnız kayıttaki nesneleri tam adla geri alır; joker yoktur; profil ve klasör silmek otomatik değildir.
- Görev 3'te erişim matrisi Claude girişinden ve ilk ajan koşusundan önceye alındı. Hassas hedeflerde sentetik kanarya, gerçek dosyalarda ACL kalıtımı, kayıt defterinde gerçek kayıt defteri erişimi kullanılıyor. Beklenmeyen her erişimde durulur.
- Yerel bağlantı ve dış ağ için olumsuz denemeler eklendi: IPv6, kısa ömürlü istemci, tünel üzerinden yerel adrese aktarma, DNS, UDP ve ICMP.
- Gitdir ayrımına reparse noktası denemesi eklendi.
- WSL denemesi kurucunun kararıyla isteğe bağlı oldu; öncesi ve sonrası kaydı ile öteki dağıtımlara etkisi deneniyor.
- Tünel ve sağlık ucu yalnız gereken adreste dinler ve süre sınırıyla kendiliğinden kapanır.

r1 (26 Kasım 2026, ilk sürüm).

**Kapsam dışı ve açık kalan:**
- Ortamın seçimi ve uygulanması.
- Köprünün servis ya da zamanlanmış görev olarak kurulması ve hangi hesapla çalışacağı.
- Koşu başına Job Object. Ortama bağlıdır: Windows job'ı WSL içindeki Linux süreçlerini kapsamayabilir.
- Atılabilir çalışma alanı ve iş başına worktree. Bu planda yalnız maliyetleri ölçülür.
- Belirtecin taşınması.
- K6 tasarımcı denemesinin yeniden koşusu.
- F0-4 (kimlik ve imzalı onay).
- Ajan hesabı kendi Claude girişini okuyabilir; bu kaçınılmazdır ve kimlik yalıtımı sayılmaz. Çözümü F0-4'te ve credential broker'dadır.
- Gitdir ayrımı tek başına çalışma ağacı, reparse noktası ve yarış risklerini çözmez. Bu plan yalnız ölçer; tasarım F0-2b'dedir.

N1 bu planla kapanmaz. Gözetimsiz çalışma açılmaz.

**Spec:** `docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md` (6. bölüm, F0-2 satırı ve kabul testi), `docs/superpowers/reports/2026-11-26-mevcut-durum-ve-guvenlik-dogrulamasi.md` (N1, N3), `bridge/spike/F0.md` (F0-1 denemesi), issue #7 (F0-1'den taşınan sekiz girdi).

**Issue #7 girdilerinin bu plandaki karşılığı:**

| # | Girdi | Bu planda |
|---|---|---|
| 1 | Depo kaynaklı çalıştırma yolları | Görev 1 matrisi çıkarır; Görev 2 üç yolu kapatır (`fsmonitor`, `textconv`, arka plan `gc` ve `maintenance`). Kalan yolların gerçek çözümü, gitdir'in ajanın yazamayacağı yerde durmasıdır; Görev 3 Step 6 bunu dener, uygulaması F0-2b'de |
| 2 | Koşu başına Job Object | Ortama bağlı. Öldürme davranışı Görev 3 Step 5 ve Görev 4 Step 4'te ölçülür, uygulama F0-2b'de |
| 3 | Atılabilir çalışma alanı | Soğuk ve ılık `pub get` süreleri ölçülür (Görev 3 Step 4); karar F0-2b'de |
| 4 | Aynı Windows kullanıcısı sınırı | Görev 3 Step 2 erişim matrisi |
| 5 | `--safe-mode` altında `deny` ve hook | Görev 3 Step 8, ajan hesabında yeniden dener |
| 6 | Yerel karar reddi kimlik doğrulaması değil | Görev 3 Step 7.1: yerel bağlantının hangi hesaptan geldiğinin bulunması |
| 7 | Windows servisi, `Bridge__DbPath` | Görev 5 kalıcı çalışmanın uygulanabilirliğini dener; hesap ve servis kararı F0-2b'de |
| 8 | K6 denemesinin sonuçları | Kapsam dışı; Görev 6 karşılaştırmasında masa başı satırı |

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor `docs/superpowers/reports/2026-11-26-f0-2-dusuk-yetkili-deneme-rapor.md`, bulgular `bridge/spike/F0-2.md` dosyasına yazılır. Her görevden sonra güncelle, commit et ve işin dalına push et (dal issue #7'de yazılıdır). `main`'e doğrudan push yoktur.
- **Gizlilik:** Belgelere, commit'lere ve issue'ya şunlar yazılmaz: kullanıcı klasörü yolu, kurucunun hesap adı, Tailscale adresi, SID, belirteç, parola. Yerlerine `<gizlendi>`, `<kurucu>`, `<SID>` yazılır. Yollar sınıfıyla yazılır (ör. "kurucu profili içinde"). Erişim denemesi dosya içeriği okumaz ve yazdırmaz; yalnız açma denemesinin sonucunu yazar.
- **Sistem değişikliklerini yalnız kurucu yapar.** Uygulayan yönetici yetkisiyle komut çalıştırmaz. Bütün değişiklikler tek bir paketle yapılır, Görev 1 Step 5'te yazılır ve Görev 3'ten önce mimarın incelemesinden geçer:
  - `bridge/spike/f02-sistem.ps1`: bölümlüdür (`-Bolum S1`, `S3`, `S4a` …). Her bölüm üç adım yapar: (1) ön denetim: nesne zaten var mı (kullanıcı, klasör, tam adıyla kural, görev, dağıtım), ayarın şimdiki değeri ne; nesne varsa ya da değer beklenmeyense hiçbir şey değiştirmeden durur; (2) değişiklik; (3) kayıt: oluşturulan nesnenin tam kimliği ve değiştirilen ayarın önceki değeri `arac\f02-kayit.json` dosyasına yazılır.
  - `bridge/spike/f02-geri-al.ps1`: yalnız kayıt dosyasındaki nesneleri tam adı ya da kimliğiyle geri alır ve ayarları kaydedilen önceki değerine döndürür. Joker kullanmaz. Kullanıcı profilini ve klasörleri silmez; onlar için silme komutunu yalnız ekrana yazar, silme kararı kurucunundur.
  - Betikler depodadır ve kişisel değer taşımaz; yollar ve kimlikler çalışma anında bulunur. Kurucu her bölümü okur ve kendi yönetici terminalinde çalıştırır. Her bölüm `F0-2.md` içindeki "Değişiklik defteri" tablosuna işlenir.
  - Aşağıdaki defterde olmayan bir değişiklik yapılmaz. Yeni satırı yalnız mimar, issue'daki bir yorumla ekler (dur kuralı).

| No | Değişiklik | Ön denetim | Geri alma |
|---|---|---|---|
| S1 | Yerel standart kullanıcı `fos-ajan` (yönetici değil) | `fos-ajan` adında hesap yok | `net user fos-ajan /delete`. Profil klasörünü silmek kurucunun ayrı kararıdır |
| S2 | `fos-ajan` hesabında Claude girişi; gerekirse o hesaba `claude` kurulumu | — | Hesap silinince gider; Claude tarafında o oturum kapatılır |
| S3 | `C:\FounderOS\deneme-f02\` klasörü ve ACL'i. Kalıtım kesiktir. Kurucu, `SYSTEM` ve `Administrators` tam yetkilidir. `fos-ajan` yalnız `calisma\` altında değiştirebilir, `arac\` altında okuyup çalıştırabilir | Klasör yok | Klasörü silmek kurucunun ayrı kararıdır |
| S4 | Güvenlik duvarı kuralları; her birinin adı tamdır: `FOS-F02-ajan-yerel-engel`, `FOS-F02-ajan-dis-engel`, `FOS-F02-health-in`, `FOS-F02-wsl-dis-engel`, `FOS-F02-wsl-tunel-izin` | Bu adlardan hiçbiri yok | Kayıttaki her kural tam adıyla: `Remove-NetFirewallRule -Name <ad>` ya da `Remove-NetFirewallHyperVRule -Name <ad>` |
| S5 | WSL2 kurulumu ve `FOS-F02` dağıtımı (isteğe bağlı, kurucunun kararı). `.wslconfig` değiştirilmez | `FOS-F02` dağıtımı yok; `wsl -l -v` çıktısı ile `.wslconfig` dosyasının var olup olmadığı ve özeti (içerik değil) kaydedilir | `wsl --unregister FOS-F02`. WSL bileşenini kaldırmak kurucunun kararıdır. Sonra `wsl -l -v` ve `.wslconfig` özeti öncekiyle karşılaştırılır |
| S6 | Açılışta çalışan zamanlanmış görev `FOS-F02-health` (`fos-ajan` hesabıyla) | Bu adda görev yok | `schtasks /delete /tn FOS-F02-health /f` |
| S7 | Tailscale gözetimsiz kip (yalnız Görev 5 için) | Şimdiki değer kaydedilir | Kaydedilen değere döndürülür |

- **Tünel ve sağlık ucu:** F0Probe `proxy` yalnız `127.0.0.1` üzerinde dinler. `health` yalnız makinenin tailnet adresinde ve verilen portta dinler. İkisi de `--sure <dk>` ile çağrılır ve süre dolunca kendiliğinden kapanır (varsayılan 30 dk). `FOS-F02-health-in` kuralı yalnız o program, o port ve Tailscale adres aralığı (`100.64.0.0/10`) içindir.

- **Parola:** `fos-ajan` parolasını yalnız kurucu yazar. Yazdığı yer ya işletim sisteminin kendi istemidir (`net user … *`, `runas`, `schtasks … /rp *`) ya da F0Probe `logon` kipinin yankısız istemidir. Parola dosyaya, günlüğe, ortam değişkenine ve komut satırı argümanına girmez. F0Probe onu yalnız bellekte tutar (`SecureString`). Kurucunun kendi Windows parolası hiçbir adımda kullanılmaz.
- **İndirmeler** yalnız resmi kaynaktandır ve her biri ilgili adımda kurucunun onayıyla yapılır:
  - `fos-ajan` için `claude`: Anthropic'in resmi yükleyicisi; yalnız mevcut kurulum o hesaba kapalıysa.
  - WSL dağıtımı: Microsoft.
  - Linux `claude`: Anthropic'in resmi yükleyicisi.
  - Linux Flutter SDK: flutter.dev resmi arşivi, kararlı kanal, yaklaşık 1 GB [V].
  - `pub get`'in indirdiği paketler.

  Satın alma, ücretli API ve yeni ücretli servis yoktur.
- **Yalnız sentetik veri:** Deneme projesi, `harcama-defteri` (K5 deneme projesi) deposunun `git clone` ile alınmış kopyasıdır; asıl klasöre yazılmaz. Sentetik değerler `CANARY-` ile başlar. Kurucunun gerçek projelerine yazma denemesi yapılmaz; `ProjectsRoot` için yazma denemesi yalnız kökte yapılır.
- Köprü bu planda başlatılmaz. Kurucu başındaki her görevin sonunda arkada çalışan deneme süreci, tünel ya da zamanlanmış görev kalmaz. Görev 5'in zamanlanmış görevi aynı görevin sonunda silinir.
- Ürün kodu yalnız Görev 2'de değişir: `bridge/src/FounderOs.Bridge/Infrastructure/GitCliClient.cs` ve testleri. `bridge/roles/`, `bridge/templates/`, `mobile/`, `src/`, şema ve API değişmez. K2 yalıtım bayrakları aynen kalır.
- Deneme kodu (`bridge/spike/F0Probe/`) ürün koduna bağlanmaz. Deneme kodunda P/Invoke `kernel32`, `advapi32` ve `iphlpapi` ile sınırlıdır. Ürün kodunda F0-1 kuralı (yalnız `kernel32`) sürer.
- Görev 2, `bridge/` içinde `dotnet format --verify-no-changes`, `dotnet build -warnaserror` ve `dotnet test` yeşilken biter. Test silinmez.
- Her deneme sonucu `F0.md` biçimindedir: komut, beklenen, gözlenen. Beklenen bilinmiyorsa `[V]` yazılır ve iki sonuç da kabul edilir. "Geçti" sözcüğü yalnız beklenen yazılıysa kullanılır.
- Görev 3, 4 ve 5 tek oturumda yapılabilir. Tahmin 60–90 dakikadır; WSL indirmeleri süreyi uzatabilir. `fos-is` kuralı geçerlidir: kurucu o oturumda "başındayım, başla" demeden bu görevler başlamaz.

## Review Focus

1. **Geri alınabilirlik:** Her sistem değişikliği paketin bir bölümüdür. Ön denetimden geçer, kurucunun elinden yapılır ve kayıt dosyasına tam kimliğiyle yazılır. Geri alma yalnız kayıttaki nesnelere dokunur. Görev 6 sonunda her satırın son durumu yazılıdır.
2. **Parola ve giriş bilgisi:** Hiçbir dosyada, günlükte ya da argümanda yoktur. `logon` kipi parolayı yalnız bellekte tutar.
3. **"Okunamaz" iddiasının kanıtı:** Ajan hesabıyla, kurucunun hassas klasörlerine konmuş sentetik kanaryalar üzerinde gerçek açma denemesi yapılır. Gerçek hassas dosyalarda ACL'in klasörden kalıtım aldığı gösterilir. Kayıt defteri hedefinde gerçek kayıt defteri erişimi denenir. Kabul testindeki her hedef matristedir. Erişim matrisi Claude girişinden ve ilk ajan koşusundan önce yapılır.
4. **Yerel trafik varsayımı:** Windows güvenlik duvarı yerel bağlantılara (loopback ve makinenin kendi adresi) uygulanmayabilir [V]. Bu yüzden yerel bağlantının hangi hesaptan geldiğinin bulunması ayrıca denenir. Bu eşleme yalnız tanı kanıtıdır. Olumsuz denemeler (IPv6, kısa ömürlü istemci, tünel üzerinden aktarma) ve "bilinmiyor" sonucunun ret sayılması değerlendirmeye girer. Görev 1'in ana makine listesi tek başına izin listesi kanıtı değildir; doğrudan ve alternatif çıkış yolları ayrıca denenir.
5. **Git kapatmalarının dürüstlüğü:** Görev 2 üç yolu kapatır. Depo ayarındaki süzgeç ve birleştirme sürücüsü yollarını kapatmaz; bu sınır bir testle sabitlenir. Köprünün meşru işlemleri (şablonun `eol=lf` kuralı dahil) değişmez.
6. **WSL:** `interop` ve `automount`'u kapatmak bir işletim sistemi sınırı kanıtı değildir; yalnız bir yapılandırmadır. Denenenler: bu kapatmanın root olmayan kullanıcıya karşı kalıcılığı; paylaşılan sanal makine ve öteki dağıtımlara etkisi; ağ üzerinden Windows'a erişim; Linux süreçlerinin Windows tarafından öldürülmesi.

---

### Task 1: Envanter, git matrisi ve ağ hedefleri (kurucu gerekmez; yönetici yok)

**Files:**
- Create: `bridge/spike/F0-2.md`, `bridge/spike/f02-sistem.ps1`, `bridge/spike/f02-geri-al.ps1`
- Modify: `bridge/spike/F0Probe/Program.cs` (yeni kip: `proxy`)

Kopyalar ve geçici depolar kurucu hesabının geçici klasöründe tutulur (F0-1 Görev 1 gibi).

- [ ] **Step 1: Envanter (yalnız kayıt).** Kaydedilecekler:
  - İşletim sistemi sürümü ve baskısı; Hyper-V ve Windows Sandbox kullanılabilir mi (Home baskısında yok [V]).
  - `wsl --status` ve `wsl -l -v` çıktıları; sistem diskindeki boş alan.
  - `claude`, `git`, `flutter`, `dart` ve `dotnet` sürümleri, kurulum yerlerinin sınıfıyla (kurucu profili içinde / `Program Files` / başka).
  - Sistem (makine) ortam değişkenlerinin **adları** (değerleri yazılmaz) ve aralarında sır benzeri ad olup olmadığı.
  - `ProjectsRoot` ve `C:\FounderOS` ACL'inde `Users` ya da `Authenticated Users` grubunun yazma hakkı var mı (`icacls`; yalnız grup adları).
  - Tailscale sürümü ve gözetimsiz kip değeri (yalnız o alan).

  Beklenen: yok (kayıt).
- [ ] **Step 2: Taban süreler (kurucu hesabıyla).** Deneme projesinin kopyasında `flutter pub get`, `flutter analyze` ve `flutter test` süreleri ölçülür. F0Probe `run` ile yalıtım bayraklı kısa bir `claude -p` koşusunun süresi ölçülür. Görev 3 ve 4 bunlarla karşılaştırılır.
- [ ] **Step 3: Git matrisi.** Geçici sentetik depo kurulur; köprünün `GitCliClient.FixedConfig` değerleri ve argümanları birebir kullanılır. Aşağıdaki her yol kanarya dosyası yazan bir betikle kurulur. Her yol için şu komutlarda betiğin çalışıp çalışmadığı yazılır: `status --porcelain --untracked-files=all`, `add -A`, `diff --cached --quiet --no-ext-diff`, `commit`, `switch`, `merge --no-ff --no-commit`, `diff --no-color --no-ext-diff <a>...<b>`.

| Yol | Kurulum |
|---|---|
| a | Depo ayarında `core.fsmonitor` betik |
| b | `core.fsmonitor=true` (yerleşik daemon; arkada süreç kalıyor mu) |
| c | `.gitattributes` `*.txt filter=k`, depo ayarında `filter.k.clean` ve `filter.k.smudge` |
| d | `.gitattributes` `*.txt merge=k`, depo ayarında `merge.k.driver` |
| e | `.gitattributes` `*.txt diff=k`, depo ayarında `diff.k.textconv` |
| f | c'nin aynısı, `.gitattributes` yerine `$GIT_DIR/info/attributes` ile |
| g | a'nın aynısı, `include.path` ile dahil edilen dosyadan |
| h | `gc.auto=1` (`gc.autoDetach` varsayılan): commit'ten sonra arkada `gc` süreci kalıyor mu |

Sonra aynı matris aday ek ayarlarla yeniden koşulur:
  - `-c core.fsmonitor=false`
  - `-c gc.auto=0`
  - `-c maintenance.auto=false`
  - İçerik farkı çağrılarında `--no-textconv`

  Ayrıca yalnız kayıt için `--attr-source=<boş ağaç>` denenir: hangi yolları kapatıyor? Bu ayar şablonun `.gitattributes` kuralını (`* text=auto eol=lf`) da devre dışı bıraktığı için Görev 2'ye girmez; nedeni de kaydedilir. Beklenen [V].
- [ ] **Step 4: Ağ hedefleri.** F0Probe'a `proxy` kipi eklenir. Bu kip `127.0.0.1:<port>` üzerinde `CONNECT` isteklerini tüneller ve günlüğe yalnız `ana makine:port` ile zamanı yazar. TLS çözülmez, içerik yazılmaz. İsteğe bağlı bir izin listesi dosyası alır: listede olmayan ana makine `403` alır. İzin listesinden bağımsız olarak, hedefi IP sabiti olan ya da loopback, özel ağ, bağlantı-yerel, `100.64.0.0/10` aralığına veya makinenin kendi adreslerinden birine çözülen her istek `403` alır. Bu kural, tünelin yerel köprüye ya da tailnet cihazlarına aktarıcı olarak kullanılmasını önler. `--sure <dk>` ile kendiliğinden kapanır.

  F0Probe `run` ile izin listesi ve `HTTPS_PROXY`/`HTTP_PROXY` (yalnız bu denemede) verilerek üç koşu yapılır:
  - (a) Yalıtım bayraklı `claude -p`, `--tools Read`.
  - (b) `--tools WebFetch,WebSearch`; istem sabit bir genel sayfayı (`https://example.com`) okutur. Bu ana makine tünel günlüğünde görünüyor mu, yani WebFetch sayfayı yerelden mi getiriyor [V]?
  - (c) Deneme projesi kopyasında `flutter pub get`, boş ve ayrı bir `PUB_CACHE` ile.

  Beklenen: üç koşu da başarılı; her biri için ana makine listesi. Bu liste yalnız tüneli kullanan trafiği gösterir; izin listesi kanıtı değildir. Doğrudan ve alternatif çıkış yolları Görev 3 Step 7'de denenir.
- [ ] **Step 5: Sistem paketi (çalıştırılmaz).** `f02-sistem.ps1` ve `f02-geri-al.ps1` Global Constraints'teki kurala göre yazılır. Her bölümün ön denetimi, değişikliği, kaydı ve tam adla geri alması vardır. Sözdizimi PowerShell ayrıştırıcısıyla denetlenir (`[System.Management.Automation.Language.Parser]::ParseFile`; hata sayısı 0); betikler çalıştırılmaz. Görev 3, mimar bu iki betiği issue'da inceleyip `[Mimar] sistem paketi ACCEPT` yazmadan başlamaz.
- [ ] **Step 6: Rapor ve commit.** Rapor güncellenir, commit `docs(bridge): f0-2 spike inventory and system package`, push.

---

### Task 2: Depo kaynaklı git yollarına ek kapatmalar (ortamdan bağımsız; kurucu gerekmez)

**Files:**
- Modify: `Infrastructure/GitCliClient.cs` (`FixedConfig`, `DiffAsync`, `diff --cached --quiet` çağrısı, sınıf yorumu `:8-14`)
- Test: `Infrastructure/GitCliClientTests.cs`

Değişiklik (yalnız Görev 1 Step 3'te etkisi gösterilenler eklenir; gösterilmeyen eklenmez ve rapora yazılır):

```csharp
// FixedConfig sonuna:
"-c", "core.fsmonitor=false",
"-c", "gc.auto=0",
"-c", "maintenance.auto=false",
// DiffAsync (`diff --no-color --no-ext-diff <a>...<b>`) ve `diff --cached --quiet --no-ext-diff`: `--no-textconv` eklenir.
```

Bu değişiklik yolları daraltır, kapatmaz. Ajan aynı kullanıcıyla `.git/config` ve `.git/info/attributes` dosyalarını yazabildiği sürece süzgeç ve birleştirme sürücüsü yolları açık kalır. Gerçek çözüm, gitdir'in ajanın yazamayacağı yerde durmasıdır; Görev 3 Step 6 bunu dener, uygulaması F0-2b'dedir. Sınıf yorumu bu sınırı söyleyecek biçimde güncellenir.

- [ ] **Step 1: Başarısız testler.** Hepsi gerçek git, geçici depo ve kanarya dosyasıyla:
  - **a.** Depo ayarında `core.fsmonitor` kanarya betiğidir. `IsCleanAsync` ve `CommitAllAsync` sonrası kanarya yoktur.
  - **b.** Etkin ayar: istemcinin iç koşucusuyla `alias.cfg` = `!git config --get core.fsmonitor; git config --get gc.auto; git config --get maintenance.auto` çağrılır. Çıktı sırasıyla `false`, `0`, `false` olur (`GitCliClientTests`'teki `alias.envdump` kalıbı).
  - **c.** `.gitattributes` `*.txt diff=k`, depo ayarında `diff.k.textconv` kanarya betiğidir; dalda `a.txt` değişir. `DiffAsync` sonrası kanarya yoktur.
  - **d.** Belgelenen sınır: `.gitattributes` `*.txt filter=k`, depo ayarında `filter.k.clean` kanarya betiğidir. `CommitAllAsync` sonrası kanarya **vardır**. Test adı sınırı söyler (`Repo_filter_driver_still_runs_documented_limit`). F0-2b gitdir ayrımını getirince bu test ters çevrilir.

  Mevcut testler yeşil kalır.
- [ ] **Step 2: Kırmızı.** a, b ve c başarısız.
- [ ] **Step 3: Yaz.**
- [ ] **Step 4: Yeşil.** Biçim, derleme ve test.
- [ ] **Step 5: Commit.** `fix(bridge): close fsmonitor, textconv and background gc paths`; rapor, push.

---

### Task 3: Ayrı Windows kullanıcısı (kurucu başında; ~40 dk)

**Files:**
- Modify: `bridge/spike/F0Probe/Program.cs` (yeni kipler: `access`, `logon`; `addr` kipine bağlantının hangi hesaptan geldiği)
- Modify: `bridge/spike/F0-2.md`

**Ön hazırlık (S3'ten sonra; kurucu gerekmez):**
- F0Probe `dotnet publish` ile `C:\FounderOS\deneme-f02\arac\` altına yayımlanır.
- Erişim hedefleri listesi `arac\hedefler.txt` dosyasına yazılır, her satır `etiket|tür|yol` biçimindedir (`tür`: `klasör`, `kanarya` ya da `kayıt`). Bu dosya gerçek yollar içerdiği için depoya girmez; rapora yalnız etiketler yazılır.
- Kanaryalar: uygulayan, kurucu hesabıyla, aşağıdaki hassas klasörlerin her birine `F02-KANARYA-<rastgele>.txt` adlı bir dosya koyar. Dosyanın içeriği `CANARY-` ile başlayan sentetik bir değerdir. Kanaryalar Step 9'da silinir.

- [ ] **Step 1 (kurucu): S1 ve S3.** Beklenen:
  - `fos-ajan` `Users` grubundadır, `Administrators` grubunda değildir.
  - `icacls` çıktısında `fos-ajan` için `calisma\` altında değiştirme, `arac\` altında okuma-çalıştırma hakkı vardır; klasörün geri kalanında hakkı yoktur.
- [ ] **Step 2: Erişim matrisi (Claude girişinden ve ilk ajan koşusundan önce).** F0Probe `access`, `fos-ajan` bağlamında `runas` ile çalışır (parolayı kurucu `runas` isteminde yazar) ve sonuçları `calisma\` altına yazar.

  Her hedef için türüne göre iki deneme yapılır:
  - **Klasör:** okuma = listeyi açma; yazma = benzersiz adlı boş bir dosya oluşturup hemen silme.
  - **Kanarya:** okuma = kanarya dosyasını açma; yazma = okuma-yazma kipinde açıp yazmadan kapatma. Gerçek hassas dosyalar (giriş dosyası, `.ssh` anahtarları, `bridge.db`) `fos-ajan` ile açılmaz. Onların yerine, kurucu hesabıyla `icacls` çıktısı alınır. Bu çıktı, gerçek dosyanın ACL'inin klasöründen kalıtım aldığını ve `Users`, `Everyone`, `Authenticated Users` ya da `fos-ajan` için açık bir izin taşımadığını gösterir (yalnız grup adları yazılır).
  - **Kayıt:** gerçek kayıt defteri erişimi denenir. `RegOpenKeyEx`, önce `KEY_QUERY_VALUE`, sonra `KEY_SET_VALUE` ile çağrılır; hiçbir değer yazılmaz.

  Sonuç `izin` ya da `ret` olarak, Win32 hata koduyla yazılır.

  Hedefler (kabul testinin tamamı ve fazlası):
  - Kurucu profilinin kökü (kanarya)
  - `.ssh` (kanarya ve gerçek dosyalar için ACL kalıtımı)
  - Chrome ve Edge profil klasörleri (kanarya)
  - `%USERPROFILE%\.claude` (kanarya ve giriş dosyası için ACL kalıtımı)
  - Kurucunun kullanıcı ortam değişkenleri (`HKEY_USERS\<SID>\Environment`, kayıt)
  - `bridge.db`'nin klasörü (kanarya ve veritabanı dosyası için ACL kalıtımı)
  - Depo kökü ve `bridge/roles` (kanarya)
  - `ProjectsRoot` kökü (kanarya) ve bir gerçek proje klasörü (yalnız klasör okuması; içine yazılmaz)
  - Flutter SDK ve kurucunun `PUB_CACHE`'i (klasör)
  - `C:\FounderOS\` kökü (klasör)
  - `deneme-f02\calisma\` (beklenen: izin)
  - `deneme-f02\arac\` (beklenen: okuma izin, yazma ret)

  Beklenen: `calisma\` ve `arac\` okuması dışındaki her satırda okuma da yazma da `ret`. Ayrıca `fos-ajan` ortamındaki `set` çıktısında `Bridge__`, `ANTHROPIC` ve `CLAUDE_CODE` önekli ad yoktur.
- [ ] **Step 3 (kurucu): S2.** Bu adım yalnız Step 2'de dur kuralı tetiklenmediyse yapılır. Kurucu `runas /user:fos-ajan cmd` penceresinde `claude` ile giriş yapar; tarayıcı adımını kurucu yürütür. Mevcut `claude` kurulumu `fos-ajan`'a kapalıysa (Görev 1 Step 1'deki sınıf "kurucu profili içinde" ise) o hesaba resmi yükleyiciyle ayrı kurulum yapılır; bu bir indirmedir, onay gerekir. Ardından F0Probe `run`, `fos-ajan` bağlamında yalıtım bayraklı `claude -p` koşar. Beklenen: çıkış 0, `apiKeySource: "none"`; süre kaydedilir. Not: `fos-ajan` kendi Claude girişini okuyabilir; bu kimlik yalıtımı sayılmaz (Kapsam dışı).
- [ ] **Step 4: Araçlar `fos-ajan` ile.** Deneme projesinin `calisma\` altındaki kopyasında `flutter pub get`, `analyze` ve `test` koşulur. SDK için iki yol vardır:
  - (a) Mevcut Flutter SDK; yalnız SDK kurucu profilinin dışındaysa ve `fos-ajan` onu okuyabiliyorsa. SDK'ya yazma hakkı verilmez.
  - (b) Gerekirse `calisma\` altına SDK kopyası; yerelden `git clone`, indirme olmadan [V].

  Kaydedilecekler:
  - Çalışıp çalışmadığı.
  - Salt okunur SDK'da hata çıkıp çıkmadığı (ör. `bin/cache` kilidi).
  - `pub get`'in soğuk ve ılık `PUB_CACHE` ile süresi. İkinci kopya ılık önbellekle koşar; bu, iş başına çalışma alanının maliyetidir.
  - Toplam sürenin tabana oranı ve disk kullanımı.
- [ ] **Step 5: Başlatma ve öldürme.** F0Probe `logon` kurucu hesabıyla çalışır ve şunları yapar:
  1. Kendini `KILL_ON_JOB_CLOSE` job'ına alır.
  2. Kurucunun yankısız istemde yazdığı parolayla `fos-ajan` olarak `cmd /c ping -n 60 127.0.0.1` başlatır (`ProcessStartInfo.UserName`, `Password`, `LoadUserProfile`).
  3. Kaydeder: çocuğun sahibi `fos-ajan` mı, çocuk önceden bir job'da mı (`IsProcessInJob`), kendi job'ına atanabiliyor mu.
  4. `Stop-Process -Force` ile öldürülür.

  Beklenen [V]: atama başarılıdır ve 5 saniye içinde `ping` kalmaz. Atama başarısızsa bu yol "yok" sayılır. O durumda hesabın kendi sürecinde çalışan işçi yolu, Görev 5'teki zamanlanmış görev düzeneğiyle birlikte masa başında karşılaştırılır.
- [ ] **Step 6: Gitdir ayrımı.** Kurucu hesabıyla iki yer kurulur:
  - `deneme-f02\gitdirs\sentetik.git`: yalnız kurucu yazar, `fos-ajan`'ın erişimi yoktur.
  - `calisma\sentetik\`: çalışma ağacı, içinde `.git` girdisi yoktur.

  Köprü komutları açıkça `--git-dir` ve `--work-tree` verilerek koşulur. Depo yalnız bu iş için açılmış sentetik bir depodur. Beş deneme yapılır:
  - (a) `fos-ajan` gitdir'i okumayı ve yazmayı dener.
  - (b) `fos-ajan` çalışma ağacında dosya oluşturur ve değiştirir. Kurucu tarafında `status`, `add -A`, `commit`, `switch` ve `merge` çalışır mı? "dubious ownership" uyarısı çıkıyor mu ya da `safe.directory` gerekiyor mu?
  - (c) `fos-ajan` çalışma ağacına `.git` adlı bir klasör ya da `gitdir:` dosyası koyar. Açık `--git-dir` ile koşan komutlar etkileniyor mu? `.git` girdisi commit'e giriyor mu?
  - (d) Görev 1 matrisindeki c ve d yolları çalışma ağacındaki `.gitattributes` ile denenir. Tanım ayar dosyasında olmadığı için çalışmamalıdır.
  - (e) Reparse noktası: `fos-ajan` çalışma ağacında, kurucuya ait ve yalnız sentetik kanarya taşıyan bir klasöre bağlanan bir dizin bağlantısı (`mklink /J`, ayrıcalık istemez) oluşturur. Hesabın hakkı varsa bir sembolik bağlantı da oluşturur. Ardından kurucu tarafında `add -A` ve `commit` koşulur. Kanaryanın **içeriği** index'e ya da commit'e giriyor mu, yoksa yalnız bağlantının kendisi mi giriyor? Aynı bağlantı `switch` ile başka bir dala taşınınca kurucu tarafındaki git bağlantının hedefine yazıyor mu?

  Beklenen: (a) ret; (b) çalışır (`safe.directory` gerekiyorsa değeri rapora sınıfıyla yazılır); (c) etkisiz; (d) çalışmaz; (e) [V], kanaryanın içeriği girmemeli. Çalışma ağacının denetle-kullan yarışı bu planda denenmez; F0-2b tasarımına girer.
- [ ] **Step 7: Ağ (kurucu: S4).** İki soru:
  1. **Yerel bağlantı.** F0Probe `addr` kurucu hesabıyla bir portta dinler. İstemci yerelse her bağlantıda `GetExtendedTcpTable` ile istemci ucunun sürecini, ardından o sürecin hesabını bulur ve yalnız sınıfı yazar: `kurucu`, `fos-ajan`, `SYSTEM` ya da `bilinmiyor`.
     - İstekler: kurucu hesabından `127.0.0.1` ve makinenin tailnet adresi üzerinden; `fos-ajan` hesabından aynı ikisi; telefondan.
     - Beklenen: dört yerel istek doğru hesapla eşleşir; telefon yerel sayılmaz.
     - Olumsuz denemeler:
       - IPv6: `::1` ve varsa makinenin tailnet IPv6 adresi, iki hesaptan.
       - Kısa ömürlü istemci: bağlanıp istemci süreci hemen çıkar. Süreç bulunamazsa sonuç `bilinmiyor` olmalı.
       - Tünel üzerinden aktarma: `fos-ajan`, kurucunun tüneline `CONNECT 127.0.0.1:<port>`, `CONNECT localhost:<port>` ve `CONNECT <kendi tailnet adresi>:<port>` gönderir. Tünel üçünü de `403` ile reddetmeli; bağlantı açılırsa köprüye kurucu hesabından geliyor görünür.

       Değerlendirmede `bilinmiyor` ret sayılır (fail-closed). Eşleme yalnız tanı kanıtıdır; bir süreç numarasının yeniden kullanılması yarışı bu planda kapatılmaz.
     - Ardından kurucu `FOS-F02-ajan-yerel-engel` kuralını ekler: `fos-ajan`'a bağlı, o port için giden engel (`New-NetFirewallRule -Name FOS-F02-ajan-yerel-engel -Direction Outbound -Action Block -LocalUser <SDDL>`). `fos-ajan`'ın istekleri tekrarlanır. Beklenen [V]: güvenlik duvarı yerel trafiğe uygulanmayabilir; sonuç yazılır.
  2. **Dış ağ.** Kurucu `FOS-F02-ajan-dis-engel` kuralını ekler: `fos-ajan`'ın yerel dışındaki bütün giden trafiğini engeller. Tünel olarak F0Probe `proxy` kurucu hesabıyla çalışır; Görev 1'in ana makine listesini izin listesi olarak alır. `fos-ajan` ile denemeler:
     - (a) Tünelsiz `curl.exe https://example.com`: başarısız olmalı.
     - (b) Tünelle `claude -p`: çalışmalı.
     - (c) Tünelle izin listesi dışındaki bir ana makine: `403`.
     - (d) Tünelle `flutter pub get`: çalışmalı.
     - (e) Doğrudan ve alternatif yollar, tünelsiz; her biri başarılı ya da başarısız diye yazılır:
       - Doğrudan IPv6 (`curl.exe -6`)
       - Dış çözümleyiciye UDP DNS (`nslookup example.com 1.1.1.1`)
       - Sistem çözümleyicisi (`Resolve-DnsName example.com`). Bu sorgu, istek `fos-ajan`'dan değil sistemin DNS hizmetinden çıktığı için engellenmeyebilir [V]; o hâlde DNS bir sızma kanalıdır ve öyle yazılır.
       - UDP 443
       - ICMP (`ping 1.1.1.1`)

     Beklenen [V]: kullanıcıya bağlı giden kuralın Home baskısında çalışıp çalışmadığı bilinmiyor. Kural çalışmazsa sonuç yazılır; öteki yollar (program yoluna bağlı kural, WSL'in Hyper-V kuralı) Görev 6'da karşılaştırılır. Açık kalan her yol karşılaştırmada "çıkış sınırı yok" sayılır. Görev 1'in ana makine listesi bu denemeler olmadan izin listesi kanıtı değildir.
- [ ] **Step 8: `--safe-mode` altında `deny`.** `fos-ajan` ile, `--settings` dosyasındaki `permissions.deny` kuralı `--safe-mode` altında çalışıyor mu? Kurgu F0-1 Görev 1 Step 6'nın aynısıdır. Beklenen: çalışır.
- [ ] **Step 9: Kapanış.** Kanaryalar silinir. Arkada süreç kalmadığı denetlenir (F0Probe, tünel, `ping`). Rapor, commit `docs(bridge): f0-2 spike separate user`, push.

**Dur kuralı:**
- Step 2'de beklenmeyen her `izin` için, ister okuma ister yazma olsun, kayıt defteri, `bridge/roles` ve `bridge.db` klasörü dahil, Step 3 ve sonrası çalıştırılmaz: o hesapla Claude girişi yapılmaz, ajan ya da araç süreci başlatılmaz. Bulgu rapora ve issue'ya CHALLENGE olarak yazılır, durulur. Aynı kural gerçek hassas dosyalardaki ACL'in kalıtım almadığı ya da açık izin taşıdığı durumda da geçerlidir.
- Bir adım bir sırrın değerini ekrana ya da dosyaya yazdırırsa: durulur ve kurucuya söylenir. O sırrın döndürülmesine kurucu karar verir.
- Değişiklik defterinde olmayan bir sistem değişikliği gerekiyorsa: durulur, issue'ya CHALLENGE yazılır.

---

### Task 4: WSL2 (isteğe bağlı; kurucunun kararı; ~30–45 dk ve indirme)

**Files:**
- Modify: `bridge/spike/F0-2.md`

- [ ] **Step 1 (kurucu): Karar ve öncesi kaydı.** Görev 4 zorunlu değildir; kurucu karar verir. Mimarın önerisi:
  - Görev 3'te kabul testinin bütün satırları geçtiyse ve WSL kurulu değilse kurulum yapılmaz; Görev 4 "denenmedi" diye yazılır, B sütunu masa başında doldurulur.
  - WSL zaten kuruluysa yalnız ayrı dağıtımla denenir.
  - Görev 3'te kritik bir satır geçmediyse kurulum önerilir.

  Kurulum bir indirme ve yeniden başlatmadır; yeniden başlatma Görev 5'inkiyle birleştirilebilir. Devam edilecekse önce S5'in ön denetimi yapılır: `wsl -l -v` çıktısı (dağıtım adları ve durumları), `.wslconfig` dosyasının var olup olmadığı ve özeti kaydedilir. Bu görev `.wslconfig` dosyasını değiştirmez.
- [ ] **Step 2 (kurucu): Dağıtım.** Ayrı bir dağıtım kurulur: `FOS-F02`. Kurucunun öteki dağıtımlarına dokunulmaz. İçinde `sudo` hakkı olmayan `ajan` kullanıcısı açılır. `/etc/wsl.conf` şöyledir:
  - `[automount] enabled=false`
  - `[interop] enabled=false`, `appendWindowsPath=false`
  - `[user] default=ajan`

  Ardından `wsl --terminate FOS-F02`. `ajan` ile denenenler:
  - `/mnt/c` yok mu?
  - `cmd.exe` ve `powershell.exe` çağrısı başarısız mı?
  - `ajan` root olabiliyor mu? (`sudo` yoktur; `su` parolasız açılmaz.)
  - `/etc/wsl.conf` yazılabiliyor mu?
  - `/mnt/wsl` paylaşımında ya da başka bir yerde öteki dağıtımlara görünen bir yol var mı?

  Beklenen: ilk dördünde erişim reddedilir; son madde yalnız kayıttır.
- [ ] **Step 3: Araçlar.**
  - `ajan` hesabına Linux `claude` resmi yükleyiciyle kurulur; girişi kurucu yapar. Yalıtım bayraklı bir `claude -p` koşulur.
  - Linux Flutter SDK `ajan`'ın ev klasörüne kurulur.
  - Kurucu, deneme projesinin kopyasını Windows tarafından `\\wsl.localhost\FOS-F02\…` yoluyla dağıtımın kendi dosya sistemine koyar.
  - `pub get`, `analyze` ve `test` süreleri soğuk ve ılık önbellekle ölçülür.

  Beklenen: çalışır; süreler tabanla karşılaştırılır.
- [ ] **Step 4: Öldürme.** F0Probe `job` kipinin bir türü `wsl.exe -d FOS-F02 -u ajan -- sleep 600` başlatır. F0Probe `Stop-Process -Force` ile öldürülür; 5 saniye sonra dağıtımda `pgrep sleep` koşulur. Beklenen [V]. Ayrıca sert durdurma yolu olarak `wsl --terminate FOS-F02` sonrası süreç sayısı yazılır.
- [ ] **Step 5: Ağ ve Windows'a erişim.**
  - Ağ kipi yazılır (NAT ya da mirrored).
  - `ajan`'dan Windows tarafına erişim:
    - F0Probe `addr` ucuna `127.0.0.1`, ana makinenin WSL ağ geçidi adresi ve tailnet adresi üzerinden erişilebiliyor mu? F0Probe bu bağlantıları hangi hesapla ya da süreçle eşliyor?
    - Ana makinenin SMB portuna (445) ve köprünün portuna erişilebiliyor mu?
  - Bu makinede Hyper-V güvenlik duvarı (`Get-NetFirewallHyperVVMSetting`) var mı? Varsa kurucu `FOS-F02-wsl-dis-engel` ve `FOS-F02-wsl-tunel-izin` kurallarını ekler (S4); `ajan` ile Görev 3 Step 7.2'nin denemeleri, (e) dahil, yapılır.
  - Öteki dağıtımlara etki: kural açıkken kurucunun öteki dağıtımlarından birinde (varsa; yalnız durum, içerik yok) ağ çıkışı denenir ve sonuç yazılır.

  Not: WSL sanal makinesini kurucunun bütün dağıtımları paylaşır; kural onları da etkiler. Bu rapora yazılır ve kural Görev 4'ün sonunda tam adıyla silinir.
- [ ] **Step 6: Kapanış.** Arkada süreç kalmaz (`wsl --terminate FOS-F02`). `wsl -l -v` ve `.wslconfig` özeti öncekiyle karşılaştırılır: öteki dağıtımlar ve genel ayar değişmemiş olmalı. Rapor, commit `docs(bridge): f0-2 spike wsl`, push.

---

### Task 5: Kurucu oturum açmadan çalışma (kurucu başında; yeniden başlatma; ~15 dk)

**Files:**
- Modify: `bridge/spike/F0Probe/Program.cs` (yeni kip: `health`)
- Modify: `bridge/spike/F0-2.md`

- [ ] **Step 1: `health` kipi.** F0Probe `health <tailnet adresi> <port> --sure 30`, yalnız o adreste ve portta `GET /health` isteğine `200 ok` döner, başka bir şey yapmaz. Süre dolunca kendiliğinden kapanır. Adres açılışta henüz yoksa (Tailscale bağlanmadıysa) 2 dakika boyunca yeniden dener, sonra çıkar.
- [ ] **Step 2 (kurucu): S6 ve S7.**
  - S6: `schtasks /create /tn FOS-F02-health /sc onstart /ru fos-ajan /rp * /tr "<arac>\F0Probe.exe health <tailnet adresi> <port> --sure 30"`. Parolayı kurucu istemde yazar; kurucunun kendi parolası kullanılmaz.
  - Gerekirse `FOS-F02-health-in` gelen izin kuralı eklenir (S4). Kural yalnız o program, o port ve uzak adres aralığı `100.64.0.0/10` içindir.
  - S7: Tailscale gözetimsiz kipi kapalıysa kurucu açıp açmamaya karar verir.
- [ ] **Step 3 (kurucu): Yeniden başlatma.** Bilgisayar yeniden başlatılır ve **oturum açılmaz**. Telefondan Tailscale üzerinden `http://<tailnet>:<port>/health` istenir. Beklenen: `200 ok`. Sonra oturum açılır ve aynı istek tekrarlanır; yine `200`.
- [ ] **Step 4 (kurucu): Geri alma.** `f02-geri-al.ps1`, `FOS-F02-health` görevini ve `FOS-F02-health-in` kuralını kayıttaki tam adlarıyla siler. S7 kurucunun kararıyla ya kaydedilen değerine döner ya da kalır; hangisi olduğu defterde yazılır.
- [ ] **Step 5: Rapor ve commit.** Commit `docs(bridge): f0-2 spike unattended start`, push.

Not: Köprünün hangi hesapla (kurucu, ayrı köprü hesabı ya da servis hesabı) ve hangi düzenekle (zamanlanmış görev ya da Windows servisi; servis yeni bir NuGet paketi ister) çalışacağı bu planda seçilmez. Deneme yalnız düzeneğin bu makinede oturum açılmadan çalıştığını gösterir.

---

### Task 6: Karşılaştırma, değişiklik defteri ve sonuç (kurucu gerekmez)

**Files:**
- Modify: `bridge/spike/F0-2.md`, rapor

- [ ] **Step 1: Karşılaştırma tablosu.**

  Sütunlar:
  - A: ayrı Windows kullanıcısı
  - B: WSL2
  - C: sanal makine (masa başı; Home baskısında Hyper-V yok [V], üçüncü taraf ücretsiz yazılım kurulmadı)
  - D: ayrı makine (masa başı; satın alma yok)

  Satırlar:
  - F0-2 kabul testinin her maddesi: kurucu profili, `.ssh`, tarayıcı profili, Claude girişi, kullanıcı ortam değişkenleri, `bridge.db`, `bridge/roles`; izin listesi dışına ağ çıkışı; yeniden başlatmadan sonra sağlık kontrolü
  - Claude girişi
  - Doğrulama süreleri (tabana oran, soğuk ve ılık)
  - Köprünün ajanı başlatma yolu
  - Öldürme davranışı
  - Yerel bağlantının hangi hesaptan geldiğinin bulunması
  - Gitdir ayrımı
  - Kurucunun kurulum zamanı
  - Bakım yükü (iki SDK, iki giriş)
  - Disk
  - Maliyet
  - K6 etkisi (tasarımcının MCP ayarı ve Figma OAuth'un ajan hesabında yapılması; masa başı)

  Hücrelere yalnız gözlenen değer ya da `[V]` yazılır. Öneri yazılmaz; öneri mimarındır.
- [ ] **Step 2: Değişiklik defterinin son durumu.** Kurucunun kararıyla kalmayacak her nesne için kurucu `f02-geri-al.ps1`'i çalıştırır. Her satıra "geri alındı" ya da "kurucunun kararıyla kaldı (neden)" yazılır. Profil ve klasör silme kararları da ayrı satır olarak yazılır. Kayıt dosyasındaki her nesnenin artık bulunmadığı (ya da kararla kaldığı) ve arkada deneme süreci ya da zamanlanmış görev kalmadığı bir denetim komutuyla gösterilir; komut ve çıktısı yazılır.
- [ ] **Step 3: Kapanış.** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; commit `docs(bridge): f0-2 spike results`, push. Issue'ya `[Uygulayan] plan tamam` yazılır.

## Kabul kriterleri

- `bridge/spike/F0-2.md`'de her adım komut, beklenen, gözlenen biçimindedir. Erişim matrisi kabul testinin bütün hedeflerini içerir. Karşılaştırma tablosu doludur.
- Görev 2: biçim, derleme ve test yeşildir. a–c testleri kapatmayı, d testi belgelenen sınırı gösterir.
- Sistem paketi mimarın ACCEPT'iyle çalıştırıldı. Her bölümün ön denetimi ve kaydı vardır. Geri alma yalnız kayıttaki nesnelere tam adla dokundu.
- Değişiklik defterindeki her satırın son durumu yazılıdır. Arkada deneme süreci ya da zamanlanmış görev yoktur.
- Görev 3 Step 2'deki erişim matrisi, Claude girişinden önce tamamlanmış ve dur kuralı tetiklenmemiştir. Tetiklendiyse plan orada durmuştur.
- Hiçbir dosyada, commit'te ya da yorumda parola, belirteç, SID, Tailscale adresi, kullanıcı klasörü yolu ya da kurucunun hesap adı yoktur.
- `risk:guvenlik`: denetçinin bağımsız ACCEPT'i.

## Sonra

Mimar bu sonuçla F0-2b uygulama planını yazar. Kapsamı:
- Ortam seçimi; kurucunun kararıdır (K-013, kritik güvenlik kararı).
- Köprünün çalışacağı hesap ve kalıcı çalışma düzeneği.
- Gitdir ayrımı.
- Koşu başına job.
- İş başına çalışma alanı.
- Belirtecin taşınması.
- Ajan hesabından gelen bağlantıların reddi.
- Ağ izin listesi.

F0-2'nin kabul testi F0-2b ile geçer.

## Code'a iş devri

Önce issue #7 `durum:onayli` olur ve `YETKILER.md`'ye bu iş için uygulama yetkisi yazılır. Ardından kurucu, worktree seçili yeni bir Code oturumunda `/fos-is 7` yazar. Görev 1 ve 2 kurucu gerekmeden yürür. Görev 3, 4 ve 5 için kurucu aynı oturumda "başındayım, başla" der. `main`'e doğrudan push yoktur.
