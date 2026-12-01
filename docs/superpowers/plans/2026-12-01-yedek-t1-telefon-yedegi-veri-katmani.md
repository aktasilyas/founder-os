# YEDEK-T1: Telefon veritabanının iç yedeği ve sentetik geri yükleme provası (veri katmanı) — R2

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
| **SQLite `VACUUM INTO` ile fiziksel anlık görüntü** (seçilen) | SQLite'ın kendi tutarlı anlık görüntüsü; açık veritabanında çalışır, yeni paket istemez. Yayım ve geçiş sırası köprüdeki YEDEK-1/2'den alınır (`bridge/src/FounderOs.Bridge/Infrastructure/SqliteBackup.cs`: aday geçici dosyada geçiş, son denetim, üzerine yazmayan yayım) |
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

### Yayım: üzerine yazmayan tek yol (yedek ve geri yükleme ortak)

Çağıran son dosya adını vermez; yalnız bir **kök dizin** verir. Kök, uygulamanın ya da testin özel dizinidir; sembolik bağ olan kök rettir.

1. Çağrı, kökün içinde işletim sisteminin **dışlayıcı** oluşturduğu, adı çağrıca üretilen yeni bir çalışma klasörü açar. Klasör önceden yoktu; bu çağrıdan başka sahibi yoktur.
2. Aday dosya bu klasörde aday adıyla (`aday.sqlite`) hazırlanır ve denetlenir.
3. Yayım, adayın aynı klasör içinde son ada (`founder_os.sqlite`) alınmasıdır. Son ad o klasörde varsa ret; var olan hiçbir ad ezilmez.
4. Dönen sonuç son dosyanın yoludur. Son adı taşımayan klasör yarımdır: hiçbir çağrı onu yedek ya da veritabanı saymaz.

Bu dilimde **silme ve yer değiştirme yoktur.** Ret, hata ya da kesintide çalışma klasörü olduğu gibi kalır (son adsız); çağrı kendi açtığı dahil hiçbir dosyayı silmez, kök içindeki başka klasöre dokunmaz. Yarım klasörlerin temizliği ayrı dilimdir.

**Dur koşulu.** Görev 1, seçilen platform çağrılarının şu iki özelliği verdiğini kanıtlar: klasör oluşturma dışlayıcıdır (var olan ad başarı dönmez) ve yayım var olan adı ezmez. Kanıt belge alıntısı ve gerçek dosya sistemi testidir. Kanıtlanamazsa uygulayıcı başka yol denemez; raporu "takıldı" yapar ve durur.

### Yedek alma

1. `VACUUM INTO` çalışma klasöründeki aday dosyaya yazar.
2. Aday denetimden geçer (yukarıdaki dört adım).
3. Yayım.
4. Yayımdan sonra `backup.exported` olayı (`actor='user'`) canlı veritabanına yazılır. Olay yazılamazsa çağrı hata döner (olay yazılamadı); yayımlanan dosya **silinmez**, sonuç başarı sayılmaz.

Yedek dosyası `backup.exported` olayını içermez.

### Geri yükleme (yeni dosyaya)

1. Kaynak, çalışma klasöründeki aday dosyaya kopyalanır. Sonraki bütün denetimler bu kopyada yapılır; kaynak sonradan değişse de sonuç etkilenmez. Kaynağa yazılmaz, kaynak taşınmaz ve silinmez.
2. Kopya denetimden geçer (yukarıdaki dört adım).
3. Kopya uygulamanın veritabanı sınıfıyla açılır ve var olan geçiş adımlarıyla v5'e taşınır.
4. Taşınmış kopya yeniden denetlenir: bütünlük, yabancı anahtar ve v5 şema kimliği.
5. `backup.imported` olayı (`actor='user'`) kopyaya yazılır; kopya kapatılır ve yan dosyasız tek dosya olduğu doğrulanır.
6. Yayım. Başarı yalnız 1–6 tamamlanınca döner.

Üretilen dosya hiçbir veritabanının yerine konmaz ve uygulama onu açmaz. Kesinti anı için bayt eşitliği iddia edilmez; ölçülen şudur: kesintiden sonra kaynak ve kökte önceden var olan her dosya aynıdır ve yarım klasörde son ad yoktur.

Depo arayüzü `lib/domain/backup/`, gerçeklemesi `lib/data/backup/` altındadır; saat `Clock` ile gelir. Dosya işlemleri ve olay yazımı, testin belirli adımda hata verdirebildiği dar bir arayüzün ardındadır. Canlı veritabanı ve kök dizin parametredir; uygulamaya bağlama bu dilimde yapılmaz.

## Vakalar

Geçici dizinde gerçek dosyalar, `FixedClock`, sentetik veri. "Aynı" = bayt karşılaştırması; ret vakalarında kaynak ve kökte önceden var olan her dosya ayrı ayrı karşılaştırılır.

| # | Vaka | Beklenen |
|---|---|---|
| Y1 | v5 dolu veritabanı (dokuz tablo, olaylar, `users` satırı) → yedek → yeni dosyaya geri yükleme | Geri yüklenen dokuz tablo **yedek anındaki** içerikle eşit; tek fark bir `backup.imported` olayı. Canlı kaynaktaki `backup.exported` olayı yedekte yok. `users` satırı ve sahiplik zinciri (`owner_id`) korunur; `events` UPDATE ve DELETE reddi ile deney GO tetikleyicileri çalışıyor |
| Y2 | v1, v2, v3, v4 sürümünde kurulmuş veritabanının dosyası → geri yükleme | v5'e taşınır; ortak tabloların satırları korunur; v5 şema kimliği ve `SchemaVerifier` doğrular |
| Y3 | Üzerine yazmama: (a) kökte önceki çağrıların klasörleri (tam ve yarım) ve yabancı dosyalar varken yeni yedek ve yeni geri yükleme; (b) çalışma klasöründe son ad önceden konmuşken yayım (enjeksiyon); (c) kök sembolik bağ | (a) yeni çağrı yeni klasöre yazar, var olan her dosya aynı; (b) ret (yayım başarısız), konmuş dosya aynı; (c) ret (yol reddi) |
| Y4 | Kaynak bozuk: rastgele baytlar; kırpılmış dosya; sayfası bozulmuş geçerli dosya; SQLite olmayan dosya | Ret (bozuk ya da okunamıyor); kaynak aynı; çalışma klasöründe son ad yok |
| Y5 | Kaynakta yabancı anahtar ihlali (kısıt kapalıyken eklenmiş yetim satır) | Ret (yabancı anahtar) |
| Y6 | `user_version` 0, 6, 999 | Ret (bilinmeyen sürüm) |
| Y7 | Şema kimliği: v5 dosyasında `events_no_update` kaldırılmış; deney GO tetikleyicisi kaldırılmış; bir CHECK kısıtı değiştirilmiş; fazladan tetikleyici eklenmiş (çalışırsa satır yazacak biçimde); fazladan görünüm; aynı tablo adlarını taşıyan yabancı veritabanı. Ayrıca v3 dosyasında fazladan tetikleyici | Ret (şema uyuşmuyor). Eklenen tetikleyicinin **çalışmadığı** ölçülür (yazacağı satır yok); geçiş başlamaz |
| Y8 | Yol: kaynak sembolik bağ; kaynağın yanında `-wal` ya da `-journal`; kök yok; kök yazılamıyor | Ret (yol reddi ya da yayım başarısız); var olan dosyalar aynı; `backup.exported` yazılmaz |
| Y9 | Hata enjeksiyonu, geri yükleme: kopyalama hata; geçiş yarıda hata; `backup.imported` yazımı hata; yayım hata. Ayrıca her adımdan hemen sonra kesinti (çağrı orada bırakılır) | Her birinde başarı dönmez; çalışma klasöründe son ad yok; kaynak ve kökte önceden var olan her dosya aynı. Sonraki çağrı yarım klasöre dokunmadan yeni klasörde başarır |
| Y10 | Hata enjeksiyonu, yedek: denetim reddi; yayım hata; `backup.exported` yazımı hata | İlk ikisinde son ad yok ve canlı veritabanında olay yok. Üçüncüde çağrı hata döner (olay yazılamadı), yayımlanan dosya yerinde ve denetimden geçer, canlı veritabanında olay yok |
| Y11 | Eşzamanlılık: ayrı bir bağlantı sürekli "fikir + olayı aynı transaction'da" yazarken yedek alınır | Yedek denetimden geçer ve iç tutarlıdır: yedekteki her fikrin olayı vardır, yarım transaction yoktur. Yalnız önce/sonra ekleme bu vakayı karşılamaz |
| Y12 | Kaynak, kopyalandıktan sonra değiştirilir | Sonuç kopyaya göredir; kaynak dosyaya yazılmamıştır |
| Y13 | Ret ve hata metinleri | Dosya yolu, kullanıcı klasörü ve satır içeriği yok |
| Y14 | Koruma testi: kabul kümesi tablosu | Üretilmiş şemalar ve gerçek geçiş adımlarından yeniden üretilenle bayt bayt eşit |
| Y15 | Silme ve taşıma yokluğu: dosya arayüzünde silme çağrısı yok; taşıma yalnız çalışma klasörü içinde aday addan son ada | Bütün vakalarda kaydedilen dosya işlemleri bu iki kurala uyar |
| P1 | Üretilen dosya testte veritabanı sınıfıyla açılır; normal kullanım (fikir ekleme, karar) | Çalışır; olaylar yazılır |

## Yazma kapsamı

- Yeni: `mobile/lib/domain/backup/**`, `mobile/lib/data/backup/**`, `mobile/test/data/backup/**`, `mobile/test/domain/backup/**`.
- `mobile/pubspec.yaml` ve kilit dosyası: yalnız gerekirse ve yalnız `mobile/AGENTS.md` §6'da onaylı paket (`path_provider`, `path`); neden gerektiği raporda. Başka paket gerekiyorsa uygulayıcı durur.
- Rapor dosyası.
- **Dokunulmaz:** `mobile/lib/data/db/**` (şema, geçiş), `mobile/drift_schemas/**`, üretilmiş test şemaları, `mobile/lib/presentation/**`, `mobile/lib/app/**`, `mobile/lib/l10n/**`, Android manifestleri, var olan testler, `docs/flutter/KAPSAM.md`, `bridge/**`.

## Görevler

1. Yayım yolu ve dur koşulu kanıtı (dışlayıcı klasör, ezmeyen yayım); Y3, Y15 (önce test). Kanıt yoksa dur.
2. Dosya denetimi, şema kimliği tablosu ve koruma testi; Y4–Y8, Y13, Y14.
3. Yedek alma (Y1'in ilk yarısı, Y10, Y11) ve geri yükleme (Y1, Y2, Y9, Y12, P1).
4. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `flutter build apk --debug`. Test sayısı önce (2389) ve sonra yazılır.

Planla kod çelişirse (örnek: `VACUUM INTO` drift üzerinden çalışmıyor; dışlayıcı klasör ya da ezmeyen yayım kanıtlanamıyor; geçişten geçmiş şemaların parmak izi kararlı değil) uygulayıcı tahminle ilerlemez; raporu "takıldı" yapar ve durur.

## Kabul

- Vakaların hepsi var ve geçiyor; "aynı" her yerde bayt karşılaştırmasıyla ölçülüyor.
- Farkta yalnız izinli yollar; var olan 2389 test aynen geçiyor.
- Mimar kendi kopyasında koşar ve birbirinden bağımsız en az şu mutasyonları örnekler: (a) `integrity_check` atlanır → Y4; (b) `foreign_key_check` atlanır → Y5; (c) şema kimliği yalnız tablo adına bakar → Y7; (d) fazla nesne denetimi kalkar → Y7; (e) yayım var olan son adı ezer → Y3 (b); (f) çalışma klasörü dışlayıcı değil, sabit adla açılır → Y3 (a); (g) geçiş son adda yapılır (aday adı atlanır) → Y9; (h) hata yolunda dosya silinir → Y15; (i) yedek doğrudan son ada yazılır → Y10; (j) sürüm üst sınırı kalkar → Y6. Her mutasyon adı yazılı vakayı kırmalıdır.
- İşletim kanıtı satırları mimar ACCEPT yorumunda. Mock ile gerçek sınırı: masaüstü test koşusundaki SQLite ve dosya sistemi; cihazdaki uygulama kökü, gerçek veri, cihazda geri yükleme ve var olan veritabanının yerine geçme bu kabulün dışındadır.
- Denetçi aynı SHA için ACCEPT veriyor.
