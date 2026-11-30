# YEDEK-1 uygulama raporu

## Durum

Bitti (düzeltme turları R2 ve R3 dahil). Mimarın Windows koşusu ve denetçinin aynı SHA için uygulama kabulü bekleniyor. [Issue #156](https://github.com/aktasilyas/founder-os/issues/156) · [Onaylı plan](https://github.com/aktasilyas/founder-os/blob/0ac4588d00ad54c97dad1c39522fd53a0cf335ca/docs/superpowers/plans/2026-11-30-yedek-1-kopru-yedegi.md)

## Kaldığı yer

R3 (Claude Code): `a2a456e` (hedef `-journal` kuralı) ve bu rapor; sıradaki iş yok. R2: `cbf83d1` (teşhis), `acc1ddb` (test yalıtımı). Görev 1 `f7b67e4`, Görev 2 `49f4d56` ile tamamlandı. Görev 3'ün Linux teslim koşusu aynı uygulama SHA'sında (`49f4d5690de1c854e2b5d7dd3fe11d16a7597d23`) geçti. Teslim dalı `is/156-yedek-1`.

## Linux doğrulaması

.NET SDK `10.0.404` ile `bridge/` klasöründe çalıştırıldı.

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes` | Geçti |
| `dotnet test FounderOs.Bridge.sln` | 1.206 geçti, 3 atlandı, 0 başarısız (1.209 toplam) |

Başlangıçta `1d3cb2e` tabanında 1.158 geçti, 3 atlandı, 0 başarısız (1.161 toplam). Görev 1 sonunda 1.193 geçti, 3 atlandı, 0 başarısız (1.196 toplam). Testler ilgili uygulama adımından önce yazıldı ve teslimde 48 yeni test vakası geçti.

Üç atlama başlangıçla aynı Windows testleridir. `Job_add_failure_throws_containment_exception`, `Timeout_kills_and_throws` ve `Child_does_not_see_parent_canary_variable`.

## Kabul kanıtı

| Denetim | Sentetik kanıt |
|---|---|
| WAL ve sürüm | Açık v5 yazıcının otomatik checkpoint'i kapalı. WAL doluyken commit edilen proje, iş ve olay yedekte var. Açık transaction satırı yedekte yok. Kaynak ve yedek v5 kalıyor. Depo denemesi ikinci geçici kopyada ve yalnız o kopyanın havuzu kapatılıyor. |
| Atomik yayın ve sahiplik | Yedek ve geri yüklemede dolu hedef, yalnız WAL, yalnız SHM ve aynı yol reddediliyor. Yarışta tek çıktı kalıyor. Yayın öncesi eklenen dış WAL korunuyor ve çağrının çıktısı kaldırılıyor. Kimliği farklı kopya ile dışarıdan değiştirilen çıktı korunuyor. |
| Kimlik | Eksik, bozuk başlıklı, kırpılmış, boş, ilgisiz, v4 ve daha yeni girdiler ayrı sonuçlarla reddediliyor. Eksik, yeniden adlandırılmış veya üretilmiş sütun, eksik veya işlevsiz tetikleyici ve yabancı anahtar ihlali de reddediliyor. Beklenen sütunlar v5 ve v6 şemasına karşı sınanıyor. |
| Tek dosya | v5 ve v6 yedeklerinden geri yüklenen ana dosya temiz bir klasöre tek başına kopyalanıyor. Ham SQLite v6, beş tablonun satırları ve kimlikleri, `source_idea_id`, `foreign_key_check` ve olayların UPDATE/DELETE reddi doğrulanıyor. Yayımlanan hedef daha sonra `SqliteJobStore` ile de açılıyor. |
| Giriş ve şema | `Program.cs` farkında komutlar normal `CreateBuilder(args)` ve `builder.Build()` satırlarından önce ayrılıyor. Sentetik giriş sürecinde boşluklu yollar, 0/1 çıkış kodu, Türkçe tek satır, boş stderr ve bozuk ayarda sırsız çıktı doğrulanıyor. Taze v6 ile v1–v5 geçişleri, v5'in tekrar açılışı ve mevcut şema eşitliği testi geçiyor. |

## Plandan sapmalar

- Dolu v5 için mevcut `MigrationTests` düzeni ortak kullanıldı. `bridge-v4.db` sentetik kopyasına v5'in iki hedef satırı ve şeması eklenip `user_version=5` yazılıyor. Denetçinin teslim notu uyarınca yeni ikili fikstür gerekmedi.
- Windows'ta yayın `File.Move(..., overwrite: false)` ile yapılır. Linux izinde .NET'in önce varlık denetimi, sonra üzerine yazabilen `rename` çağrısı yapabildiği görüldü. Linux'ta aynı klasör içinde `renameat2(RENAME_NOREPLACE)` kullanılır.
- Linux'ta üst dizin için symlink testi çalıştı ve `ReparsePoint` ile kaynak ve hedef reddi doğrulandı. Aynı testin junction dalı Windows'a özel ve Windows koşusunda çalışır.

## Sorunlar

- NuGet önbelleğinin varsayılan konumu yazma korumalıydı (`NU1900`, `NU1905`). HTTP önbelleği geçici, yazılabilir bir dizine yönlendirildi ve kilitli restore yeniden çalıştı.
- SQLite çevrimiçi kopyası kaynak WAL kipini taşıyabiliyor. Geçici çıktı ayrı bağlantıda DELETE kipine geçirilip salt okunur doğrulandı. Geri yüklemede geçiş WAL'ı, ilgili depo havuzu kapandıktan sonra `wal_checkpoint(TRUNCATE)` ile ana dosyaya alındı. Meşgul checkpoint testi yayını durdurdu.
- Güvence, kurucunun güvendiği ve dış yazana kapalı klasör ile aynı protokoldeki çağrıları kapsar. Son kontrolde dış yan dosya veya değişmiş hedef görülürse hata döner. Geri alırken açık tutulan dosya kimliği, boyut ve son yazma zamanı eşleşir. Dış yazanın yarışına karşı mutlak güvence yoktur.

## Ertelenen bulgular

Canlı veritabanı, kurucunun yedeği ve telefonla doğrulama ayrı kurucu kararına bağlı.

## İlyas'tan beklenen

Mimarın kendi kopyasında Windows koşusu ve aynı uygulama SHA'sı için denetçi ACCEPT'i bekleniyor. Bu koşu junction dalını da kapsıyor.

## Mimara sorular

Açık soru yok.

## Düzeltme turu R1

Mimarın `1f00891` üzerindeki Windows koşusunda 1.208 test geçti, 1 test `UnsafePath` yerine `IoFailed` döndüğü için başarısız oldu. [R1 yorumu](https://github.com/aktasilyas/founder-os/issues/156#issuecomment-7282455139)

1. **Windows dosya paylaşımı.** (a) seçildi. Windows, yeni açılan tanıtıcının paylaşım kipini açık tanıtıcıların erişim haklarıyla da karşılaştırır. Geçici dosya atomik oluşturulur ve `FileShare.ReadWrite | FileShare.Delete` ile salt okunur bir tanıtıcı açılır. İki tanıtıcının aynı dosya kimliğine sahip olduğu doğrulanınca yazma erişimli tanıtıcı kapanır. Böylece `File.WriteAllBytes` ile dışarıdan yazma gerçekleşebilir. Mevcut kimlik, boyut ve son yazma zamanı denetimi geri almayı yönetir. Yedekleme ve geri yükleme testleri `UnsafePath` sonucunu ve dışarıdan yazılan baytların korunmasını doğrular.
2. **Kapalı WAL kaynağının yan dosyaları.** Önce yazılan test, düzgün kapatılmış ve başlangıçta yalnız ana dosyası olan kaynağın dosya kümesinin değiştiğini gösterdi. Paketle gelen SQLite 3.53.3, normal salt okunur açılışta boş bir `-wal` ve bir `-shm` bırakıyor. Aynı SQLite ile `locking_mode=EXCLUSIVE` denemesinde okuma `SQLITE_IOERR_LOCK` ile başarısız oldu. `immutable=1` ile kilitleri atlamak eşzamanlı yazanın WAL kayıtlarını gözden kaçırabilir. Sonradan yan dosya silmek de eşzamanlı bağlantıya müdahale edebilir. Tutarlı WAL anlık görüntüsü için normal kilitleme yolu korundu. Test, kaynak klasöründeki iki yan dosyayı, ana dosyanın baytlarının korunduğunu ve yedeğin satırlarını doğruluyor.

### Linux doğrulaması

Komutlar `bridge/` klasöründe .NET SDK `10.0.404` ile koşuldu.

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build --no-restore` | 1.208 geçti, 3 atlandı, 0 başarısız (1.211 toplam) |

Önceki Linux tesliminde 1.206 test geçmişti. Bu turda iki test vakası eklendi. Üç mevcut Windows testi Linux’ta yine atlandı. R1 tesliminde mimarın Windows koşusu ve aynı SHA için denetçi kabulü bekleniyor.

### Ertelenen bulgular

- Genel SQL ve geçiş hatalarının `IntegrityFailed` koduna eşlenmesi teşhisi zorlaştırıyor.
- Sahiplik denetimi ile silme arasındaki yarış mevcut güven sınırının içinde kalıyor.
- Fazladan sütun taşıyan bir v5 dosyasının geçişi başarısız olduğunda yanlış hata kodu dönüyor.

## Düzeltme turu R2

Uygulayan Claude Code (Y-027 şart 7 devri, yetki Y-017). [R2 yorumu](https://github.com/aktasilyas/founder-os/issues/156#issuecomment-7284712386). Taban `a527b36`.

1. **Neden görünür kılındı (`cbf83d1`).** `BackupResult` ve `RestoreResult` konuma bağlı olmayan bir `Failure` alanı taşır. Yalnız `IoFailed` sonucunda dolar: istisna türü ve `HResult`, SQLite istisnasında ayrıca genişletilmiş hata kodu (`FileNotFoundException 0x80070002`). İstisna iletisi yol taşıyabildiği için alınmaz; yığın izi yok. `BackupCommand` çıktısı değişmedi. `Invalid_inputs_leave_no_output` artık başarısızlıkta durumu ve bu ayrıntıyı yazar.
2. **Neden.** Teşhisli 6 tam koşunun 3'ünde yine bir varyant düştü: `newer`, `fake-column`, `inert-trigger`; üçü de `UnsafePath` döndü. Mimarın koşularında düşen `missing-column` ve `missing-trigger` `IoFailed` dönmüştü. Düşen beş varyantın ortak noktası, fikstürü `source.CreateStore()` ile kurmaları. Hiçbir koşuda başka bir varyant düşmedi. `CreateStore()` havuzlu bir WAL bağlantısını açık bırakıyor, bu yüzden kaynağın yanında `-wal` ve `-shm` kalıyor. Paralel koşan başka bir testin `TempDb.Dispose()` içindeki `SqliteConnection.ClearAllPools()` çağrısı bu bağlantıyı başka bir iş parçacığında kapatıyor. Son bağlantı kapanınca SQLite yan dosyaları siliyor. Yedekleyici `CheckSourceSidecars` içinde yan dosyayı varlık denetimiyle kimlik açılışı arasında kaybediyor. Dosya `GetLongPathName` öncesinde kaybolursa sonuç `UnsafePath`, `FileIdentity.AtPath` açılışında kaybolursa `FileNotFoundException`, yani `IoFailed` oluyor. Neden geçici bir paylaşım ihlali değil, testler arası havuz etkileşimi.
3. **Kalıcı düzeltme (`acc1ddb`).** R2 yorumundaki ikinci yol seçildi: testler yalıtıldı. Üretim kodunda davranış değişmedi; yalnız teşhis alanı eklendi. `SqliteBackupTests` içindeki üç `CreateStore()` çağrısı `CreateReleasedStore` yardımcısına geçti. Yardımcı, depoyu kurduktan sonra yalnız o dosyanın havuzunu `ClearPool` ile boşaltıyor ve yan dosyaların kalmadığını doğruluyor. Böylece yedek sırasında başka bir iş parçacığının kapatabileceği bağlantı kalmıyor. Sözleşme gevşemedi: üzerine yazma ve yan dosya kuralları aynı. Kaybolan yan dosya hâlâ hata sonucu veriyor. Ayrıca `Describe` için iletisiz biçimi sabitleyen bir test eklendi.

### Windows doğrulaması

Kurucunun makinesinde, `bridge/` klasöründe, .NET SDK `10.0.404` ile uç `acc1ddb` üzerinde koşuldu.

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build`, art arda 5 tam koşu | 5/5 koşuda 1.212 geçti, 0 başarısız, 0 atlandı |

Düzeltmeden önce, aynı makinede teşhisli 6 tam koşunun 3'ünde 1 yedek testi düştü (1.210/1.211). Bilinen ilgisiz `JobWorkerTests.Recovery_survives_a_refused_interrupted_save_and_keeps_serving("containment")` kararsızlığı bu 11 koşunun hiçbirinde görülmedi; yine de ayrı sayılır. Linux'ta R2 koşusu yapılmadı; değişiklik platformdan bağımsız test kodu ve teşhis alanıdır.

### Ertelenen bulgular

R1'in üç bulgusu aynen sürer. R2'de bir bulgu eklendi:

- **Canlı köprüde yan dosya kaybolması.** Yedek alınırken köprü veritabanına son bağlantısını kapatırsa (örneğin köprü kapanırken) aynı yarış üretimde de görülebilir. Sonuç güvenli yöndedir: `UnsafePath` ya da `IoFailed` döner, hiçbir şey yayınlanmaz. Komutu yeniden çalıştırmak yeterlidir. Sınırlı yeniden deneme bu turda eklenmedi, çünkü neden paylaşım ihlali değil ve "şüphede dur" kuralı korunuyor.

## Düzeltme turu R3

Uygulayan Claude Code (Y-017; ikinci tur mimarın gerekçesiyle, kurucu onayı mimar yorumunda). [R3 yorumu](https://github.com/aktasilyas/founder-os/issues/156#issuecomment-7286493408). Kaynak: denetçinin `YEDEK-1/TESLIM` T1 CHALLENGE'ı. Taban `9f3a067`, uygulama `a2a456e`.

**Bulgu.** Hedef denetimleri yalnız `-wal` ve `-shm` dosyalarına bakıyordu. Hedefin yanında eski, sıcak bir `-journal` kalmışsa SQLite ilk açılışta onu yeni dosyaya uygular ve veri sessizce eski sayfalarla değişir.

**Değişiklik.**
- `SidecarsExist` artık `-wal`, `-shm` ve `-journal` dosyalarını aynı kuralla denetliyor. Her biri ayrı denetlendiği için bir reparse noktası kısa devreyle atlanmıyor. Aynı yardımcıyı kullanan üç yer de kurala bağlandı:
  - yayından önceki `DestinationOccupied` iki kez çağrılıyor; önceden varsa sonuç `DestinationExists`, dosyaya dokunulmuyor;
  - yayın sonrası denetim; yayın arasında ortaya çıkarsa sonuç `UnsafePath`, yalnız çağrının kendi çıktısı geri alınıyor;
  - geçici dosyanın `VerifyStandalone` denetimi. Burada `-journal` zaten ayrıca aranıyordu; ayrı denetim kaldırıldı, sonuç aynı.
- Komut iletisi: "Hedef veya hedefin WAL, SHM ya da günlük (-journal) dosyası zaten var."
- README'nin "Yedek" bölümü `-journal` kuralını ve nedenini anlatıyor.

**Testler (önce yazıldı, düzeltmeden önce 10'u kırmızıydı; yedek ve geri yükleme için ayrı vakalar).**
- **Bayt koruma:** `Existing_destination_or_sidecar_is_preserved` testine `-journal` vakaları eklendi. Sonuç `DestinationExists`, günlüğün baytları değişmemiş, klasörde yalnız o dosya var.
- **Yayın sırasında oluşan günlük:** `Journal_appearing_around_publish_is_preserved_and_own_output_is_rolled_back` dört vaka içeriyor: yedek ve geri yükleme, her biri `beforePublish` ve `afterPublish` kancasıyla. Sonuç `UnsafePath`, dış günlük korunmuş, çağrının çıktısı kaldırılmış.
- **Sıcak günlük gerilemesi:** `Stale_hot_journal_at_destination_is_rejected_and_never_applied` senaryoyu doğrudan kuruyor, eşdeğer teste gerek kalmadı.
  - Eski veritabanı geri alma günlüğü kipinde ve `cache_size=1` ile açılıyor. Kesilen işlem sayfaları commit'ten önce ana dosyaya yazıyor.
  - Ana dosya ile günlük, işlem açıkken kopyalanıyor; günlüğün bir kopyası hedefin yanına konuyor.
  - Testin kendisi günlüğün gerçekten sıcak olduğunu kanıtlıyor: SQLite günlük başlığı doğrulanıyor, kesilmiş kopya açılınca günlük uygulanıyor ve değişiklik geri alınıyor.
  - Aynı hedefe yedek ya da geri yükleme `DestinationExists` ile reddediliyor. Ana dosya oluşmuyor, günlüğün baytları değişmiyor.
- Mevcut WAL, SHM, sahiplik ve tek dosya testleri değişmeden geçti. Yalnız `BackupCommandTests` içindeki iki ileti beklentisi yeni metne güncellendi.

### Windows doğrulaması

Kurucunun makinesinde, `bridge/` klasöründe, .NET SDK `10.0.404` ile uç `a2a456e` üzerinde koşuldu.

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build`, art arda 5 tam koşu | 5/5 koşuda 1.220 geçti, 0 başarısız, 0 atlandı |

Linux koşusu bu oturumda yapılmadı. Mimar aynı uç için ayrı bir Codex Cloud test görevi hazırlıyor.

### Linux doğrulaması

Ayrı Codex Cloud koşusu `bridge/` klasöründe .NET SDK `10.0.404` ile yapıldı.

| Denetim | Sonuç |
|---|---|
| Doğrulanan uç SHA | `16c2056af17f9be5fd6845fe281f85bdea3c0dea` |
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build --no-restore` | 1.217 geçti, 0 başarısız, 3 atlandı, 1.220 toplam |

### Ertelenen bulgular

R1 ve R2'nin bulguları aynen sürer; R3'te yeni bulgu yok.
