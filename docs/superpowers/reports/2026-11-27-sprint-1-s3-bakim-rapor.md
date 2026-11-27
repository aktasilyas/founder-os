# SPRINT-1 / S3 uygulama raporu

## Durum

Bitti — İlyas'ın kabulünü bekliyor. #31, `is/31-s3-bakim`, taslak PR #34. Uygulayan: Claude Code (27 Kasım 23:10'da Codex'ten devralındı; issue gövdesindeki Sahiplik tablosu). Bir açık madde var: birleştirmeden sonraki ilk `dotnet test` koşusunda iki test düştü, yeniden üretilemedi ("Sorunlar").

## Kaldığı yer

Dört görev bitti. Son kod commit'i `9c9f563` (Görev 3), birleştirme commit'i `967bc73` (Görev 4). Sıradaki görev yok; mimarın incelemesi bekleniyor. Yarım kalan iş yok. Taban `4a755f8`; dal `origin/main`'i (`ba62e25`) içeriyor.

## Görev kayıtları

- **Görev 1 (#8 madde 6), `08b6ee7`:** iki raporda dört satır. `2026-11-25-k3-mobil-kumanda-rapor.md` satır 74 ve 128'de tailnet adresi `<gizlendi>`, satır 126'da kullanıcı klasörü yolu `<kullanıcı klasörü>` oldu; `2026-11-25-m2-mobil-arastirma-dosyasi-rapor.md` satır 192'de kullanıcı klasörü yolu `<kullanıcı klasörü>` oldu. Yedek dosya adları ve SHA-1 değerleri yerinde. Denetim: planın iki `git grep` komutu önce eşleşme verdi (adres 2 satır; yol 1 + 1 satır), sonra ikisi de boş çıktı ve çıkış kodu 1; `git diff --stat` iki dosya, 4 ekleme ve 4 silme; `git diff --check` temiz.
- **Görev 2 (#8 madde 3), `a539140`:** madde 3 bugünkü kodda kapalı, kanıt: testler. Üretim koduna dokunulmadı (`ProjectEndpoints.cs` farkı boş). `ProjectEndpointsTests.cs`'e üç test eklendi (dört test durumu): iskelet commit'inde sahte `IGitClient` (`FakeGitClient.CommitError`) `ProtectedPathStagedException` ve `ProcessContainmentException` atar; yanıt `500`, `error` alanı "Proje klasörü kurulamadı: <asıl ileti>. " ile başlar ve "Proje klasörü yarım kaldı ve yerinde bırakıldı: <klasör adı>. …" ile biter; tam yol sızmaz, kayıt oluşmaz (`GET` 404, liste boş), klasör silinmez. Üçüncü test (iki tür için): hatadan sonra depoda iş yok, sıradaki iş yok; sonraki projenin ilk işi işçinin aldığı ilk ve tek iştir.
  - Testler kırmızı olabiliyor (commit edilmeyen iki geçici değişiklikle denendi, ikisi de geri alındı): `catch (ScaffoldIncompleteException)` yalnız `GitException` iç hatasını yakalayınca iki ileti testi kırmızı; hata yolunda kayıt ve kuyruk yazılınca beş testin beşi kırmızı.
  - Denetim (`bridge/` içinde): `dotnet format --verify-no-changes` çıkış 0; `dotnet build -warnaserror` 0 uyarı, 0 hata; `dotnet test` 826/826 geçti (taban 822 + 4 yeni durum), 1 dk 49 sn.
- **Görev 3 (A38 madde 5 ve 6), `9c9f563`:** dört dosya: `projects_screen.dart`, `doc_summary.dart`, `doc_summary_test.dart`, yeni `projects_screen_refresh_test.dart`.
  - Madde 5: Projeler ekranı durumlu oldu (`ConsumerStatefulWidget`). Görünürlük D1 ile aynı ölçüttür: sekme seçili ve üstünde opak sayfa yok (`TickerMode`), uygulama önde (`AppLifecycleListener`). Görünürken `projectsRefreshInterval` (15 sn) zamanlayıcısı listeyi yeniden okur; ekrana dönüşte (sekme, proje ekranından geri, uygulamanın öne gelmesi) hemen okur; gizlenince ve ekran kapanınca zamanlayıcı iptal olur. İlk açılışta tek okuma (listeyi `build` okur). Sağlayıcı tanımları (`team_providers.dart`) değişmedi.
  - Madde 6: özet satırında ters tırnak (`` `kod` `` → `kod`, içi olduğu gibi kalır), bağlantı (`[metin](adres)` → `metin`), kalın ve kelime sınırındaki eğik işaretleri atılır. `snake_case_ad`, `2*3`, `2 * 3 * 4` değişmez. Kırpma temizlenmiş metne uygulanır (80 karakter kuralı aynı). Çitli kod bloğunun içindeki satırlar ve `|` ile başlayan tablo satırları eski kuralla kalır.
  - Önce kırmızı: yeni `doc_summary` testlerinden 13'ü eski kodla düştü (ham işaretler); çift ters tırnak ve görsel durumları kod yazıldıktan sonra eklendi, kırmızıları görülmedi. Yenileme testlerinden 7'si eski ekranla düştü (15 sn sonra çağrı sayısı 1 kaldı, dönüşte okuma yok). "Ekran kapanınca çağrı durur" eski kodda da geçiyordu; yeni zamanlayıcının sızmadığını denetler.
  - Denetim (`mobile/` içinde): `dart format --set-exit-if-changed lib test` çıkış 0; `flutter analyze` "No issues found"; `flutter test` 912/912 geçti (taban 877 + 35 yeni: 8 yenileme, 27 özet). Golden değişmedi; görüntü yeniden üretilmedi. `mobile/AGENTS.md` katman denetimleri (domain içe aktarmaları, `/data/`, `Duration(milliseconds`, `DateTime.now()`) boş.
  - 401 koruması da kırmızı olabiliyor: `_poll` içindeki koşul geçici olarak etkisiz bırakılınca iki "zamanlayıcı istek atmaz" testi düştü (çağrı sayısı 13'ten 17'ye çıktı); değişiklik geri alındı, commit edilmedi.
- **Görev 4 (teslim), `967bc73`:** `origin/main` (`ba62e25`) dalda yoktu; merge commit ile alındı, çakışma olmadı (`main`'den gelen dosyaların hiçbiri `bridge/` ya da `mobile/` içinde değil). Golden yeniden üretilmedi (değişen yok). Dal `origin/main`'i içeriyor; PR #34 çakışmasız.
  - Denetimler birleştirmeden sonra yeniden koşuldu. `mobile/`: biçim çıkış 0, analiz sıfır bulgu, `flutter test` 912/912. `bridge/`: `dotnet format --verify-no-changes` çıkış 0, `dotnet build -warnaserror` 0 uyarı ve 0 hata, `dotnet test` birleştirmeden sonraki dört koşunun üçünde 826/826, birinde 824/826 ("Sorunlar"daki açık madde).
  - Görev 1'in iki `git grep` komutu birleştirilmiş dalda da boş (çıkış kodu 1).
  - `git diff --stat origin/main...HEAD` (8 dosya, hepsi izinli listede):

    ```
     .../Api/ProjectEndpointsTests.cs                   |  78 ++++++++
     .../reports/2026-11-25-k3-mobil-kumanda-rapor.md   |   6 +-
     .../2026-11-25-m2-mobil-arastirma-dosyasi-rapor.md |   2 +-
     .../reports/2026-11-27-sprint-1-s3-bakim-rapor.md  |  (bu rapor)
     mobile/lib/domain/team/doc_summary.dart            |  49 ++++-
     mobile/lib/presentation/team/projects_screen.dart  | 115 ++++++++++--
     mobile/test/domain/team/doc_summary_test.dart      |  88 +++++++++
     .../team/projects_screen_refresh_test.dart         | 200 +++++++++++++++++++++
    ```

## Plandan sapmalar

- Görev 3'te plan metninin yorumlandığı yerler (mimar itiraz ederse düzeltme turuyla değişir):
  - "(`**`, `__`, `*`, `_` yalnız kelime sınırında)": kelime sınırı kuralı tek `*` ve `_` için uygulandı; `**` ve `__` eski kuralla (her yerde) atılmaya devam ediyor. Neden: mevcut davranış ve testleri buna dayanıyor; satıra bölünmüş, eşi olmayan kalın işareti de ham kalmıyor.
  - "Kod bloğu ve tablo satırları mevcut kuralla kalır": bu satırlara yeni temizlik uygulanmadı; tablo satırındaki ters tırnak ham kalır (testle sabitlendi).
  - Planın saymadığı, izinli dosyalar içinde kalan ekler: uygulama arka plandayken zamanlayıcı durur (D1 ile aynı); 401 ve ayarsız köprüde zamanlayıcı istek atmaz, sekmeye dönüş yeniden dener (D1 ile aynı); kendiliğinden yenileme yalnız listeyi okur, aktif proje sınırını (`/api/health`) okumaz; görsel (`![metin](adres)` → `metin`) ve çift ters tırnaklı kod da temizlenir.
- Görev 3'te `flutter build apk --debug` koşulmadı: planın 4. adımı üç denetim sayıyor (biçim, analiz, test); `mobile/AGENTS.md` §1 dördüncü olarak derlemeyi de sayar.
- Planın başındaki "Uygulayan: Codex" satırı ve Global Constraints'in son maddesi (Codex'in onay komutları) uygulanmadı: issue gövdesindeki Sahiplik tablosu bunları geçersiz sayıyor. Planın geri kalanı aynen uygulanıyor.
- Codex klonundaki commit edilmemiş dört satır kullanılmadı; redaksiyon bu worktree'de baştan yapıldı.
- Kök `AGENTS.md`'deki `npm run typecheck && npm test` denetimi koşulmadı: plan `src/`'ye dokunmuyor, görev denetimleri planın kendi satırları (mimarın #31'deki 7227099827 ve 7227182046 yorumları; `AGENTS.md` düzeltmesi PR #35 ile `main`'de).

## Sorunlar

- Çözülen: önceki uygulayan (Codex) Görev 1'de `npm ci` sırasında `better-sqlite3@13.2.0` derlemesinde `missing any VC++ toolset` hatasıyla durmuştu (`943c918`). Hata plan dışı bir denetimden geliyordu; npm denetimi bu planın dışında bırakıldı, ortamda bir şey kurulmadı.
- Açık: birleştirmeden sonraki ilk `dotnet test` koşusu `Başarısız: 2, Başarılı: 824, Toplam: 826` verdi (3 dk 29 sn; aynı anda `mobile/` içinde `flutter test` koşuyordu). Çıktı son iki satıra kırpıldığı için düşen iki testin adı ve hata metni yakalanmadı. Aynı commit'te (`967bc73`) üç koşu daha yapıldı, üçü de 826/826: biri tek başına (2 dk 57 sn), ikisi yine `flutter test` ile aynı anda ve tam günlükle (4 dk ve 3 dk 6 sn). Birleştirmeden önceki koşu da 826/826 idi (1 dk 49 sn). Düşüş yeniden üretilemedi; hangi testler olduğu ve bu dalın eklediği dört test durumundan biri olup olmadığı bilinmiyor. `main`'den gelen değişiklik `bridge/` içine dokunmuyor. Aynı makinede S1 oturumu (#30) da açıktı; o sırada yük oluşturup oluşturmadığı bilinmiyor.

## Ertelenen bulgular

- Riverpod'un kendiliğinden yeniden denemesi açık (`flutter_riverpod` 3.5.0; `ProviderScope`'ta `retry` verilmemiş). Başarısız bir `projectsProvider` okuması ~38 sn içinde 10 kez yeniden denenir: yenileme testlerinde tek başarısız açılış 11 `listProjects` çağrısı üretti, 401 ve ayarsız köprü dahil. Bu davranış bu plandan önce de vardı. Yeni 15 sn yoklaması köprüye ulaşılamıyorken her tikte bu diziyi yeniden başlatabilir. Kapatılacaksa yeri `team_providers.dart` ya da `bootstrap.dart` (bu planın izinli listesi dışında).
- `mobile/test/goldens/failures/` altında dört `D1-320dp_*` görüntüsü repoda izleniyor (eski bir golden hatasının çıktısı gibi duruyor). Dokunulmadı.
- Özet temizliğinde `**` ve `__` her yerde atıldığı için ters tırnak dışındaki `lib/**/y.dart` `lib//y.dart` olur (eski kural, değişmedi).
- Eğik işaret bir kodu ya da bağlantıyı sarıyorsa (`*bkz. `kod`*`) işaret ham kalır; plan iç içe durumu kapsamıyor.

## İlyas'tan beklenen

Kabul ve birleştirme kararı (PR #34 taslak; `durum:bitti` ve birleştirme kurucunun).

## Mimara sorular

- Köprüde yük altında bir kez görülen iki test düşüşü için ne istenir: kendi koşunda adları yakalaman yeterli mi, yoksa ayrı bir iş mi açılsın? Bu dalda başka deneme yapılmadı.
- Görev 3'teki üç yorum ("Plandan sapmalar") planla uyumlu mu; değilse düzeltme turu.
