# Görev: Not ekleme ekranı

## Amaç
Kullanıcı uygulamayı açınca tek bir ekran görür. Alttaki alana not yazıp "Ekle"ye basınca not listenin en üstünde çıkar, metin alanı boşalır. Hiç not yoksa ekranda "Henüz not yok" yazar. Notlar bu işte yalnızca bellekte durur.

## Kabul ölçütleri
1. Proje kökünde `flutter analyze` hiç uyarı ya da hata vermeden biter.
2. `flutter test` başarılı biter ve `test/ui/notes_screen_test.dart` içinde en az şu widget testleri bulunur:
   - Uygulama açılınca "Henüz not yok" görünür.
   - "Süt al" yazılıp "Ekle"ye basılınca metin listede görünür ve metin alanı boşalır.
   - Boş ya da yalnız boşluktan oluşan metinle "Ekle"ye basılınca liste değişmez ve "Henüz not yok" görünmeye devam eder.
   - İki not eklenince son eklenen not listede ilk sıradadır.
3. `test/notes_controller_test.dart` içindeki birim testleri `NotesController` için şunları doğrular: boş ve yalnız boşluktan oluşan not reddedilir, en yeni not listenin başındadır, aynı anda eklenen iki notun `id` değerleri farklıdır.
4. `test/proje_test.dart` içindeki bir test `android/app/src/main/AndroidManifest.xml` dosyasını okur ve içinde `android.permission.INTERNET` geçmediğini doğrular.
5. `test/proje_test.dart` içindeki bir test `pubspec.yaml` dosyasını okur. `dependencies` altında yalnızca `flutter` ve `cupertino_icons` olduğunu, `dev_dependencies` altında da yalnızca `flutter_test` ve `flutter_lints` olduğunu doğrular.
6. `flutter build apk --debug` başarıyla biter.

## Dokunulacak yerler
- `*`

## Yeni bağımlılık
Yok

## Notlar
- Depoda şu an yalnızca `cikti/` var. İskelet kökte şu komutla kurulur: `flutter create --platforms=android --project-name notlar .` Klasörün adı (`m2`) paket adı olarak kullanılmasın diye `--project-name` verilir. `cikti/` klasörüne dokunulmaz.
- `flutter create` sayaç örneğini ve `test/widget_test.dart` dosyasını üretir. Bunlar silinir ya da bu işin koduyla değiştirilir; sayaç testi kalırsa `flutter test` başarısız olur.
- Önce `flutter --version` çalıştırılır. `pubspec.yaml` içindeki `environment` sınırı bu çıktıya göre yazılır (mimari, "Teknoloji").
- Yapı `cikti/mimari.md` "Yapı" bölümüne uyar. Bu işte yalnız şu dosyalar yazılır:
  - `lib/main.dart`
  - `lib/src/model/note.dart`: değişmez `Note` sınıfı (`id`, `text`, `createdAt`)
  - `lib/src/data/note_store.dart`
  - `lib/src/data/memory_note_store.dart`
  - `lib/src/notes_controller.dart`
  - `lib/src/ui/notes_screen.dart`
  
  `file_note_store.dart` ve `export/` bu işte yazılmaz.
- Durum `ChangeNotifier` ve `ListenableBuilder` ile yönetilir, durum paketi eklenmez. Arayüz Material 3 ile yapılır. Metinler Türkçedir ve doğrudan kodda durur: "Henüz not yok", "Ekle".
- Not kimliği `createdAt` değerinin mikrosaniyesinden üretilir (mimari kararı). Testte iki not aynı mikrosaniyede eklenebilir. Bu yüzden denetleyici saati dışarıdan alır (ör. `DateTime Function() now`, varsayılanı `DateTime.now`). Kimlik zaten kullanılıyorsa denetleyici bir artırarak benzersiz bir kimlik üretir.
- Kabul ölçütleri 4 ve 5'teki dosya denetimleri testle yapılır; geliştirici `Select-String` gibi başka komut çalıştıramaz. `flutter test` proje kökünde çalıştığı için dosyalar `File('android/app/src/main/AndroidManifest.xml')` gibi göreli yolla okunabilir.
- `flutter create`, `android/app/src/debug/` ve `android/app/src/profile/` manifestlerine INTERNET izni koyar. Bu izinler bilerek bırakılır, silinmez; denetim yalnız ana manifeste bakar (mimari, "İtirazlar").
- Not metni `print`/`debugPrint` ile loglara yazılmaz (kapsam, KVKK önlemleri).
- `android:allowBackup` bu işte değiştirilmez. Bu karar 3. özelliğe ve İlyas'ın onayına bağlı.
- Önceki inceleme ve `cikti/kararlar.md` yok.

## Kararlar
- Proje adı `notlar` olur: Klasör adı geçerli ve anlamlı bir paket adı vermiyor.
- `flutter create` ile gelen varsayılan `com.example` kuruluş adı bu işte bırakılır: Yayın kapsam dışı. Uygulama kimliği yayın kararıyla birlikte ele alınır.
- `Note` sınıfının JSON dönüşümü 3. özelliğe kalır: Bu iş kalıcılık içermiyor ve işi dar tutmak gerekiyor.
- `NotesController` saati dışarıdan alır: Böylece sıra ve kimlik testleri belirli sonuç verir, kimlik çakışması da test edilebilir.
- Denetleyici bu işte de `NoteStore` arayüzü üzerinden `MemoryNoteStore` kullanır: Mimari ilk özelliğin bellek içi depoyu kullanmasını öngörüyor. 3. özellikte yalnız depo değişir.

## İtirazlar
- Kapsamdaki INTERNET denetimi `Select-String` komutuyla tanımlanmış. Rol kuralları gereği bu iş, aynı denetimi testle yapacak şekilde yazıldı. Sonuç aynı ama yöntem farklı; bilgin olsun.
- Kapsam, depoda README ve AGENTS.md olduğunu söylüyor. Klasörde ikisi de yok (mimari de bunu not etmiş). `flutter create` bir README üretir. AGENTS.md'de bu işi bağlayan bir kural varsa okunamadı.