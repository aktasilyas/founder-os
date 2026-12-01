# YEDEK-T1: Telefon veritabanının iç yedeği ve sentetik geri yükleme provası (veri katmanı) — R1

R1, denetçinin PLAN T1 CHALLENGE'ını (PR #220, 1 Aralık 17:55 UTC; dört bağlayıcı madde) işler.

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049: veri bütünlüğü). Plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/201-yedek-t1` |
| Rapor | `docs/superpowers/reports/2026-12-01-yedek-t1-telefon-yedegi-veri-katmani-rapor.md` |
| Program | AUTONOMY-READY spec §4 "Veri"; program §3 (#201) |

## Beş satır

- **Sonuç:** Telefon veritabanı tek dosyaya tutarlı biçimde yazılır ve o dosyadan boş bir veritabanına geri yüklenir. Bozuk, tahrif edilmiş ya da yabancı dosya hiçbir şeyi değiştirmeden reddedilir; yarıda kalan geri yükleme eski hedefi korur.
- **Kural:** Yalnız veri katmanı ve testleri. Ekran, metin, Ayarlar bağlantısı ve cihazdaki uygulama kökü bu dilimde yok. Başarı yalnız tam sonuçta döner.
- **Neden:** Bugün telefonda yedek kodu yok; spec §4 yedeğin ayrı geri yükleme provasıyla kanıtlanmasını istiyor.
- **En küçük kanıt:** geçici dizinde gerçek dosyalarla v1–v5 provası; ret ve hata enjeksiyonu vakalarında kaynak, hedef ve yan dosyaların bayt bayt aynı kalması.
- **Kapsam dışı:** arayüz, paylaşım ve dosya seçici, son yedek tarihi (`app_settings`, şema v6), şifreleme, bulut, Android `allowBackup`, köprü belirteci (güvenli depoda kalır, yedeğe girmez), gerçek veri, cihazda prova (ayrı kurucu adımı).

**KAPSAM §4.4 ile ilişki.** Bu dilim geliştirici iç yedeği ve geri yükleme kanıtıdır. `docs/flutter/KAPSAM.md` §4.4'teki taşınabilir JSON dışa ve içe aktarma yükümlülüğü ve web→mobil taşınabilirlik aynen durur; bu plan onu değiştirmez ve karşılamaz. Kalıcı biçim değişikliği ayrı kurucu kararıdır.

## Hazır seçenekler (K-028)

| Seçenek | Değerlendirme |
|---|---|
| **SQLite `VACUUM INTO` ile fiziksel anlık görüntü** (seçilen) | SQLite'ın kendi tutarlı anlık görüntüsü; açık veritabanında çalışır, yeni paket istemez. Yayım ve geçiş sırası köprüdeki YEDEK-1/2'den alınır (`bridge/src/FounderOs.Bridge/Infrastructure/SqliteBackup.cs`: aday geçici dosyada geçiş, son denetim, üzerine yazmayan yeniden adlandırma) |
| KAPSAM §4.4 JSON | Ayrı yükümlülük olarak durur (yukarıda). İç geri yükleme kanıtı için her sürüme okuyucu ister, tetikleyici ve kısıt taşımaz |
| Android otomatik yedeği | Bulut yedeğidir, kapsam dışı. Manifestte `android:allowBackup` yazılı değil; etkisi doğrulanmadı, ayrı karar konusu |

## Üretici kaynakları (`main@2b89220`)

| Olgu | Kaynak |
|---|---|
| Şema sürümü 5; adımlar 1→2 … 4→5, her biri kendi transaction'ında; tetikleyici ve dizinler `IF NOT EXISTS` ile yeniden koşabilir | `mobile/lib/data/db/app_database.dart` |
| Kalıcı dosya `driftDatabase(name: 'founder_os')`; `beforeOpen` `foreign_keys=ON` yapar ve `local` kullanıcısını ekler | `open_database.dart`, `app_database.dart` |
| `events` salt eklenir (`events_no_update`, `events_no_delete`); deney GO kapısı tetikleyicileri v4 ve v5'te | `mobile/lib/data/db/schema.drift` |
| Sürüm başına üretilmiş şemalar ve geçici dosyada geçiş testleri | `mobile/test/drift/founder_os/` (`generated/`, `migration_test.dart`) |
| Olay türleri `backup.exported`, `backup.imported`; geri yükleme yalnız boş veritabanına | `docs/flutter/KAPSAM.md` §4.1, S4 |

## Davranış

### Dosya denetimi (yedek ve geri yükleme ortak)

Denetim dosyayı salt okunur açar ve şemayı yalnız **veri olarak** okur (`sqlite_master`); denetim bitmeden o dosyada tetikleyici, görünüm ya da geçiş çalıştırılmaz. Sıra:

1. Yol: olağan dosya; sembolik bağ değil; yanında `-wal`, `-shm`, `-journal` dosyası yok; kaynak ile hedef aynı dosya değil. Biri tutmazsa ret.
2. `PRAGMA integrity_check` tek satır `ok`; `PRAGMA foreign_key_check` satırsız.
3. `user_version` 1–5.
4. **Şema kimliği:** dosyanın şema nesneleri (tür, ad, tablo, SQL metni; SQLite'ın iç nesneleri hariç) o sürümün kabul kümesindeki bir parmak iziyle tam eşleşir. Eksik nesne (örnek: `events_no_update`, deney GO tetikleyicisi), değişmiş nesne ve **fazla** nesne (yabancı tetikleyici, görünüm, tablo) rettir.

Kabul kümesi `lib/data/backup/` içinde sabit tablodur: her sürüm için, o sürüme temiz kurulumla ya da daha eski bir sürümden gerçek geçiş adımlarıyla varılan şemaların parmak izleri. Bir koruma testi bu tabloyu her koşuda üretilmiş şemalardan ve gerçek geçiş adımlarından yeniden üretir ve bayt bayt eşitliğini sınar; şema değişip tablo güncellenmezse test kırılır.

Ret, tür adı taşır (yol reddi, bozuk, yabancı anahtar, bilinmeyen sürüm, şema uyuşmuyor, okunamıyor, hedef uygun değil, yayım başarısız). Ret metni dosya yolu, kullanıcı klasörü ve satır içeriği taşımaz.

### Yedek alma

1. Hedef adı var olan bir dosya, sembolik bağ ya da kaynakla aynı dosya ise ret.
2. `VACUUM INTO` hedef dizinde bu çağrının oluşturduğu özel geçici dosyaya yazar. Son hedefe doğrudan yazılmaz.
3. Geçici dosya denetimden geçer.
4. Üzerine yazmayan atomik yayım: hedef ad bu arada oluşmuşsa ret.
5. Yayımdan sonra `backup.exported` olayı (`actor='user'`) canlı veritabanına yazılır. Olay yazılamazsa yayımlanan dosya (bu çağrının oluşturduğu) silinir ve hata döner.

Her rette yalnız bu çağrının oluşturduğu geçici dosya silinir; başka hiçbir dosya silinmez. Yedek dosyası `backup.exported` olayını içermez.

### Geri yükleme

Bütün hazırlık özel geçici kopyada yapılır; hedef en son adımda, tek yayımla değişir.

1. Kaynak, hedef dizinde bu çağrının oluşturduğu özel geçici dosyaya kopyalanır. Sonraki bütün denetimler bu kopyada yapılır; kaynak sonradan değişse de sonuç etkilenmez. Kaynağa yazılmaz, kaynak silinmez.
2. Kopya denetimden geçer (yukarıdaki dört adım).
3. Kopya uygulamanın veritabanı sınıfıyla açılır ve var olan geçiş adımlarıyla v5'e taşınır.
4. Taşınmış kopya yeniden denetlenir: bütünlük, yabancı anahtar ve v5 şema kimliği.
5. `backup.imported` olayı (`actor='user'`) kopyaya yazılır; kopya kapatılır ve yan dosyasız tek dosya olduğu doğrulanır.
6. **Hedef ön koşulu, son anda:** hedef üzerinde dışlayıcı kilit alınır (alınamıyorsa: açık bağlantı ya da yazan var, ret). Kilit altında hedefin boş olduğu doğrulanır: `ideas`, `events`, `suggestions`, `decisions`, `idea_evidence`, `hypotheses`, `experiments`, `experiment_decisions` satırsız. Hedefin yan dosyası kalmamalıdır.
7. **Yayım:** eski hedef özel yedek ada alınır, kopya hedef ada taşınır. Taşıma başarısızsa eski hedef geri konur. Başarıdan sonra eski hedef silinir.
8. Başarı yalnız 1–7 tamamlanınca döner. Herhangi bir adımdaki hata, iptal ya da kesintide: hedef ve yan dosyaları bayt bayt eskisi gibidir, geçici dosya kalmaz. Süreç 7. adımın ortasında ölürse bir sonraki çağrı özel yedek adı görür ve eski hedefi geri koyar (kurtarma); bu da testlidir.

Çağıran, geri yükleme boyunca hedefe başka bağlantı açmaz; 6. adımdaki kilit bunu denetler, varsaymaz.

Depo arayüzü `lib/domain/backup/`, gerçeklemesi `lib/data/backup/` altındadır; saat `Clock` ile gelir. Dosya işlemleri ve olay yazımı, testin belirli adımda hata verdirebildiği dar bir arayüzün ardındadır. Veritabanı dosyasının yolu parametredir; uygulamaya bağlama bu dilimde yapılmaz.

## Vakalar

Geçici dizinde gerçek dosyalar, `FixedClock`, sentetik veri. "Aynı" = bayt karşılaştırması; ret vakalarında kaynak, hedef ve varsa yan dosyalar ayrı ayrı karşılaştırılır.

| # | Vaka | Beklenen |
|---|---|---|
| Y1 | v5 dolu veritabanı (dokuz tablo, olaylar, `users` satırı) → yedek → boş hedefe geri yükleme | Geri yüklenen dokuz tablo **yedek anındaki** içerikle eşit; tek fark bir `backup.imported` olayı. Canlı kaynaktaki `backup.exported` olayı yedekte yok. `users` satırı ve sahiplik zinciri (`owner_id`) korunur; `events` UPDATE ve DELETE reddi ile deney GO tetikleyicileri çalışıyor |
| Y2 | v1, v2, v3, v4 sürümünde kurulmuş veritabanının dosyası → geri yükleme | v5'e taşınır; ortak tabloların satırları korunur; v5 şema kimliği ve `SchemaVerifier` doğrular |
| Y3 | Hedef boş değil (tek fikir; tek olay; ayrı ayrı). Hedefte açık yazma işlemi olan ikinci bağlantı | Ret (hedef uygun değil); hedef aynı |
| Y4 | Kaynak bozuk: rastgele baytlar; kırpılmış dosya; sayfası bozulmuş geçerli dosya; SQLite olmayan dosya | Ret (bozuk ya da okunamıyor); kaynak ve hedef aynı; geçici dosya yok |
| Y5 | Kaynakta yabancı anahtar ihlali (kısıt kapalıyken eklenmiş yetim satır) | Ret (yabancı anahtar) |
| Y6 | `user_version` 0, 6, 999 | Ret (bilinmeyen sürüm) |
| Y7 | Şema kimliği: v5 dosyasında `events_no_update` kaldırılmış; deney GO tetikleyicisi kaldırılmış; bir CHECK kısıtı değiştirilmiş; fazladan tetikleyici eklenmiş (çalışırsa satır yazacak biçimde); fazladan görünüm; aynı tablo adlarını taşıyan yabancı veritabanı. Ayrıca v3 dosyasında fazladan tetikleyici | Ret (şema uyuşmuyor). Eklenen tetikleyicinin **çalışmadığı** ölçülür (yazacağı satır yok); geçiş başlamaz |
| Y8 | Yol: kaynak sembolik bağ; kaynağın yanında `-wal` ya da `-journal`; kaynak = hedef; yedek hedefi var; yedek hedefi sembolik bağ; hedef dizin yazılamıyor | Ret (yol reddi ya da yayım başarısız); var olan dosyalar aynı; `backup.exported` yazılmaz |
| Y9 | Hata enjeksiyonu, geri yükleme: geçiş yarıda hata; `backup.imported` yazımı hata; yayımda taşıma hata; yayımın iki adımı arasında süreç kesilir, sonraki çağrı kurtarır | Her birinde hedef ve yan dosyaları eskisiyle aynı, geçici dosya yok, başarı dönmez |
| Y10 | Hata enjeksiyonu, yedek: denetim reddi; yayım hata; `backup.exported` yazımı hata | Hedef adda dosya kalmaz; canlı veritabanı değişmez (olay yok) |
| Y11 | Eşzamanlılık: ayrı bir bağlantı sürekli "fikir + olayı aynı transaction'da" yazarken yedek alınır | Yedek denetimden geçer ve iç tutarlıdır: yedekteki her fikrin olayı vardır, yarım transaction yoktur. Yalnız önce/sonra ekleme bu vakayı karşılamaz |
| Y12 | Kaynak, kopyalandıktan sonra değiştirilir | Sonuç kopyaya göredir; kaynak dosyaya yazılmamıştır |
| Y13 | Ret ve hata metinleri | Dosya yolu, kullanıcı klasörü ve satır içeriği yok |
| Y14 | Koruma testi: kabul kümesi tablosu | Üretilmiş şemalar ve gerçek geçiş adımlarından yeniden üretilenle bayt bayt eşit |
| P1 | Geri yüklemeden sonra normal kullanım (fikir ekleme, karar) | Çalışır; olaylar yazılır |

## Yazma kapsamı

- Yeni: `mobile/lib/domain/backup/**`, `mobile/lib/data/backup/**`, `mobile/test/data/backup/**`, `mobile/test/domain/backup/**`.
- `mobile/pubspec.yaml` ve kilit dosyası: yalnız gerekirse ve yalnız `mobile/AGENTS.md` §6'da onaylı paket (`path_provider`, `path`); neden gerektiği raporda. Başka paket gerekiyorsa uygulayıcı durur.
- Rapor dosyası.
- **Dokunulmaz:** `mobile/lib/data/db/**` (şema, geçiş), `mobile/drift_schemas/**`, üretilmiş test şemaları, `mobile/lib/presentation/**`, `mobile/lib/app/**`, `mobile/lib/l10n/**`, Android manifestleri, var olan testler, `docs/flutter/KAPSAM.md`, `bridge/**`.

## Görevler

1. Dosya denetimi, şema kimliği tablosu ve koruma testi; Y4–Y8 (kaynak tarafı), Y13, Y14 (önce test).
2. Yedek alma; Y1'in ilk yarısı, Y8 (hedef tarafı), Y10, Y11.
3. Geri yükleme ve kurtarma; Y1–Y3, Y9, Y12, P1.
4. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `flutter build apk --debug`. Test sayısı önce (2389) ve sonra yazılır.

Planla kod çelişirse (örnek: `VACUUM INTO` drift üzerinden çalışmıyor; dışlayıcı kilit ya da üzerine yazmayan yayım Dart'ta kurulamıyor; geçişten geçmiş şemaların parmak izi kararlı değil) uygulayıcı tahminle ilerlemez; raporu "takıldı" yapar ve durur.

## Kabul

- Vakaların hepsi var ve geçiyor; "aynı" her yerde bayt karşılaştırmasıyla ölçülüyor.
- Farkta yalnız izinli yollar; var olan 2389 test aynen geçiyor.
- Mimar kendi kopyasında koşar ve birbirinden bağımsız en az şu mutasyonları örnekler: (a) `integrity_check` atlanır → Y4; (b) `foreign_key_check` atlanır → Y5; (c) şema kimliği yalnız tablo adına bakar → Y7; (d) fazla nesne denetimi kalkar → Y7; (e) hedef boşluk denetimi atlanır → Y3; (f) dışlayıcı kilit atlanır → Y3'ün ikinci bağlantı vakası; (g) geçiş kopyada değil hedefte yapılır → Y9; (h) yayımda eski hedef saklanmaz → Y9 taşıma hatası; (i) yedek doğrudan hedefe yazılır → Y10; (j) sürüm üst sınırı kalkar → Y6. Her mutasyon adı yazılı vakayı kırmalıdır.
- İşletim kanıtı satırları mimar ACCEPT yorumunda. Mock ile gerçek sınırı: masaüstü test koşusundaki SQLite ve dosya sistemi; cihazdaki uygulama kökü, gerçek veri ve cihazda geri yükleme bu kabulün dışındadır.
- Denetçi aynı SHA için ACCEPT veriyor.
