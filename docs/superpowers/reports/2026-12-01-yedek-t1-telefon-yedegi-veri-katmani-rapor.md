# YEDEK-T1 (R3) — uygulama raporu

Plan: `docs/superpowers/plans/2026-12-01-yedek-t1-telefon-yedegi-veri-katmani.md` (R3, blob `6957ad2`). Issue #201. Dal `is/201-yedek-t1`; R2 tabanı `main@a6f42ad`, R3 için `origin/main@24ca390` dala merge edildi (`3215049`). Taslak PR #230.

## Durum

Bitti (Görev 1–4, düzeltme turu 1 ve 2); kabul bekleniyor.

## Kaldığı yer

- Son biten: düzeltme turu 2 (mimar yorumu 7327495250): Y11 belirlenimci, `_expectOnly` testleri; bu raporla aynı commit. Önceki commit'ler: Görev 1 `6c2c9ef`, Görev 2 `8ae7ecb`, Görev 3 `07272a3`, düzeltme turu 1 ve sınırlar `1c4f466`.
- Sıradaki: yok; PR #230 bağımsız doğrulama ve kabul bekliyor.
- Yarım iş yok.

## Görev 1 kanıtı (R3 dur koşulu)

`mobile/test/data/backup/backup_file_ops_test.dart`, Windows, Dart 3.13.5, gerçek geçici dizin:

| Özellik | Test | Sonuç |
|---|---|---|
| (a) `Directory.createTemp` | Kökte `yedek_` önekli 20 dolu klasör varken 100 çağrı: 100 ayrı, boş, kökün çocuğu; öncekilerin hiçbiri dönmedi, içerikleri aynı | Geçti |
| (b) `File.create(exclusive: true)` | Var olan adda `FileSystemException`, baytlar aynı; yeni adda boş dosya | Geçti |
| (c) `VACUUM INTO` | 4096 baytlık dolu dosyaya hata, baytlar aynı; yeni ada geçerli SQLite başlığı | Geçti |

Ek: akışla yazma (`writeOnlyAppend`, kırpmaz) baytları aynen taşır, boş olmayan hedefe yazmaz. Y15'in kaynak taraması: `lib/data/backup/**` içinde `delete`, `rename`, `copy`, `writeAs*`, `openWrite`, `createSync`, `FileMode.write/append` yok; her `.create(` `exclusive: true` taşır. Y3 ve Y15'in akış düzeyindeki vakaları Görev 3'te (yedek ve geri yükleme akışı yazılınca) eklenir.

R2 takılması (tarihçe): `File.rename` var olan adı siliyordu (`af42f20`); R3 taşımayı kaldırdı.

## Görev 2 notları

- Kabul kümesi: her sürümde tek parmak izi. Temiz kurulum (üretilmiş şema ve v5'te uygulamanın kendi kurulumu) ile her eski sürümden gerçek geçiş adımlarıyla varılan şema aynı parmak izini veriyor (SQLite `IF NOT EXISTS`i saklamıyor). Koruma testi geçişin hedef sürüme vardığını `user_version` ile de doğrular.
- SHA-256 elle yazıldı (paket eklemeden); FIPS vektörleri (boş, `abc`, 448 bit, bir milyon `a`) testte.
- Salt okunur açılış: drift `NativeDatabase(enableMigrations: false)` ve kurulumda `PRAGMA query_only = ON`, `PRAGMA trusted_schema = OFF`. `sqlite3` paketine doğrudan bağımlılık eklenmedi (onaylı listede yok), bu yüzden SQLite'ın `SQLITE_OPEN_READONLY` kipi kullanılmadı. Denetlenen dosya her zaman çağrının kendi çalışma klasöründeki kopya ya da `VACUUM INTO` çıktısıdır; kaynak SQLite ile hiç açılmaz.
- Mutasyon (a) yoklaması: ilk Y4 vakaları `integrity_check` atlanınca da başka okumada düşüyordu; yalnız bütünlük denetiminin yakalayacağı "dizin sayfası bozulmuş" vakası eklendi ve mutasyonu kırdığı görüldü.

## Görev 3 notları

`DriftBackupRepository` (`lib/data/backup/drift_backup_repository.dart`), arayüz `lib/domain/backup/backup_repository.dart`. Testler `test/data/backup/drift_backup_repository_test.dart`:

| Vaka | Nasıl ölçüldü |
|---|---|
| Y1 | Dokuz tablo dolu canlı v5 → yedek → geri yükleme; dokuz tablonun dökümü yedek anındakiyle eşit, tek fark bir `backup.imported`; canlıda bir `backup.exported`, yedekte yok; `events` UPDATE/DELETE ve GO kapısı tetikleyicisi reddediyor; `foreign_key_check` boş |
| Y2 | v1–v4 üretilmiş şemalı sentetik dosya → v5; ortak tablolar aynı; `SchemaVerifier.migrateAndValidate(…, 5)` geçti; kaynak baytları aynı |
| Y3 | (a) kökte tam ve yarım klasör, elle konmuş klasör ve yabancı dosya varken yedek ve geri yükleme: yeni klasör, var olan her dosya bayt bayt aynı. (b) işaret önceden konmuş (yedek ve geri yükleme) ve veritabanı adı dolu dosya olarak konmuş (yedekte `VACUUM INTO` öncesi, geri yüklemede dışlayıcı açılış öncesi): dördünde de `publishFailed`, konmuş dosya aynı. (c) kök sembolik bağ: `pathRejected` |
| Y7 | v3 dosyasına `events` eklemesinde satır yazan yabancı tetikleyici: `schemaMismatch`; çalışma klasöründeki kopyada tetikleyicinin yazacağı satır yok, `backup.imported` yok, `user_version` 3 (geçiş başlamadı) |
| Y8 | Kök yok (`pathRejected`), kök yazılamıyor (enjeksiyon, `publishFailed`), kaynak bağ ve yanında `-wal`/`-journal` (`pathRejected`, kökte klasör açılmadı); `backup.exported` yazılmadı |
| Y9 | Kopyalama hata (`unreadable`), geçiş yarıda hata (v1 kaynakta v2→v3 adımı; kopyada `suggestions` var, `idea_evidence` yok; `schemaMismatch`), `backup.imported` hata (`eventWriteFailed`), yayım hata (`publishFailed`); her adımdan (yayım hariç yedi adım) hemen sonra kesinti (`Error`, çağrı bırakılır) ve hata. Hepsinde işaretsiz klasör, kaynak ve kökteki önceki yedek bayt bayt aynı; ardından yeni çağrı yeni klasörde başarır ve yarım klasöre dokunmaz. Yayımdan sonraki kesinti: işaret kalır, başarı dönmez |
| Y10 | Denetim reddi (canlıya yabancı tetikleyici) ve yayım hata: işaret yok, canlıda olay yok. Olay yazımı hata: `eventWriteFailed`, dosya ve işaret yerinde, dosya denetimden geçer, canlıda olay yok |
| Y11 | Arka plan isolate'inde ayrı bağlantı (`createInBackground`, `busy_timeout`) sürekli fikir + olayı tek transaction'da yazarken yedek: yedek denetimden geçer; yedekteki her fikrin olayı, her olayın fikri var; yedekteki satır sayısı yedekten önceki ile sonraki arasında |
| Y12 | `fileWritten` adımında test kaynağa satır ekler: sonuçta o satır yok; kaynak testin bıraktığı baytlarla aynı |
| Y13 | Her ret `BackupException(<tür>)`; metinde geçici dizin, kullanıcı klasörü, satır içeriği ve dosya adı yok. Enjekte edilen hatanın metni yol taşır ve dışarı çıkmaz |
| Y15 | Kayıtlı dosya işlemleri (bütün vakalar, `tearDownAll`): yalnız `createWorkDir`, `createExclusive` (veritabanı ve işaret), `writeFrom`, `vacuumInto`; işaret her zaman son işlem. Ek olarak Görev 1'in kaynak taraması |
| P1 | Üretilen dosya `AppDatabase` ile açılır; `DriftIdeaRepository` ile fikir, araştırma ve karar; olaylar yazılır |

Hata enjeksiyonu: dosya işlemleri `BackupFileOps` sarmalayıcısıyla, adımlar `onStep` kancasıyla, geçiş ve olay yazımı drift `QueryInterceptor` ile (açılıştaki geçiş yürütücüsü de sarılır). Akıştan yalnız `BackupException` çıkar; testin kesintisi `Error` olduğu için olduğu gibi geçer.

## Denetçi kabul sınırları (yorum 7326236978)

| Madde | Kod | Test |
|---|---|---|
| 1. Y3 (b) yedek hedefi | `VACUUM INTO` öncesi hedef ad hiçbir türde (bağ izlenmeden) var olmamalı; sonrasında dosya denetiminin 1. adımı (`checkBackupPath`: olağan dosya, bağ değil, yan dosya yok) yeniden koşar; ikisi de `publishFailed` | `(b) yedek hedefi önceden konmuş`: (i) dolu dosya, (ii) boş dosya, (iii) sembolik bağ; üçünde `publishFailed`, konmuş nesne ve bağın gösterdiği dosya aynı, işaret yok, canlıda `backup.exported` yok |
| 2. Y3 (b) işaret | İşaret önceden konmuşsa dışlayıcı açılış başarısız, çağrı başarı dönmez. Geri yükleme kaynağı işarete bakılarak kabul edilmez | Önceden konmuş işaret vakaları (Görev 3, Y3 satırı); `işaretli klasördeki bozulmuş yedek geri yüklenmez`: işaretli klasördeki dosyada sayfa bozulunca `corrupt`/`unreadable`, kök aynı |
| 3. Yarım klasördeki kaynak | `_rejectHalfWorkDir`: kaynağın klasörü kökün çocuğuysa ve işaret yoksa `pathRejected` (Y8) | `Y8: kaynak kökün altındaki işaretsiz (yarım) klasörde`: `pathRejected`, yeni klasör açılmadı, kök aynı |
| 4. Y9 kesinti ayrımı | — | `yayımdan önce <adım> adımında kesinti` (`workDirCreated`, `fileWritten`, `checked`): işaret yok, olay yok. `yayımdan sonra kesinti`: dosya ve işaret yerinde, dosya denetimden geçer, başarı dönmez, olay yok (ayrı satır). Geri yükleme kesintisinde ayrıca yeni çağrının tek işaretli klasörü denetimden geçer |
| 5. Sınır satırı | — | Aşağıda |
| 6. Taban | — | 2396; bu teslimde tam koşu aşağıda |

Sınırlar:
- Denetim ile yazım arasındaki pencerede özel kökün içine başka bir sürecin yazması bu dilimde dışlanamaz; kökün uygulamaya özel dizin olması ön koşuldur.
- İşaret (`TAMAM`) bütünlük kanıtı değildir; geri yüklemede kaynak ön denetimi ve özel kopyada tam denetim her zaman yapılır.
- Fiziksel güç kaybı dayanıklılığı ve Android dosya sistemi davranışı bu masaüstü (Windows) kanıtından çıkarılamaz.

## Düzeltme turu 1 (yorum 7326664789)

| Madde | Yapılan |
|---|---|
| 1. Yedek hedefi `VACUUM INTO` öncesi | Yukarıdaki denetçi sınırları tablosu, madde 1 |
| 2. Yarım klasördeki kaynak; işaret kanıt değil | Aynı tablo, madde 2 ve 3 |
| 3. Parmak izi kodlaması | `schema_fingerprint.dart`: her alan ve her kayıt 8 baytlık büyük uçlu uzunluk önekiyle; SQL'siz nesne ayrı etiket (0/1); kayıt sayısı başta. Kabul tablosu Y14 ile yeniden üretildi (beş sürümün de değeri değişti). Testler: `Y7 gömme` (eski ayraçlı kodlamada iki kümenin aynı dizgeye indiği de gösterilir; yeni kodlamada parmak izleri ayrı), alan sınırı kaydırma, SQL'siz ile boş SQL ayrı; dosya düzeyinde `gömme: kaldırılan tetikleyicinin kaydı önceki nesnenin SQL metnine gömülmüş` (gerçek v5 dosyasında `events_no_update` kaldırılıp kaydı sıralamada önceki nesnenin SQL'ine gömülür): ret |
| 4. Y9 yayımdan sonraki kesinti | Ayrı satır: dosya ve işaret yerinde, dosya denetimden geçer, başarı dönmez, olay yok |
| Rapor | Durum, Kaldığı yer, Görev 3–4, sapmalar ve sınır satırları güncellendi |

Engellemeyen notlar:
- Y11 yazıcısı: beklemeler süre sınırlı (düzeltme turu 2'de 30 sn `timeout`).
- SHA-256: 55, 56, 63, 64, 65 baytlık sınır vektörleri eklendi (beklenen değerler Python `hashlib` ile bağımsız üretildi).
- Windows'ta sembolik bağ testleri bu makinede ayrıcalık hatası vermeden çalıştı; atlanan test yok.
- `writeFrom` oluşturmayı önceki dışlayıcı `createExclusive` çağrısına bırakıyor; değiştirilmedi (akışta her `writeFrom` öncesinde dışlayıcı oluşturma var, Y15 kaydı bunu ölçüyor).

## Düzeltme turu 2 (yorum 7327495250)

| Madde | Yapılan |
|---|---|
| 1. Y11 kararsız | Serbest yarışan yazıcı döngüsü kaldırıldı; sıralama `onStep` kancalarıyla belirlenimci. Yazıcı ayrı isolate'te ayrı bağlantı (`createInBackground`, `busy_timeout`). Önce 20 yazım taahhüt edilir. `workDirCreated` adımında (VACUUM INTO öncesi) bir yazım işlemi açılır, fikir satırını yazar ve taahhüt edilmeden bekler; VACUUM INTO bu açık işlemin üstünde koşar. `fileWritten` adımında işlem olay satırıyla tamamlanır ve yedek yayımlanmadan bir yazım daha taahhüt edilir; yedekten sonra 20 yazım daha. Ölçülen: yedekteki fikirler tam olarak ilk 20'dir (açık işlemin satırı ve sonra taahhüt edilenler yok), her fikrin olayı ve her olayın fikri var; canlıda 42 fikrin hepsi ve açık işlemin olayı var. Kilit yarışı kalmadığı için olay yazımı beklemez. Ürün kodu değişmedi. |
| 2. `_expectOnly` testi (M4) | `Y10: çalışma klasöründe beklenmeyen ad`: yedekte `fileWritten` adımında çalışma klasörüne `yabanci.txt` konur → `publishFailed`, işaret yok, `backup.exported` yok. Geri yüklemede iki vaka: ilk denetim (`fileWritten`) ve ikinci denetim (`eventWritten`, kapatma öncesi) → `publishFailed`, yeni klasörde işaret yok; ilk vakada kopyada `backup.imported` yok. M4 (`_expectOnly` koşulu `false`) uygulandığında üç test de düştü (99 geçti, 3 düştü); dosya geri alındı. |

Kanıt (aynı uç): `flutter test test/data/backup` art arda 30 koşu, 30/30 yeşil (her koşu 102 test); tam takım iki koşu 2498/2498 (taban 2396 + 102); format 0 değişiklik, analyze bulgu yok.

## Görev 4 (yeni uçta)

`dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` (tam takım, iki koşu), `flutter build apk --debug`. Sonuçlar (`1c4f466`): format temiz (0 değişiklik), analyze temiz, tam takım iki koşuda 2495/2495 yeşil (taban 2396 + 99 yedek testi), debug APK derlendi. Düzeltme turu 2 ucunda: tam takım iki koşu 2498/2498 (yalnız test dosyası değişti; APK yeniden derlenmedi).

## Plandan sapmalar

- Y3 ve Y15'in akış vakaları Görev 1 yerine Görev 3'te: akış olmadan sınanamazlar. Görev 1 platform özelliklerini ve kaynak taramasını kapsar.
- Denetim açılışı SQLite'ın salt okunur kipi (`SQLITE_OPEN_READONLY`) yerine `PRAGMA query_only = ON` ve `trusted_schema = OFF` ile: salt okunur kip `sqlite3` paketine doğrudan bağımlılık ister, paket onaylı listede yok. Açılan dosya her zaman çağrının kendi çalışma klasöründeki kopya ya da `VACUUM INTO` çıktısıdır; kaynak SQLite ile hiç açılmaz.

## Sorunlar

- Çözüldü: tam takım koşusunda Y11 bir kez `BackupException(eventWriteFailed)` ile düştü (tek başına ve backup klasöründe sekiz koşuda yeşil). Neden: arka plan yazıcısının sıkı döngüsü kilidi hemen yeniden alıyor, takım yükünde canlı bağlantının olay yazımı `busy_timeout` (10 sn) süresini aşıyordu (kilit açlığı; uygulamada tek bağlantı var). `1c4f466`'da yazıcıya 1 ms ara eklendi; bu yetmedi (mimarın bağımsız koşusunda 11 koşuda 3 düşüş). Düzeltme turu 2'de yarış kaldırıldı, sıralama belirlenimci (yukarıda).

## Ertelenen bulgular

- Kökün ata yollarındaki sembolik bağ denetlenmiyor; yalnız kökün kendisi. Android'de uygulama klasörü yolu (`/data/user/0` → `/data/data`) bağ içerdiğinden ata denetimi uygulamaya bağlama diliminde ayrı düşünülmeli.
- Canlı veritabanı WAL kipinde değil (`drift_flutter` varsayılanı); WAL kipindeki bir kaynaktan `VACUUM INTO` çıktısının ve geri yüklemenin yan dosya davranışı sınanmadı. Yan dosya kalırsa akış reddeder (`publishFailed`), yani hata kapalı yöndedir.
- Geçişin yarıda kalması `schemaMismatch` türüyle döner; planın tür listesinde "geçiş başarısız" yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok (R2'deki üç soru R3 ve 7326038957 ile yanıtlandı).
