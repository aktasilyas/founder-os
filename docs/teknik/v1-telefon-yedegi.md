# V1 telefon yedeği ekranı: tasarım kaydı

## Durum: 30 Aralık 2026 (`main` `e4e58fc`)
**Bu ekran kurucu onayı bekliyor. Onay gelmeden kod yazılmaz.** Bu belgenin birleşmesi onay değildir. Onaya sunulan üç soru 8. bölümdedir.

İş: #486. Kanıt tabanı: `main` `e4e58fc0a419d4abe69c9d83406636e344c85d80`; her `dosya:satır` bu SHA'dadır. Bulgular koddan, paketlerin kilitli sürümünün kaynağından ve resmî belgelerden okundu. Test koşulmadı, **gerçek telefonda hiçbir adım denenmedi.**

Kısa adlar: `repo.dart` = `mobile/lib/data/backup/drift_backup_repository.dart`, `checker.dart` = `mobile/lib/data/backup/backup_checker.dart`, `ops.dart` = `mobile/lib/data/backup/backup_file_ops.dart`.

**Önce bilinmesi gerekenler:**
1. **Veriler bugün yalnız telefonda durmuyor olabilir.** Android'in kendi yedeği varsayılan olarak açıktır ve veritabanımızın klasörünü kapsar (2. bölüm). Ekrana yazılması kabul edilen "Veriler yalnızca bu cihazda durur" cümlesi (KAPSAM S12) bu hâliyle doğru olmaz.
2. **Yedek alma kısa iştir, geri yükleme değildir.** Yeni dosya üreten kod var; açık veritabanının yerine geçiren kod yok.
3. **Dosyanın gerçekten saklandığını uygulama bilemez.** Ekran bunu söyler, "yedeğin güvende" demez.

## 1. Biçim: SQLite kalsın
KAPSAM 4.4 tek JSON dosyası ister. Birleşmiş kod SQLite dosyası üretir (`repo.dart:45`, `:56-92`). **Öneri: SQLite.**

| Ölçüt | SQLite (var olan) | JSON |
|---|---|---|
| Durum | Yazıldı; bozuk dosya, eski sürüm, kesinti ve eşzamanlı yazım testleri var (`mobile/test/data/backup/`) | Yok; yazma, okuma, doğrulama ve sürüm geçişi baştan yazılır |
| Eski sürümden yükleme | Uygulamanın kendi geçiş adımları (`mobile/lib/data/db/app_database.dart:26-95`) | Ayrı dönüştürücü ister |
| Doğrulama | Bütünlük, yabancı anahtar, sürüm, şema parmak izi (`checker.dart:32-67`) | Her kural yeniden yazılır |
| Dışarıda okuma | SQLite açan bir araç gerekir | Metin düzenleyici yeter |

JSON'un tek üstünlüğü gözle okunmaktır; ölçülmüş bir ihtiyaç değildir. Onaydan sonra KAPSAM 4.4 ayrı işte düzeltilir.

## 2. Hazır seçenekler
| Seçenek | Güvenlik | Lisans | Kota, işletim | Çıkış maliyeti | Karar |
|---|---|---|---|---|---|
| `BackupRepository` (var olan kod) | Ağ yok; dosya şifresiz | Bizim | Sınırı telefonun boş alanı | Yok; standart SQLite dosyası | **Kullan** |
| `share_plus` 13.3.1 (bağımlılık) | Hedefi kurucu seçer; hedefin güvenliği ona aittir | BSD | Ücretsiz; dosyayı önbelleğe bir kez daha kopyalar | Düşük; tek sınıfın arkasında | **Kullan** |
| `file_picker` 13.4.1 (bağımlılık) | Yalnız seçilen dosyayı okur | MIT | Ücretsiz; seçilen dosyayı önbelleğe kopyalar | Düşük | **Kullan** |
| Android'in kendi yedeği | Google hesabına gider; Android 9+ ve ekran kilidiyle uçtan uca şifreli | Platform | 25 MB; günde en çok bir, telefon boşta ve Wi-Fi'deyken | Yok | **Yerine geçmez**; açık kalıp kalmayacağı soru 3 |

**`share_plus`.** Dosya paylaşımı `ShareParams(files: ...)` iledir ([paket belgesi](https://pub.dev/packages/share_plus)). Kaynağından okunanlar (13.3.1 ve `share_plus_platform_interface` 7.2.0):
- Dosya `cache/share_plus` altına kopyalanır ve bir sonraki paylaşıma dek orada kalır. Bu yüzden kendi kopyamız paylaşım sayfası kapanınca silinebilir.
- Android'de sonuç yalnız "bir uygulama seçildi" (`success`) ya da "seçilmedi" (`dismissed`) der. Seçilen uygulamanın dosyayı kaydettiğini söylemez.
- Yolu olan dosyada `fileNameOverrides` yok sayılır; dosya hep `founder_os.sqlite` adıyla gider. Yedekleri ayırt etmek için geri yükleme onayı dosyanın **içindeki** tarihi gösterir.

**`file_picker`.** Uzantı süzgeci, telefonun tanıdığı dosya türüne çevrilir; `sqlite` tanınmıyorsa süzgeç düşer, başka türe eşleniyorsa yedek dosyası soluk görünebilir (`android_file_picker` 2.2.1). **Öneri:** süzgeçsiz seçim (`FileType.any`); dosyayı ad değil, içerik denetimi eler. Bugünkü `pickJsonFile` yeniden kullanılmaz: 1 MB sınırı ve metin çözümü vardır (`mobile/lib/app/platform_agent_bridge.dart:17`, `:46-67`).

**`path_provider`.** Yalnız dolaylı bağımlılıktır (`mobile/pubspec.lock:640-647`, 2.1.6). Klasör yolu için doğrudan eklenmesi gerekir; onaylı paket listesindedir (`mobile/AGENTS.md` 6. bölüm), kilitli sürüm değişmez.

**Android'in kendi yedeği.** Olgular:
- Manifestte `allowBackup` ya da yedek kuralı yok (`mobile/android/app/src/main/AndroidManifest.xml:3-7`). Değer yazılmazsa `true` sayılır ([Auto Backup](https://developer.android.com/identity/data/autobackup)).
- Aynı belgeye göre `getDir()` klasörü yedeğe girer, `getCacheDir()` girmez.
- Veritabanı yol verilmeden açılır (`mobile/lib/data/db/open_database.dart:6-7`); `drift_flutter` 0.3.1 onu uygulama belgeleri klasörüne koyar, o da Android'de `getDir("flutter")`'dır (`path_provider_android` 2.3.1). **Yani veritabanı kapsamdadır.**
- Yedek, uygulama yeniden kurulunca ilk açılıştan önce kendiliğinden geri gelir. O zaman uygulama dolu açılır ve bizim geri yüklememiz (3.3) reddedilir; bu doğru davranıştır.
- Telefonda yedekleme açık mı, bugüne dek bir yedek gitti mi: **bilinmiyor**, telefondan bakılır.
- `flutter_secure_storage` belgesi bu yedeğin anahtar hatasına yol açabildiğini söyler ve kapatmayı ya da kendi kayıtlarını dışarıda bırakmayı ister ([belge](https://pub.dev/packages/flutter_secure_storage)). Köprü eşleşmesi yeniden kurulumdan sonra bozulabilir; denenmedi.

## 3. Ekran
### 3.1 Yer
"Ayarlar"da, köprü kartının ve notunun altında yeni **"Yedek"** bölümü (`mobile/lib/presentation/settings/settings_screen.dart:230-237`'den sonra). Var olan kart, düğme ve metin stilleri kullanılır; yeni renk yoktur. Geri yükleme ayrıca ilk açılış ekranında (C1) "Yedekten yükle" bağlantısı olur ve "Ayarlar"a götürür; KAPSAM C1 bunu ister.

Kartın içi, yukarıdan aşağı:
1. "Son hazırlanan yedek: 30 Aralık 14:05" ya da "Henüz yedek hazırlanmadı."
2. "Dosya şifresizdir ve bütün fikirlerini, kanıtlarını ve kararlarını içerir. Nereye gönderdiğin senin seçimin." Düğmenin **üstünde** ve hep görünür; kurucu paylaşmadan önce okur.
3. Birincil düğme: "Yedek hazırla ve paylaş".
4. İkincil düğme: "Yedekten geri yükle"; yalnız uygulama boşken etkindir (3.3).
5. Not: "Köprü eşleşmesi yedekte yoktur; yeni telefonda yeniden eşleştirirsin."

Beşinci maddenin dayanağı: adres ve belirteç güvenli depodadır (`mobile/lib/data/team/bridge_settings_store.dart:4-36`), şemada onlara ait tablo ya da sütun yoktur (`mobile/lib/data/db/schema.drift`).

### 3.2 Yedek alma
| Hâl | Ne görünür |
|---|---|
| Bekleme | Düğme pasif, "Yedek hazırlanıyor…". İptal yoktur; anlık görüntü yarıda kesilmez |
| Ekrandan çıkıldı | Hazırlık biter, paylaşım sayfası açılmaz, kopya silinir |
| Uygulama seçildi | "Dosya seçtiğin uygulamaya verildi. Kaydedildiğini oradan kontrol et." |
| Vazgeçildi | "Paylaşılmadı; dosya senden başka yere gitmedi. Yeniden deneyebilirsin." |
| Sonuç bilinmiyor (`unavailable`) | "Paylaşım sonucu alınamadı. Dosyanın ulaştığını kontrol et." |
| Paylaşım sayfası açılamadı | "Paylaşım açılamadı. Yeniden dene." |
| Yedek hatası | 5. bölümdeki cümle |

**"Son yedek" tarihi.** `backup.exported` olayının en yenisinden okunur; yeni tablo gerekmez. Olay paylaşımdan **önce** yazılır (`repo.dart:83-91`) ve silinemez (`schema.drift:72-80`). Vazgeçilen paylaşımda da tarih ilerler. Bu yüzden etiket "Son yedek" değil **"Son hazırlanan yedek"**tir. Paylaşımı ayrıca kaydeden yeni bir olay önerilmez: "uygulama seçildi" bilgisi de saklandığını kanıtlamaz. Olay anlık görüntüden sonra yazıldığı için geri yüklenen veride o yedeğin kendisi görünmez.

### 3.3 Geri yükleme
**"Boş" tanımı.** `ideas`, `decisions`, `suggestions`, `idea_evidence`, `hypotheses`, `experiments` ve `experiment_decisions` boştur; `events` içinde yalnız `backup.*` olayları vardır. `users` sayılmaz: her açılışta tek satır eklenir (`app_database.dart:96-102`).

**Dolu veritabanında** düğme pasiftir ve altında şu yazar: "Bu telefonda kayıt var. Yedek yalnız boş uygulamaya yüklenir; kayıtların olduğu gibi duruyor." "Her şeyi sil ve yükle" seçeneği yoktur (S4, KAPSAM 4.4'teki eski izni kaldırır).

**Akış:** dosya seç → denetle ("Yedek denetleniyor…") → onay sayfası → yerine geç ("Yedek yükleniyor…") → uygulama yeni veriyle açılır, "Yedek yüklendi." Seçimden ya da onaydan vazgeçilirse hiçbir şey değişmez.

**Onay sayfası** (`docs/flutter/TASARIM.md:150` kalıbı: ret tonu). Bugünkü sayfa gerekçe ister (`mobile/lib/presentation/common/rule_sheet.dart:73-107`); burada gerekçe sorulmaz, küçük bir sayfa yazılır. Başlık: "Bu yedek yüklensin mi?" Gövde: "14 fikir · son kayıt 12 Aralık 2026. Uygulama şu an boş; yedekteki kayıtlar gelecek." Düğmeler: "Vazgeç", "Yedeği yükle".

Sayı ve tarih denetlenmiş kopyadan okunur; `backup.imported` olayı tarihe katılmaz. Yedekte fikir yoksa gövde "Bu yedekte fikir yok." der.

## 4. Yerine geçme ve canlı verinin korunması
`restoreToNewFile` yalnız yeni dosya üretir; canlı veritabanına dokunmaz (`repo.dart:95-141`). Eksik parça şudur:

| Adım | İş | Burada kesilirse duran veri |
|---|---|---|
| 1 | Dosya seçilir, önbelleğe kopyalanır | Canlı veritabanı (boş) |
| 2 | Özel klasörde kopya, denetim, sürüm geçişi, yeniden denetim | Canlı; yarım kopya kullanılmaz |
| 3 | Kurucu onaylar | Canlı; hazır kopya bekler |
| 4 | Ekranlar kapanır, yalnız "Yedek yükleniyor…" kalır; yeni yazma başlamaz | Canlı |
| 5 | "Boş mu" yeniden denetlenir, veritabanı kapatılır | Canlı |
| 6 | Canlı dosyanın yanında `-journal`, `-wal`, `-shm` olmadığı denetlenir; varsa durulur, canlı yeniden açılır | Canlı |
| 7 | Hazır dosya tek yeniden adlandırmayla canlı adın üzerine geçer | Ya canlı ya yeni; ikisi de bütün dosya |
| 8 | Uygulama kökü yeniden kurulur, veritabanı açılır | Yeni |

- **Neden 6:** eski günlük dosyası yeni veritabanının yanında kalırsa SQLite onu yeni dosyaya uygulamaya kalkabilir.
- **Neden 7 tek adım:** Dart, Linux tabanlı sistemlerde `renameat` çağırır ([SDK kaynağı](https://github.com/dart-lang/sdk/blob/main/runtime/bin/file_linux.cc)). Dart belgesi ise var olan hedefin "önce silindiğini" yazar ([`File.rename`](https://github.com/dart-lang/sdk/blob/main/sdk/lib/io/file.dart)); Android'deki davranış dilim 2'de telefonda sınanır. Araya boşluk girse bile kaybedilen dosya boş veritabanıdır ve kaynak yedek kurucudadır.
- **Klasör:** hazır kopya, canlı dosyayla aynı dosya sisteminde, uygulama belgelerinin altında `geri_yukleme/` içindedir. Önbellek olmaz: sistem yer açmak için silebilir ([`getCacheDir`](https://developer.android.com/reference/android/content/Context)).
- Pil bitmesi gibi ani kapanmada yeniden adlandırmanın diske inişi ölçülmedi; o durumda da adım 7'nin iki sonucundan biri beklenir.

**Dört kötü hâl:**

| Hâl | Canlı veriyi ne korur |
|---|---|
| Bozuk dosya | Denetim kopyada yapılır ve adım 2'de reddeder (`checker.dart:32-45`). Canlı dosya açılmaz, adım 4'e geçilmez |
| Daha yeni sürümün dosyası | Sürüm 1–5 dışındaysa geçişten önce ret (`checker.dart:11-12`, `:47-53`). Canlıya dokunulmaz |
| Dolu veritabanı | Düğme pasif; ayrıca adım 5'te ekrandan bağımsız ikinci denetim. Dolu çıkarsa durulur, canlı yeniden açılır |
| Yarıda kesilme | Adım 1–6'da canlı dosya yerindedir; adım 7 tek işlemdir. Açılış hep canlı ada bakar, yarım klasöre hiç bakmaz |

## 5. Hata metinleri
Hiçbir metin dosya yolu, klasör ya da kayıt içeriği taşımaz; hata türü de taşımaz (`mobile/lib/domain/backup/backup_repository.dart:4-15`). Geri yükleme hatalarının hepsine "Telefondaki kayıtlar değişmedi." eklenir.

| `BackupFailure` | Yedek alırken | Geri yüklerken |
|---|---|---|
| `pathRejected` | "Yedek klasörü kullanılamıyor. Uygulamayı kapatıp aç ve yeniden dene." | "Bu dosya kullanılamıyor. Dosyayı telefona indirip yeniden seç." |
| `corrupt` | "Kayıtlarda bozukluk bulundu, yedek hazırlanmadı. Uygulamayı silme; eski yedeğini sakla ve bunu bildir." | "Yedek dosyası bozuk. Başka bir yedek seç." |
| `foreignKey` | "Kayıtlar arasında kopuk bağ bulundu, yedek hazırlanmadı. Uygulamayı silme ve bunu bildir." | "Yedekteki kayıtlar birbirini tutmuyor. Başka bir yedek seç." |
| `unknownVersion` | "Yedeğin sürümü tanınmadı. Uygulamayı güncelle ve yeniden dene." | "Bu dosyanın sürümü tanınmıyor. Yedek daha yeni bir uygulamadansa önce uygulamayı güncelle; değilse başka dosya seç." |
| `schemaMismatch` | "Yedek beklenen yapıda değil, paylaşılmadı. Uygulamayı silme ve bunu bildir." | "Bu dosya bir Founder OS yedeği değil ya da değiştirilmiş. Başka dosya seç." |
| `unreadable` | "Hazırlanan yedek okunamadı. Yeniden dene." | "Dosya okunamadı ya da bir yedek değil. Yeniden indirip seç." |
| `publishFailed` | "Yedek yazılamadı. Telefonda yer aç ve yeniden dene." | "Yedek hazırlanamadı. Telefonda yer aç ve yeniden dene." |
| `eventWriteFailed` | "Yedek hazırlandı ama kaydı yazılamadı, bu yüzden paylaşılmadı. Yeniden dene." | "Yükleme kaydı yazılamadı. Yeniden dene." |

Türe girmeyen hata var olan kalıpla gösterilir: "Bir şey ters gitti (kod)" ve yenileme (`mobile/lib/presentation/common/load_failure.dart`).

## 6. Artan dosyalar
Her yedek ve her geri yükleme yeni bir `yedek_…` klasörü açar (`ops.dart:30-37`), hiçbiri silinmez (`repo.dart:32-34`). Her kopya veritabanı kadar yer tutar ve bütün fikirleri şifresiz taşır; on yedek on kopyadır. Gerçek boyut ölçülmedi.

**Öneri: silinsin.** Zaman: işlem bitince, yeni işlemden önce ve uygulama açılışında. Sınır:
- Yalnız iki kök: önbellekte `yedek/`, uygulama belgelerinde `geri_yukleme/`. Kökün kendisi silinmez.
- Yalnız kökün doğrudan altında, adı `yedek_` ile başlayan gerçek klasör; sembolik bağ izlenmez ve silinmez.
- Klasörün içinde yalnız `founder_os.sqlite`, onun `-wal`, `-shm`, `-journal` dosyaları ve `TAMAM` olabilir. Başka tek bir ad varsa klasöre hiç dokunulmaz. Özyinelemeli silme kullanılmaz; dosyalar tek tek, sonra boş klasör silinir.
- Canlı veritabanı iki kökün de dışındadır. Silme hatası yedeği başarısız saymaz.
- Seçilen dosyanın kopyası (`cache/file_picker`) paketin kendi temizliğiyle silinir. `cache/share_plus` silinmez: alıcı uygulama hâlâ okuyor olabilir. Orada bir sonraki paylaşıma dek **tek kopya kalır**; uygulamaya özeldir, Android'in yedeğine girmez.

Silme ve taşıma kodu `mobile/lib/data/backup/` altına **yazılamaz**: Y15 testi orada `delete` ve `rename` bulursa kırılır (`mobile/test/data/backup/backup_file_ops_test.dart:132-153`). Test gevşetilmez; kod `mobile/lib/data/db/` altına konur.

## 7. Dilimler
Boyut sınırı 400 ürün satırıdır (`.github/kapi/ayar.json` `boyut`). Üretilen metin dosyaları (`mobile/lib/l10n/app_localizations*.dart`) istisna listesinde değildir ve sayılır: bugün metin başına ortalama 14 satır (688 metin). Satır sayıları tahmindir; sığmayan dilim yazılı noktadan bölünür. Dilimlerin üçü de **R2**'dir (`mobile/lib/data/**`, `bootstrap.dart`, `pubspec.*`; `.github/kapi/yollar.yml`): birleşmeleri kurucu onayı ister.

### Dilim 1: yedek alma (tek başına kullanılır)
- **1a, ~230 satır:** `mobile/pubspec.yaml`, `mobile/pubspec.lock` (`path_provider`); `mobile/lib/domain/backup/backup_repository.dart` (son hazırlanan tarih okuması), `mobile/lib/data/backup/drift_backup_repository.dart`; yeni `mobile/lib/domain/backup/backup_files.dart` (paylaşım sözleşmesi), `mobile/lib/app/platform_backup_files.dart`, `mobile/lib/data/db/backup_work_cleaner.dart`; `mobile/lib/app/bootstrap.dart`.
- **1b, ~390 satır:** yeni `mobile/lib/presentation/backup/backup_providers.dart`, `backup_card.dart`, `backup_text.dart` (aynı klasör); `mobile/lib/presentation/settings/settings_screen.dart`; `mobile/lib/l10n/app_tr.arb` ve üretilen iki dosya. Sınırı aşarsa metinler ve `backup_text.dart` ayrı PR olur.
- **Kabul:** düğmeyle dosya üretilir ve paylaşım sayfası açılır; uyarı düğmeden önce görünür; 3.2'deki her hâlin metni vardır; işlemden sonra çalışma klasörü kalmaz.
- **Test:** depo testi (tarih), temizlik testi (gerçek geçici dizin), kart widget testi, sekiz hata metni. **Negatif test:** yabancı adlı dosya içeren klasör, sembolik bağ ve kök dışı klasör silinmez; vazgeçince "verildi" yazmaz; hata metninde yol ayracı yoktur; çift dokunuş iki yedek üretmez.
- "Ayarlar" altın görselleri (`mobile/test/goldens/D9*.png`) değişebilir; bu da R2'dir ve iş gövdesinde açıkça istenmelidir.

### Dilim 2: yerine geçme (ekransız)
- **~280 satır:** yeni `mobile/lib/data/db/live_database_swap.dart` (4. bölüm adım 5–7), `mobile/lib/app/app_root.dart` (kökü yeniden kurma); `mobile/lib/data/db/open_database.dart` (canlı yol tek yerden), `mobile/lib/app/bootstrap.dart`, `mobile/lib/main.dart`.
- **Kabul:** boş canlı veritabanı hazır dosyayla değişir; bütün tabloların satırları yedekle aynıdır, fazla olan yalnız `backup.imported` olayıdır; canlı dosyanın yolu ve adı değişmez.
- **Test:** gerçek dosyayla uçtan uca; her adımdan sonra kesinti (`BackupStep` testlerinin kalıbı). **Negatif test:** dolu canlı, kapanışta kalan `-journal` ve hazır dosyanın yokluğu; üçünde de canlı dosyanın baytları aynı kalır ve uygulama onunla açılır.

### Dilim 3: geri yükleme ekranı
- **~390 satır:** yeni `mobile/lib/presentation/backup/restore_flow.dart`, `restore_confirm_sheet.dart` (aynı klasör); `backup_card.dart`, `backup_providers.dart`, `backup_text.dart`; `mobile/lib/domain/backup/backup_files.dart`, `mobile/lib/app/platform_backup_files.dart` (dosya seçme), `mobile/lib/data/db/live_database_swap.dart` (yedeğin özeti), `mobile/lib/presentation/ideas/ideas_screen.dart` (C1 bağlantısı), `mobile/lib/l10n/` üç dosya. Bölme noktası: C1 bağlantısı ayrı PR.
- Soru 3'ün yanıtı A ise: `mobile/android/app/src/main/AndroidManifest.xml` ve yeni `mobile/android/app/src/main/res/xml/data_extraction_rules.xml`, ayrı küçük PR (R2, ~20 satır); ancak dilim 1 gerçek telefonda denendikten sonra.
- **Kabul:** boş uygulamada seç, denetle, onayla, aç akışı biter; onay sayfası fikir sayısını ve son kayıt tarihini gösterir.
- **Test:** akışın widget testi; dilim 1'in ürettiği dosyayla uçtan uca test. **Negatif test:** 4. bölümdeki dört kötü hâl; seçimden ve onaydan vazgeçme; dolu uygulamada düğme pasif.
- `C1.png` altın görseli değişir (R2, gövdede istenir).

Telefon provası her dilimden sonra kurucuyla yapılır: gerçek paylaşım hedefi, uygulamayı silip yeniden kurma, geri yükleme. Silmeden önce yedeğin telefon dışında durduğu doğrulanır.

## 8. Kurucuya sorular
1. **Ekranı bu hâliyle onaylıyor musun?** Yedek "Ayarlar"da, tek düğmeyle hazırlanıp paylaşılır; geri yükleme yalnız boş uygulamada açıktır. **Öneri: evet.**
2. **Yedek dosyası şifresiz kalsın mı?** Ekran paylaşmadan önce uyarır. Parola eklemek yeni kod ve büyük olasılıkla yeni paket ister; parola unutulursa yedek açılmaz. **Öneri: V1'de şifresiz kalsın;** dosyayı yalnız kendi hesabına ya da bilgisayarına gönder.
3. **Android'in Google hesabına aldığı yedek ne olsun?**
   - **A:** Kapatılsın. "Veriler yalnızca bu cihazda durur" cümlesi bulut için doğru olur. Bazı telefonlarda telefondan telefona aktarım yine çalışır ([Android 12](https://developer.android.com/about/versions/12/backup-restore)). Bedeli: elle yedek almayı unutursan yedeğin olmaz.
   - **B:** Açık kalsın, cümle düzeltilsin: "Veriler bu cihazda durur; telefonunda yedekleme açıksa bir kopyası Google hesabına gider."
   - **Öneri: A, ama hemen değil.** Bugün telefonun dışındaki tek kopya bu olabilir. Önce dilim 1 gerçek telefonda denensin, sonra kapatılsın. O güne dek S12 cümlesi ekrana yazılmaz.

## Doğrulanamayanlar
- SQLite'ın `VACUUM` ve günlük dosyası belgeleri (`sqlite.org`) ile Dart API sitesi bu oturumdan açılamadı. `VACUUM INTO` davranışı birleşmiş kod ve testlerden, `rename` SDK kaynağından okundu; 4. bölümdeki günlük dosyası riski genel bilgidir, belgeden doğrulanamadı.
- Telefonun `sqlite` uzantısını hangi türe eşlediği, paylaşım hedeflerinin bu dosyayı kabul edip etmediği ve Android yedeğinin bu telefonda çalışıp çalışmadığı.
- Android yedeği kapatılınca Google'daki eski kopyanın ne zaman silindiği.
