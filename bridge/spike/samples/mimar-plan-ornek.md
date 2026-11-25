# Mimari

## Teknoloji
- Flutter, kurulu stable kanal; dil Dart 3. Kesin sürüm bu oturumda doğrulanmadı. İlk özellikte `flutter --version` çıktısı alınır ve `pubspec.yaml` içindeki `environment` sınırı buna göre yazılır.
- Uygulama yalnızca Android platformuyla kurulur: `flutter create --platforms=android .` (kök klasörde).
- Arayüz Material 3 ile yapılır. Metinler Türkçedir ve doğrudan kodda durur. Tek dil olduğu için yerelleştirme altyapısı kurulmaz.
- Durum yönetimi SDK'daki `ChangeNotifier` ve `ListenableBuilder` ile yapılır. Ayrıca durum yönetimi paketi eklenmez.

## Yapı
- `lib/main.dart`: Uygulamanın girişi. Burada depo ve paylaşım nesneleri kurulup ekrana verilir.
- `lib/src/model/note.dart`: Değişmez `Note` sınıfı (`id`, `text`, `createdAt`). JSON'a dönüştürme kodu da burada.
- `lib/src/data/note_store.dart`: `NoteStore` arayüzü (`load`, `save`).
- `lib/src/data/memory_note_store.dart`: Notları bellekte tutan sürüm. Testler ve ilk özellik bunu kullanır.
- `lib/src/data/file_note_store.dart`: Notları JSON dosyasında tutan sürüm. Klasörü dışarıdan alır.
- `lib/src/notes_controller.dart`: Ekle, sil, geri al ve sıralama mantığı burada. Arayüzden bağımsızdır.
- `lib/src/export/`: Düz metni üreten saf işlev ve `NoteSharer` arayüzü ile bunun gerçek sürümü.
- `lib/src/ui/notes_screen.dart`: Tek ekran: liste, boş durum yazısı, alttaki metin alanı ve "Ekle" düğmesi.
- `test/`: Klasör yapısı `lib/src/` ile aynıdır. Widget testleri `test/ui/` altında durur.

## Veri
- Notlar uygulamanın belge klasöründe (`getApplicationDocumentsDirectory`) `notes.json` dosyasında durur. Biçim: `{"version":1,"notes":[{"id":"…","text":"…","createdAt":"ISO-8601"}]}`.
- Yazma işlemi önce `notes.json.tmp` dosyasına yazar, sonra adını değiştirir. Böylece yazma yarıda kalırsa dosya bozulmaz.
- Dosya okunamazsa üzerine yazılmaz. Dosyanın adı `notes.json.bozuk` olarak değiştirilir ve uygulama boş listeyle açılır. Not metni loglara yazılmaz.
- Dışa aktarma dosyası geçici klasörde (`getTemporaryDirectory`) `notlar-YYYY-AA-GG.txt` adıyla oluşturulur ve paylaşma menüsüne verilir. Notlar en yenisi üstte sıralanır; her notun başında tarihi yazar, notlar boş satırla ayrılır.
- Kişisel veri olarak yalnızca kullanıcının yazdığı metin vardır ve yalnızca cihazda durur. Ağ kodu, analitik ve çökme raporlama yoktur.

## Bağımlılıklar
- `path_provider`: Belge klasörünün ve geçici klasörün yolunu almak için. Kapsamdaki depolama kararı bunu gerektiriyor.
- `share_plus`: Dışa aktarılan metin dosyasını Android'in paylaşma menüsüne vermek için (v1 kapsamı, 5. madde).
- `cupertino_icons`: `flutter create` bunu varsayılan olarak ekliyor ve kapsamın kabul ölçütü buna izin veriyor. Kullanılmazsa kaldırılabilir.

## Test yaklaşımı
- Birim testleri:
  - `Note` JSON gidiş-dönüşü.
  - `NotesController`: boş ve yalnız boşluktan oluşan not reddedilir; en yeni not üstte durur; silinen not geri alınınca eski yerine döner. Bu testler bellek içi depoyla çalışır.
  - Dışa aktarma metni: biçim, sıra ve hiç not yokken çıkan sonuç.
- `FileNoteStore` testleri: Gerçek dosya sistemiyle, `Directory.systemTemp.createTemp` ile açılan geçici klasörde çalışır. Kaydet ve yükle; dosya yoksa boş liste; bozuk dosya `.bozuk` adıyla saklanır ve üzerine yazılmaz.
- Widget testleri:
  - Kapsamdaki dört ölçüt (boş durum yazısı, ekleme sonrası metin alanının boşalması, boş not, sıra).
  - Silme ve "Geri al".
  - Yeniden oluşturulan ekranın aynı depodan notları yüklemesi.
  - "Dışa aktar" düğmesinin sahte `NoteSharer` nesnesine doğru metni vermesi.
- Elle denetim:
  - `flutter analyze` uyarısız biter.
  - `flutter build apk --debug` başarılı biter.
  - Ana manifestte INTERNET izni geçmez.
  - Telefon yeniden başlatıldıktan sonra notlar yerinde durur. Bu cihazda bir kez elle denenir.

## Kararlar
- Durum `ChangeNotifier` ile yönetilir: Tek ekran için yeterli ve paket gerektirmiyor.
- Depolama `NoteStore` arayüzünün arkasında durur, dosya deposu klasörü dışarıdan alır: Testler `path_provider` olmadan, gerçek dosyayla çalışabilir.
- Silme işlemi onay penceresi yerine SnackBar'daki "Geri al" ile yapılır: Kapsam ikisine de izin veriyor ve bu yol tek dokunuşla siliyor.
- Silme, her satırdaki çöp kutusu düğmesiyle yapılır, kaydırarak silme kullanılmaz: Widget testinde daha güvenilir ve erişilebilir.
- Not kimliği `createdAt` mikro saniyesinden üretilir: Ek paket (uuid) gerekmez. Tek cihazda çakışma pratikte olmaz.
- Paylaşım `NoteSharer` arayüzünün arkasında durur: `share_plus` platform kanalı kullanıyor; widget testlerinde sahte sürüm kullanılır.
- Tarih biçimi elle yazılır, `intl` paketi eklenmez: Tek bir sabit biçim yetiyor.
- `android:allowBackup="false"` ancak İlyas onaylarsa 3. özellikte ana manifeste yazılır: Kapsam bunu ürün ödünleşimi olarak İlyas'a bırakmış. Onay gelmezse varsayılan değer kalır ve bu durum ilgili özelliğin notuna yazılır.

## İtirazlar
- INTERNET denetimi yalnızca kaynak manifeste bakıyor. Eklentilerin manifestleri derleme sırasında birleştirilir; `share_plus` ya da `path_provider` izin ekliyor mu, bu oturumda doğrulanmadı. Önerim: 4. özellikten sonra release derlemesinin birleşik manifestinde de INTERNET aranması (`build/app/intermediates/` altında; tam yol doğrulanmadı).
- `flutter create`, hot reload için `android/app/src/debug/` ve `profile/` manifestlerine INTERNET izni koyar. Bu izinler yalnızca geliştirme derlemelerinde geçerlidir ve kapsamdaki denetim bunlara bakmıyor. Bilinçli olarak bırakılmalı, silinmemeli.
- Kapsam depoda README ve AGENTS.md olduğunu söylüyor. Klasörde ise yalnızca `cikti/kapsam.md` ve `cikti/arastirma.md` var. AGENTS.md okunamadı.

# Yol haritası

## Özellikler
1. Not ekleme ekranı: Alttaki alana not yazıp "Ekle"ye basınca not, listenin en üstünde görünür; hiç not yoksa "Henüz not yok" yazar.
2. Not silme ve geri alma: Bir notun çöp kutusuna basınca not silinir ve kısa süre çıkan "Geri al" ile geri gelir.
3. Notları cihazda saklama: Uygulamayı kapatıp açtığımda ya da telefonu yeniden başlattığımda notlarım yerinde durur.
4. Notları metin olarak dışa aktarma: "Dışa aktar"a basınca tüm notlarım tek bir metin dosyası olarak paylaşma menüsünde açılır.

## Sıra gerekçesi
Kapsam ilk özelliği bellekte çalışan ekleme ve listeleme ekranı olarak belirlemiş, sıra da buradan başlıyor. Silme işi yalnızca denetleyiciyi ve ekranı ilgilendiriyor. Bu yüzden kalıcılıktan önce gelir ve 3. özellik ekleme, silme ve geri almayı birlikte kalıcı hale getirir. Dışa aktarma, kalıcı notlar olmadan yedek olarak anlam taşımadığı için en sona kaldı. Yeni paketler de bu sırayla girer: `path_provider` 3. özellikte, `share_plus` 4. özellikte eklenir.