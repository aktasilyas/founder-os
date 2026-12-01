# YEDEK-T1: Telefon veritabanının iç yedeği ve sentetik geri yükleme provası (veri katmanı) — R3

**R3 (2 Aralık):** uygulayıcı Görev 1'in dur koşulunda durdu (PR #230, rapor `af42f20`): `dart:io` `File.rename` var olan son adı siler; ezmeyen taşıma kanıtlanamadı. R3 taşımayı kaldırır: dosya baştan son adıyla yazılır, klasörün tam olduğunu dışlayıcı oluşturulan bir **işaret dosyası** söyler. Değişen yerler: "Yayım" bölümü, Y3, Y4, Y9, Y10, Y15, Görev 1, mutasyonlar. Gerisi R2 ile aynıdır.

R2, denetçinin R1 için verdiği PARTIAL_ACCEPT'i (PR #220, yorum 7322114091) ve kurucunun 1 Aralık yönünü işler: **en küçük güvenli kapsam**. Geri yükleme var olan bir veritabanının yerine geçmez; yalnız bu çağrının açtığı yeni bir yere yazar. Yer değiştirme, kilit, kurtarma ve temizlik bu dilimden çıktı. R1'in dosya denetimi, şema kimliği, geçiş ve eşzamanlılık bölümleri aynen durur.

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049: veri bütünlüğü). Plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/201-yedek-t1` |
| Rapor | `docs/superpowers/reports/2026-12-01-yedek-t1-telefon-yedegi-veri-katmani-rapor.md` |
| Program | AUTONOMY-READY spec §4 "Veri"; program §3 (#201) |

## Beş satır

- **Sonuç:** Telefon veritabanı tek dosyaya tutarlı biçimde yazılır ve o dosyadan **yeni, ayrı bir veritabanı dosyası** üretilir. Bozuk, tahrif edilmiş ya da yabancı dosya reddedilir. Hiçbir çağrı var olan bir dosyanın üzerine yazmaz, var olan bir dosyayı taşımaz ya da silmez.
- **Kural:** Yalnız veri katmanı ve testleri. Ekran, metin, Ayarlar bağlantısı ve cihazdaki uygulama kökü bu dilimde yok. Başarı yalnız tam sonuçta döner.
- **Neden:** Bugün telefonda yedek kodu yok; spec §4 yedeğin ayrı geri yükleme provasıyla kanıtlanmasını istiyor.
- **En küçük kanıt:** geçici dizinde gerçek dosyalarla v1–v5 provası; ret ve hata enjeksiyonu vakalarında kaynağın ve kökte önceden var olan her dosyanın bayt bayt aynı kalması.
- **Kapsam dışı:** canlı ya da boş veritabanının yerine geçme ve açılışa bağlama (ayrı dilim, ayrı plan); yarım kalan çalışma klasörlerinin temizliği; arayüz, paylaşım ve dosya seçici, son yedek tarihi (`app_settings`, şema v6), şifreleme, bulut, Android `allowBackup`, köprü belirteci (güvenli depoda kalır, yedeğe girmez), gerçek veri, cihazda prova (ayrı kurucu adımı).

**KAPSAM §4.4 ile ilişki.** Bu dilim geliştirici iç yedeği ve geri yükleme kanıtıdır. `docs/flutter/KAPSAM.md` §4.4'teki taşınabilir JSON dışa ve içe aktarma yükümlülüğü ve web→mobil taşınabilirlik aynen durur; bu plan onu değiştirmez ve karşılamaz. Kalıcı biçim değişikliği ayrı kurucu kararıdır.

## Hazır seçenekler (K-028)

| Seçenek | Değerlendirme |
|---|---|
| **SQLite `VACUUM INTO` ile fiziksel anlık görüntü** (seçilen) | SQLite'ın kendi tutarlı anlık görüntüsü; açık veritabanında çalışır, yeni paket istemez. Yayım ve geçiş sırası köprüdeki YEDEK-1/2'den alınır (`bridge/src/FounderOs.Bridge/Infrastructure/SqliteBackup.cs`: geçiş, son denetim, en sonda yayım). Köprüdeki ezmeyen taşımanın `dart:io` karşılığı yok; yayım burada işaret dosyasıdır |
| Platform çağrısıyla ezmeyen taşıma (`dart:ffi`: `MoveFileExW`, `renameat2`) | Reddedildi: `mobile/AGENTS.md` §3'te izinli olmayan içe aktarma, iki platformda ayrı kod, Android API 30 altı için ayrı yol. İşaret dosyası aynı güvenceyi yalnız `dart:io` ile verir |
| KAPSAM §4.4 JSON | Ayrı yükümlülük olarak durur (yukarıda). İç geri yükleme kanıtı için her sürüme okuyucu ister, tetikleyici ve kısıt taşımaz |
| Android otomatik yedeği | Bulut yedeğidir, kapsam dışı. Manifestte `android:allowBackup` yazılı değil; etkisi doğrulanmadı, ayrı karar konusu |

## Üretici kaynakları (`main@2b89220`)

| Olgu | Kaynak |
|---|---|
| Şema sürümü 5; adımlar 1→2 … 4→5, her biri kendi transaction'ında; tetikleyici ve dizinler `IF NOT EXISTS` ile yeniden koşabilir | `mobile/lib/data/db/app_database.dart` |
| Kalıcı dosya `driftDatabase(name: 'founder_os')`; `beforeOpen` `foreign_keys=ON` yapar ve `local` kullanıcısını ekler | `open_database.dart`, `app_database.dart` |
| `events` salt eklenir (`events_no_update`, `events_no_delete`); deney GO kapısı tetikleyicileri v4 ve v5'te | `mobile/lib/data/db/schema.drift` |
| Sürüm başına üretilmiş şemalar ve geçici dosyada geçiş testleri | `mobile/test/drift/founder_os/` (`generated/`, `migration_test.dart`) |
| Olay türleri `backup.exported`, `backup.imported`; geri yükleme yalnız boş veritabanına (bu dilimde çıktı her zaman yeni dosyadır; var olan veritabanına yazılmaz) | `docs/flutter/KAPSAM.md` §4.1, S4 |

## Davranış

### Dosya denetimi (yedek ve geri yükleme ortak)

Denetim dosyayı salt okunur açar ve şemayı yalnız **veri olarak** okur (`sqlite_master`); denetim bitmeden o dosyada tetikleyici, görünüm ya da geçiş çalıştırılmaz. Sıra:

1. Yol: olağan dosya; sembolik bağ değil; yanında `-wal`, `-shm`, `-journal` dosyası yok. Biri tutmazsa ret.
2. `PRAGMA integrity_check` tek satır `ok`; `PRAGMA foreign_key_check` satırsız.
3. `user_version` 1–5.
4. **Şema kimliği:** dosyanın şema nesneleri (tür, ad, tablo, SQL metni; SQLite'ın iç nesneleri hariç) o sürümün kabul kümesindeki bir parmak iziyle tam eşleşir. Eksik nesne (örnek: `events_no_update`, deney GO tetikleyicisi), değişmiş nesne ve **fazla** nesne (yabancı tetikleyici, görünüm, tablo) rettir.

Kabul kümesi `lib/data/backup/` içinde sabit tablodur: her sürüm için, o sürüme temiz kurulumla ya da daha eski bir sürümden gerçek geçiş adımlarıyla varılan şemaların parmak izleri. Bir koruma testi bu tabloyu her koşuda üretilmiş şemalardan ve gerçek geçiş adımlarından yeniden üretir ve bayt bayt eşitliğini sınar; şema değişip tablo güncellenmezse test kırılır.

Ret, tür adı taşır (yol reddi, bozuk, yabancı anahtar, bilinmeyen sürüm, şema uyuşmuyor, okunamıyor, yayım başarısız, olay yazılamadı). Ret metni dosya yolu, kullanıcı klasörü ve satır içeriği taşımaz.

### Yayım: taşıma yok, işaret dosyası (yedek ve geri yükleme ortak)

Çağıran dosya adını vermez; yalnız bir **kök dizin** verir. Kök, uygulamanın ya da testin özel dizinidir; sembolik bağ olan kök rettir.

1. **Çalışma klasörü.** Çağrı kökün içinde `Directory.createTemp` ile yeni bir klasör açar. Klasör önceden yoktu; bu çağrıdan başka sahibi yoktur.
2. **Dosya.** Veritabanı dosyası bu klasörde baştan son adıyla (`founder_os.sqlite`) hazırlanır ve denetlenir. Yedekte dosyayı `VACUUM INTO` oluşturur. Geri yüklemede dosya `File.create(exclusive: true)` ile açılır ve kaynak içine akışla yazılır; `File.copy` kullanılmaz (var olan dosyayı siler).
3. **Yayım.** Bütün denetimler bittikten ve dosya kapandıktan sonra aynı klasörde boş işaret dosyası (`TAMAM`) `File.create(exclusive: true)` ile açılır. İşaret varsa ret (yayım başarısız).
4. Dönen sonuç veritabanı dosyasının yoludur. **İşaret taşımayan klasör yarımdır:** içinde `founder_os.sqlite` olsa da hiçbir çağrı onu yedek ya da veritabanı saymaz. Yedeği okuyacak sonraki dilimler de bu kurala bağlıdır.

Bu dilimde **silme, taşıma ve kopyalama çağrısı yoktur** (`delete`, `rename`, `copy`). Ret, hata ya da kesintide çalışma klasörü olduğu gibi kalır (işaretsiz); çağrı kendi açtığı dahil hiçbir dosyayı silmez, kök içindeki başka klasöre dokunmaz. Yarım klasörlerin temizliği ayrı dilimdir.

**Dayanak (Dart 3.13.5 belgesi, Dart SDK kaynağı, SQLite belgesi; uygulayıcının Windows ölçümü raporda):**

| Özellik | Çağrı | Kanıt |
|---|---|---|
| Var olan adı ezmeyen oluşturma | `File.create(exclusive: true)` | Belge: var olan dosyada `FileSystemException`. Kaynak: `O_CREAT \| O_EXCL` (`runtime/bin/file_win.cc`). Ölçüm: `PathExistsException` |
| Var olan klasörü döndürmeyen oluşturma | `Directory.createTemp` | Belge: "newly created". Kaynak: Linux ve Android'de `mkdirat`, `EEXIST` olursa yeni adla yeniden dener (`directory_linux.cc`); Windows'ta `CreateDirectoryW`, başarısız olursa UUID adıyla yeniden dener (`directory_win.cc`). İki çağrı da var olan adda başarı dönmez |
| Dolu dosyaya yazmayan anlık görüntü | `VACUUM INTO` | SQLite belgesi: hedef yoksa ya da boşsa yazar, değilse hata. Boş dosyaya yazabildiği için yalnız çağrının açtığı klasörde kullanılır |

**Dur koşulu.** Görev 1 bu üç özelliği gerçek dosya sisteminde testle doğrular: (a) `createTemp` art arda çağrılarda ayrı ve boş klasör döner, kökte önceden var olan klasörlerin hiçbirini döndürmez; (b) var olan adda dışlayıcı oluşturma hata verir ve dosya aynı kalır; (c) dolu dosyaya `VACUUM INTO` hata verir ve dosya aynı kalır. Biri tutmazsa uygulayıcı başka yol denemez; raporu "takıldı" yapar ve durur.

### Yedek alma

1. `VACUUM INTO` çalışma klasöründeki dosyaya yazar.
2. Dosya denetimden geçer (yukarıdaki dört adım).
3. Yayım (işaret).
4. Yayımdan sonra `backup.exported` olayı (`actor='user'`) canlı veritabanına yazılır. Olay yazılamazsa çağrı hata döner (olay yazılamadı); dosya ve işaret **silinmez**, sonuç başarı sayılmaz.

Yedek dosyası `backup.exported` olayını içermez.

### Geri yükleme (yeni dosyaya)

1. Kaynak, çalışma klasöründe dışlayıcı açılan dosyaya akışla yazılır (kopya). Sonraki bütün denetimler bu kopyada yapılır; kaynak sonradan değişse de sonuç etkilenmez. Kaynağa yazılmaz, kaynak taşınmaz ve silinmez.
2. Kopya denetimden geçer (yukarıdaki dört adım).
3. Kopya uygulamanın veritabanı sınıfıyla açılır ve var olan geçiş adımlarıyla v5'e taşınır.
4. Taşınmış kopya yeniden denetlenir: bütünlük, yabancı anahtar ve v5 şema kimliği.
5. `backup.imported` olayı (`actor='user'`) kopyaya yazılır; kopya kapatılır ve yan dosyasız tek dosya olduğu doğrulanır.
6. Yayım (işaret). Başarı yalnız 1–6 tamamlanınca döner.

Üretilen dosya hiçbir veritabanının yerine konmaz ve uygulama onu açmaz. Kesinti anı için bayt eşitliği iddia edilmez; ölçülen şudur: kesintiden sonra kaynak ve kökte önceden var olan her dosya aynıdır ve yarım klasörde işaret yoktur.

Depo arayüzü `lib/domain/backup/`, gerçeklemesi `lib/data/backup/` altındadır; saat `Clock` ile gelir. Dosya işlemleri ve olay yazımı, testin belirli adımda hata verdirebildiği dar bir arayüzün ardındadır. Canlı veritabanı ve kök dizin parametredir; uygulamaya bağlama bu dilimde yapılmaz.

## Vakalar

Geçici dizinde gerçek dosyalar, `FixedClock`, sentetik veri. "Aynı" = bayt karşılaştırması; ret vakalarında kaynak ve kökte önceden var olan her dosya ayrı ayrı karşılaştırılır.

| # | Vaka | Beklenen |
|---|---|---|
| Y1 | v5 dolu veritabanı (dokuz tablo, olaylar, `users` satırı) → yedek → yeni dosyaya geri yükleme | Geri yüklenen dokuz tablo **yedek anındaki** içerikle eşit; tek fark bir `backup.imported` olayı. Canlı kaynaktaki `backup.exported` olayı yedekte yok. `users` satırı ve sahiplik zinciri (`owner_id`) korunur; `events` UPDATE ve DELETE reddi ile deney GO tetikleyicileri çalışıyor |
| Y2 | v1, v2, v3, v4 sürümünde kurulmuş veritabanının dosyası → geri yükleme | v5'e taşınır; ortak tabloların satırları korunur; v5 şema kimliği ve `SchemaVerifier` doğrular |
| Y3 | Üzerine yazmama: (a) kökte önceki çağrıların klasörleri (tam ve yarım) ve yabancı dosyalar varken yeni yedek ve yeni geri yükleme; (b) enjeksiyon: çalışma klasörüne işaret önceden konmuşken yayım; veritabanı adı dolu dosya olarak önceden konmuşken yedek ve geri yükleme; (c) kök sembolik bağ | (a) yeni çağrı yeni klasöre yazar, var olan her dosya aynı; (b) üçünde de ret (yayım başarısız), konmuş dosya aynı, başarı dönmez; (c) ret (yol reddi) |
| Y4 | Kaynak bozuk: rastgele baytlar; kırpılmış dosya; sayfası bozulmuş geçerli dosya; SQLite olmayan dosya | Ret (bozuk ya da okunamıyor); kaynak aynı; çalışma klasöründe işaret yok |
| Y5 | Kaynakta yabancı anahtar ihlali (kısıt kapalıyken eklenmiş yetim satır) | Ret (yabancı anahtar) |
| Y6 | `user_version` 0, 6, 999 | Ret (bilinmeyen sürüm) |
| Y7 | Şema kimliği: v5 dosyasında `events_no_update` kaldırılmış; deney GO tetikleyicisi kaldırılmış; bir CHECK kısıtı değiştirilmiş; fazladan tetikleyici eklenmiş (çalışırsa satır yazacak biçimde); fazladan görünüm; aynı tablo adlarını taşıyan yabancı veritabanı. Ayrıca v3 dosyasında fazladan tetikleyici | Ret (şema uyuşmuyor). Eklenen tetikleyicinin **çalışmadığı** ölçülür (yazacağı satır yok); geçiş başlamaz |
| Y8 | Yol: kaynak sembolik bağ; kaynağın yanında `-wal` ya da `-journal`; kök yok; kök yazılamıyor | Ret (yol reddi ya da yayım başarısız); var olan dosyalar aynı; `backup.exported` yazılmaz |
| Y9 | Hata enjeksiyonu, geri yükleme: kopyalama hata; geçiş yarıda hata; `backup.imported` yazımı hata; yayım hata. Ayrıca her adımdan hemen sonra kesinti (çağrı orada bırakılır) | Her birinde başarı dönmez; çalışma klasöründe işaret yok; kaynak ve kökte önceden var olan her dosya aynı. Sonraki çağrı yarım klasöre dokunmadan yeni klasörde başarır |
| Y10 | Hata enjeksiyonu, yedek: denetim reddi; yayım hata; `backup.exported` yazımı hata | İlk ikisinde işaret yok ve canlı veritabanında olay yok. Üçüncüde çağrı hata döner (olay yazılamadı), dosya ve işaret yerinde, dosya denetimden geçer, canlı veritabanında olay yok |
| Y11 | Eşzamanlılık: ayrı bir bağlantı sürekli "fikir + olayı aynı transaction'da" yazarken yedek alınır | Yedek denetimden geçer ve iç tutarlıdır: yedekteki her fikrin olayı vardır, yarım transaction yoktur. Yalnız önce/sonra ekleme bu vakayı karşılamaz |
| Y12 | Kaynak, kopyalandıktan sonra değiştirilir | Sonuç kopyaya göredir; kaynak dosyaya yazılmamıştır |
| Y13 | Ret ve hata metinleri | Dosya yolu, kullanıcı klasörü ve satır içeriği yok |
| Y14 | Koruma testi: kabul kümesi tablosu | Üretilmiş şemalar ve gerçek geçiş adımlarından yeniden üretilenle bayt bayt eşit |
| Y15 | Silme, taşıma ve kopyalama yokluğu: dosya arayüzünde `delete`, `rename`, `copy` çağrısı yok; dosya oluşturma yalnız dışlayıcı ya da `VACUUM INTO`; işaret her zaman son dosya işlemi | Bütün vakalarda kaydedilen dosya işlemleri bu kurallara uyar |
| P1 | Üretilen dosya testte veritabanı sınıfıyla açılır; normal kullanım (fikir ekleme, karar) | Çalışır; olaylar yazılır |

## Yazma kapsamı

- Yeni: `mobile/lib/domain/backup/**`, `mobile/lib/data/backup/**`, `mobile/test/data/backup/**`, `mobile/test/domain/backup/**`.
- `mobile/pubspec.yaml` ve kilit dosyası: yalnız gerekirse ve yalnız `mobile/AGENTS.md` §6'da onaylı paket (`path_provider`, `path`); neden gerektiği raporda. Başka paket gerekiyorsa uygulayıcı durur.
- Rapor dosyası.
- **Dokunulmaz:** `mobile/lib/data/db/**` (şema, geçiş), `mobile/drift_schemas/**`, üretilmiş test şemaları, `mobile/lib/presentation/**`, `mobile/lib/app/**`, `mobile/lib/l10n/**`, Android manifestleri, var olan testler, `docs/flutter/KAPSAM.md`, `bridge/**`.

## Görevler

1. Yayım yolu ve dur koşulu kanıtı (çalışma klasörü, dışlayıcı oluşturma, `VACUUM INTO`, işaret); Y3, Y15 (önce test). Kanıt yoksa dur.
2. Dosya denetimi, şema kimliği tablosu ve koruma testi; Y4–Y8, Y13, Y14.
3. Yedek alma (Y1'in ilk yarısı, Y10, Y11) ve geri yükleme (Y1, Y2, Y9, Y12, P1).
4. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `flutter build apk --debug`. Test sayısı önce (2389) ve sonra yazılır.

Planla kod çelişirse (örnek: `VACUUM INTO` drift üzerinden çalışmıyor; dur koşulundaki üç özellikten biri tutmuyor; geçişten geçmiş şemaların parmak izi kararlı değil) uygulayıcı tahminle ilerlemez; raporu "takıldı" yapar ve durur.

## Kabul

- Vakaların hepsi var ve geçiyor; "aynı" her yerde bayt karşılaştırmasıyla ölçülüyor.
- Farkta yalnız izinli yollar; var olan 2389 test aynen geçiyor.
- Mimar kendi kopyasında koşar ve birbirinden bağımsız en az şu mutasyonları örnekler: (a) `integrity_check` atlanır → Y4; (b) `foreign_key_check` atlanır → Y5; (c) şema kimliği yalnız tablo adına bakar → Y7; (d) fazla nesne denetimi kalkar → Y7; (e) işaret dışlayıcı olmadan açılır (var olan işaret kabul edilir) → Y3 (b); (f) çalışma klasörü `createTemp` yerine sabit adla açılır → Y3 (a); (g) geri yüklemede işaret geçişten önce konur → Y9; (h) hata yolunda dosya silinir → Y15; (i) yedekte işaret denetimden önce konur → Y10; (k) geri yüklemede kopya `File.copy` ile alınır → Y3 (b) ve Y15; (j) sürüm üst sınırı kalkar → Y6. Her mutasyon adı yazılı vakayı kırmalıdır.
- İşletim kanıtı satırları mimar ACCEPT yorumunda. Mock ile gerçek sınırı: masaüstü test koşusundaki SQLite ve dosya sistemi; cihazdaki uygulama kökü, gerçek veri, cihazda geri yükleme ve var olan veritabanının yerine geçme bu kabulün dışındadır.
- Denetçi aynı SHA için ACCEPT veriyor.
