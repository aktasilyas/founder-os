# K3 mobil kumanda — rapor

## Durum
Görev 1-6 bitti. Görev 7 (telefonda uçtan uca) İlyas'ı bekliyor: telefon ve emülatör bağlı değildi.

## Kaldığı yer
- Son biten görev: Görev 6 (`feat(mobile-ui): project detail with live feed, gates and documents`, düzeltme `fix(mobile-ui): reconnect banner and action guards`). Görev 7'nin Step 1'i yapıldı (release APK, köprü duman testi).
- Sıradaki görev: Görev 7 Step 2-5. Telefon bağlandı; yedek alındı ve K3 release APK kuruldu, veri yerinde (bkz. İlyas'tan beklenen, 1). Kalan: köprüyü başlatıp eşleştirme ve Kronometre koşusu.
- Yarım kalan iş: yok.

## Görev notları

### Görev 1
- Kırmızı: `dotnet build` → `PairingServiceTests.cs: 'PairingService' türü veya ad alanı adı bulunamadı` (CS0246); sınır ve `lastEventAt` testleri aynı derlemede. Yeşil: 412 test; `dotnet format --verify-no-changes`, `dotnet build -warnaserror` (0 uyarı) temiz.
- `verify` işinin `result` alanı K2b'de zaten dolduruluyordu (`Result: markdown`, `cikti/dogrulama.md` ile aynı); `JobWorker` değişmedi, yalnız API düzeyinde test eklendi (`Verify_job_result_is_the_verification_report`).
- Eşleştirme: `PairingService` (kilitli, saat `IClock`, kod `RandomNumberGenerator`, karşılaştırma özetle sabit zamanda). Kod yalnız `Program.cs`'te açılışta konsola yazılır. `/api/pair` ara katmanda belirteçsiz yollar arasına eklendi.
- Sınır: sayım `ProjectLimits` (Domain) + `ProjectEndpoints.ActiveProjectsAsync`; `CreateLock` altında, klasör kurulmadan önce. Gerekçe olayı `IJobStore.CreateProjectAsync(..., overrideReason)` ile proje ve ilk iş aynı transaction'da yazılır. Gerekçe, sınır dolu değilken verilirse yok sayılır (olay yazılmaz).
- `lastEventAt`: `IJobStore.LastEventAtAsync` (`MAX(ts)`); özet ve ayrıntıda `DateTimeOffset?`.
- Mevcut `List_is_newest_first_and_filters_by_project` testi üç aktif proje açıyordu; üçüncüsü artık `overrideReason` ile açılıyor.

### Görev 2
- Kırmızı: `flutter test test/domain/team` → 5 test dosyası derlenemedi (`Method not found: 'sortForList'` vb.). Yeşil: 82 test. Tam kapı: biçim, analiz (0), 397 test, `tool/audit.sh` temiz, `flutter build apk --debug`.
- `bilinmeyen evre` (`unknown`) listede en sonda, durdurulan/birleştirilenden sonra ayrı grup.
- `teamBoard`: durum rolün aşamasındaki son işten; `queued` → boşta, `waitingGate`/`approved`/`rejected`/`done` → tamam, `failed`/`cancelled` → takıldı. `lastActivity` yalnız o işin (`jobId`) olaylarından alınır (yeniden denemede eski iş sızmaz).
- `gateJob`: son iş `waitingGate` ve projede `gate` doluysa; K1'den göçen `gate: null` proje karar kartı çıkarmaz (K2 raporu, Görev 6 notu).
- `recommendationLine` satırı "Öneri: go" biçiminde döner (`**`, madde işareti, baştaki boşluk atılır).
- `lastEventAt` isteğe bağlı (köprü Görev 1 henüz yok). Olay `type`/`agent`/`globalId` zorunlu; bilinmeyen `type`/`stage` `unknown`.

### Görev 3
- Kırmızı: `flutter test test/data/team` → `http_team_gateway_test.dart` derlenemedi (`http_team_gateway.dart` yok). Ayrıştırıcı ve depo testleri gerçeklemeden sonra yazıldı (kırmızı kanıtı yok; yeşil). Yeşil: 55 yeni test; tam kapı: biçim, analiz (0), 452 test, `tool/audit.sh` temiz, debug APK; release birleşik manifestinde `INTERNET` ve `usesCleartextTraffic="true"` var.
- Akış: `projectEvents` bir `StreamController` ile yazıldı (async* değil): bekleme sırasında iptal edilince yeni istek atılmaz, iptal açık bağlantıyı hemen kapatır. Yeniden bağlanma aralığı 2, 4, 8, 15 sn (olay gelince sıfırlanır); `Last-Event-ID` = son verilen `globalId`; küçük ya da eşit `globalId` yinelenmez; bozuk olay verisi atlanır. 45 sn (3 × zaman aşımı) sessizlik kopuk sayılır (ping 15 sn'de bir).
- **Görev 6 için:** kopma/bağlanamama akışa kapanmadan hata olarak (`TeamException(Unreachable)`) eklenir; yeniden bağlanınca olay gelir. Ekran şeridi için `onError` ile dinleyip hatayı şerit, sonraki olayı şeridi kaldırma işareti sayın (abonelik hatada iptal edilmemeli: `cancelOnError: false`). `401` ve ayar yoksa `Unauthorized`/`NotConfigured` hatasından sonra akış kapanır.
- `pair` verilen adresi (`normalizeBaseUrl` ile) kullanır, `Authorization` göndermez. `health` belirteçsiz; adres yoksa ya da ulaşılamazsa `false`. `403` (yanlış kod) gövdedeki iletiyle `Rejected`.
- Belirteç yalnız `Authorization` başlığında; `BridgeSettings.toString` ve `TeamException.toString` belirteç taşımaz.
- Denetim: §15.1 komutu, `domain/brief/source_url.dart` yorumlarındaki `https://` örnekleri yüzünden yazıldığı gibi temiz çıkmıyordu (Fikirler kodu değiştirilemez); yorum satırları süzüldü (`filtered`).

### Görev 4
- Kırmızı: `flutter test test/presentation/settings` -> `settings_screen_test.dart` derlenemedi (`settingsUnpair` vb. getter yok, ekran yok). Yeşil: 12 yeni test; tam kapı: biçim, analiz (0), 466 test, `tool/audit.sh` temiz, debug APK.
- Adres, "Eşleştir"/"Bağlantıyı dene" dokunuşunda ve klavyede "bitti"de doğrulanıp kaydedilir (ayrı "Kaydet" düğmesi yok); geçersizse alan altında hata, hiçbir şey yazılmaz.
- "Bağlantıyı dene": eşleşme yoksa istek atmadan "Eşleştirilmedi"; varsa `health()` (false ya da hata -> "Köprüye ulaşılamadı"), sonra `listProjects()` (`Unauthorized` -> "Belirteç geçersiz, yeniden eşleştir"; diğer hatalar -> "Köprüye ulaşılamadı"). Sonuç "az önce denendi" ekiyle gösterilir.
- Eşleştirmede `Rejected`/`Unauthorized` -> "Kod yanlış ya da süresi dolmuş…"; `Unreachable` -> P1'deki "Köprüye ulaşılamadı. Bilgisayar açık ve Tailscale bağlı mı?". Belirteç yalnız depoya yazılır; ekran durumunda ve widget'ta yok (testte denetlendi).
- Test desteği: `test/support/fake_team.dart` (sahte kapı + bellek içi depo); `AppHarness` bunları bağlar (`h.team`, `h.settings`), böylece `/ayarlar` sekmesi kabuk testlerinde çalışır.
- Görev 4 düzeltmesi (`fix(mobile-ui): settings pairing guards`): Eşleştir/Dene için uçuş içi koruma (çift dokunuş tek alt sayfa), `check()` busy'yi ilk await'ten önce kurar ve try/finally ile takılmaz, bilinmeyen hatalar ulaşılamadı yoluna gider; adres başka değere değişince belirteç silinir (durum Eşleştirilmedi). `pair_sheet` tutamacı (36) ve `letterSpacing: 4` için uygun tema değeri yok, olduğu gibi bırakıldı.

### Görev 5
- Kırmızı: `flutter test test/presentation/team` -> 22 test düştü (ekran, sayfa ve ARB metinleri yok; yönlendirme `/projeler` hâlâ NotReady). Yeşil: 22 yeni test; tam kapı: biçim, analiz (0), 496 test, `tool/audit.sh` temiz, debug APK.
- Liste `projectsProvider` (autoDispose, `sortForList`); aşağı çekme `invalidate` + bekleme. Hata ekranları: `NotConfigured` ve `Unauthorized` iletisi + "Ayarlara git" (`/ayarlar`), `Unreachable` `LoadFailure` + ipucu + "Yeniden dene", diğerleri `LoadFailure`.
- P2: kimlik çakışması yalnız `rule != activeProjects` ve ileti "Bu kimlikle bir proje zaten var." iken `-2..-5` ile denenir (5 deneme). Sınır yanıtı `showRuleSheet` ile (`K2Violation` kalıbı) açılır; gerekçeyle aşma isteği yalnız kullanıcı dokunuşuyla, aynı kimlik döngüsüyle gider. Çift dokunuş `_busy` ile tek istek.
- `showRuleSheet`'e isteğe bağlı `titleOverride`, `details` (ad listesi) ve `cancelLabel` eklendi; mevcut çağrılar değişmedi.
- Göreli zaman: ortak biçimlendirici yoktu; `agoText` (`team_text.dart`) ARB'li "az önce / N dk / N sa / N gün önce".
- Test desteği: `FakeTeamGateway` (`projects`, `createCalls`, `createFailures`), `test/support/team_projects.dart`, `router_location.dart` (itilen rota dahil en üstteki yol).
- `/proje/:id` için yer tutucu rota (NotReady) `router.dart`'ta; Görev 6 gerçek ekranla değiştirir.

- Görev 5 düzeltmesi (`fix(mobile-ui): projects error state and limit sheet`): ulaşılamadı durumu tek ileti + tek düğme; `showRuleSheet` `titleOverride` verilince kural gövdesini göstermez (K2 metinleri Fikirler sekmesi için aynen duruyor).

### Görev 6
- Kırmızı: (1) köprü düzeltmeleri: eski kodla `404` testi hiç bitmedi (akış sonsuza dek yeniden deniyordu); zamanlayıcı testi `Expected: empty / Actual: [Instance of '_Timer']` (iptalden sonra `Future.delayed` zamanlayıcısı canlı). (2) `MemberState.rejected` testi derlenmedi (değer yok). (3) Ekran testleri yer tutucu rotayla (`NotReady`) `+1 -19` düştü. Notifier testleri gerçeklemeyle birlikte yazıldı (ayrı kırmızı kanıtı yok); ilk koşuda `retry son işi, cancel koşan işi hedefler` gerçek bir hata yakaladı: uçuştaki okumaya katılan `reload()` hemen dönüyordu, şimdi o okumanın bitişini bekliyor.
- Yeşil: tam kapı: biçim, analiz (0), 544 test, `tool/audit.sh` temiz, debug APK. Golden'lar (P3-calisiyor, P3-kapsam-karari, P3-birlestirme-karari, P3-takildi, P3-birlestirildi, P4) tek tek açılıp bakıldı: teknik kod yok, yinelenen düğme yok, taşma yok.
- Köprü düzeltmeleri (ayrı commit): akışta `404` köprünün iletisiyle `Rejected` olarak eklenir ve akış kapanır, yeniden denenmez. Varsayılan bekleme iptal edilebilir `Timer`; abonelik iptal edilince zamanlayıcı da iptal edilir. Test açık zamanlayıcıları bir `Zone` ile sayar (`testWidgets` + `MockClient` FakeAsync içinde asılı kaldığı için düz `test`).
- `ProjectDetailNotifier` (`NotifierProvider.autoDispose.family`): yükleme ve abonelik `build`'den sonra mikro görevde; akış `cancelOnError: false`. `Unreachable`/`Unexpected` → `reconnecting`, sonraki olay → `live`. `Unauthorized`/`NotConfigured` kalıcı: abonelik kapanır, başka istek atılmaz (döngü yok). Akıştan gelen `Rejected` (404) proje henüz yüklenmediyse gösterilir. Yeniden okumalar birleştirilir (uçuştayken gelen istekler tek ek okumaya iner); açılışta geçmiş olaylar tekrar oynatılırken `getProject` yağmuru olmaz.
- Eylemler (`approve`, `reject`, `retry`, `cancel`, `archive`) yalnız dokunuştan; `busyAction` ilk `await`'ten önce kurulur, ikinci çağrı `ActionIgnored` (çift dokunuşta tek istek). Karar `Rejected` (409) → hata yok, proje yeniden okunur. Diğer eylemlerde `Rejected` köprünün iletisiyle bildirim + yeniden okuma; `Unreachable` → köprü ipucu; `Unexpected` → "Bir şey ters gitti (kod)".
- **Ret kararı (Görev 2'den ertelenen):** `rejected` iş artık `MemberState.rejected`: kartta çarpı simgesi ve "reddedildi" (ret tonunda). Gerekçe: kapı reddedilince proje durur; onay işareti "iş tamam, hat ilerliyor" gibi okunuyordu. Rol başarısız değil, bu yüzden `failed` (uyarı) da değil.
- Takım kartında "dönen işaret" durağan `loader_circle` simgesi: sonsuz animasyon `pumpAndSettle`'ı ve golden'ları kilitler, §10.1 süsleme hareketini de istemiyor; durumu "çalışıyor" metni taşır.
- Akışın kaydırma kuralı: kullanıcı hiç kaydırmadıysa yeni olay sayfayı kaydırmaz ve çip çıkmaz (açılışta tekrar oynatılan geçmiş olaylar karar kartını ekrandan itmesin). Kaydırdıktan sonra: en alttaysa (24 birim pay) alta kayar, değilse "Yeni olaylar ↓" çipi; çipe dokunmak ya da elle en alta inmek çipi kaldırır. Liste tek `CustomScrollView` içinde `SliverList.builder` (200 olay testi tembel çizimi doğrular).
- Belge (P4): rota `extra`'sıyla `ProjectDocument(title, body)`; `extra`'sız açılırsa "Belge bulunamadı.". Markdown `selectable`, tema yazı stilleriyle; bağlantı `AgentBridge.openExternal` (yalnız tam http(s); Fikirler köprüsü değişmedi), görseller indirilmez (yalnız alt metin; §15.1). Kopyala `AgentBridge.copyText` (`Clipboard.setData`) + "Kopyalandı".
- Olaya dokunma: `message` → "İleti" (olay metni); `result` → işin belgesi varsa o (başlık aşamanın adı), yoksa olay metni. Dokunulabilir satır en az 48 yüksek, sağda chevron.
- `ScreenHeader`'a isteğe bağlı `trailing` (sağda 48×48 düğme); mevcut çağrılar değişmedi. `app_metrics.dart`'a `AppTeam` (akış saat/ajan sütunu, hata satır sınırı); yeni renk ya da yazı stili yok.
- Görev 6 düzeltmesi (`fix(mobile-ui): reconnect banner and action guards`): `projectEvents`'e isteğe bağlı `onConnected` (HTTP kapısı her 200 akış yanıtında çağırır); olay gelmeden yeniden bağlanınca şerit kalkar. "Reddet" ve menü onayları için alt sayfa koruması (çift dokunuş tek sayfa). Kaldırma, gönderim anında süren iş varsa gitmez; iptal zaten gönderim anındaki koşan işi seçiyordu. `_run` TeamException dışı hatayı `ActionFailed(Unexpected(<eylem>))` yapar. Kırmızı: kapı testi derlenmedi (`onConnected` yok), notifier `+14 -4`. Yeşil: biçim, analiz (0), 551 test, denetim temiz, debug APK.
- Test desteği: `FakeTeamGateway` `details`, `getFailure`, eylem çağrı listeleri, `actionFailures`, `actionGate` (yanıtı bekletir), `history` + `emit`/`emitError`; `test/support/team_details.dart` (proje/iş/olay kurucuları).

### Görev 7 (Step 1)
- `adb devices` boş, `flutter emulators` boş: telefon da emülatör de yok. Plan gereği APK yolu yazıldı, Step 2-3 İlyas'a bırakıldı. Telefona kurulum yapılmadığı için veritabanı yedeği alınmadı.
- `flutter build apk --release` geçti: `mobile/build/app/outputs/flutter-apk/app-release.apk` (62,5 MB).
- Köprü duman testi (yerel, telefon olmadan): açılışta "Eşleştirme kodu: … (10 dakika geçerli)" satırı çıktı (kod rapora yazılmadı, kullanılmadı); `127.0.0.1:5080` ve `100.114.146.105:5080` dinlendi; `GET /api/health` → `{"status":"ok"}`; belirteçsiz `GET /api/projects` → 401; belirteçli → `[]`. Köprü kapatıldı.
- Not: Claude uygulamasının terminal sekmesi kullanıcı ortam değişkenlerini (`Bridge__Token` vb.) görmedi ("Köprü ayarları geçersiz"); köprü değişkenleri kullanıcı kayıt defterinden okuyan bir betikle açıldı. İlyas'ın kendi PowerShell penceresinde sorun yok.
- Not: varsayılan veritabanındaki proje listesi boş geldi; K2b'nin `not-defteri`/`sayac` projeleri farklı bir `Bridge__DbPath` ile koşmuş olabilir. Kronometre denemesine engel değil.
- Ekran görüntüleri (`docs/flutter/ekranlar/k3/`) telefonda çekilecek; golden'lar `mobile/test/goldens/P*.png`.

## Ekranlar: K3-EKRANLAR'dan farklar
| Ekran | Fark | Neden |
|---|---|---|
| P5 Ayarlar | Eskizdeki "Durum" satırı düz metin; geçersiz adres için yeni metin "Adres http:// ya da https:// ile başlamalı." (metin K3-EKRANLAR'da yok, kural orada var); "Eşleşmeyi kaldır" yalnız eşleşmişken düğme olarak altta | metin eksiği; düğmenin yeri belirtilmemişti |
| P5-eslestir (alt sayfa) | Başlık yok, yönerge metni alt sayfanın başında; kod alanı "Kod" etiketli, 6 hane ile sınırlı | eskiz yalnız yönerge, alan ve düğme sayıyor |

| P1 Projeler | Başlık `ScreenHeader` değil düz `titleXl` (sekme ekranı, geri düğmesi yok; Ayarlar ile aynı); artı düğmesi 48×48 beyaz yuvarlak | ScreenHeader geri düğmeli |
| P1-bos | Birincil düğme ortalı, içeriğe göre dar | tarif genişlik vermiyor |
| P1-ulasilamadi | Tek ileti (köprü ipucu) ve tek "Yeniden dene" düğmesi, boş durumla aynı ortalı blok; teknik "Bir şey ters gitti" metni yok (401 ve ayarsız durumlar da tek ileti + tek düğme) | denetçi geri bildirimi; tarifteki LoadFailure yalnız beklenmeyen hatalarda kaldı |
| P2 Yeni proje | Alan etiketleri kayan etiket (Ad, Fikir); sayaç sağa yaslı | tema `InputDecoration` |
| P2-sinir | Başlık köprü iletisi ("En çok 2 aktif proje olabilir."), altında aktif proje adları; K2 gövde metni yok (köprüde duraklatma yok, yanıltıcıydı); düğmeler "Vazgeç" / "Gerekçeyle aş"; arka planda iki aktif proje listesi | K3-EKRANLAR yalnız başlık ve adları belirtiyor |
| P3-calisiyor | Başlık `ScreenHeader` + sağda menü (⋯); evre etiketi başlığın altında, sola yaslı; takım kartı "Takım" etiketli 2×2; "çalışıyor" ve son araç olayı adın altında; dönen işaret durağan simge; akışta ajan adı sabit sütun, metin en çok 2 satır; dokunulabilir (`message`/`result`) satırlarda chevron | eskizdeki tek satır 390 genişliğe sığmıyor; animasyon golden'ı ve `pumpAndSettle`'ı kilitler |
| P3-kapsam-karari | "Belgeyi oku" tam genişlik ikincil düğme (belge simgeli), altında "Reddet" / "Onayla" yarım genişlik | tarif düğme boyutu vermiyor |
| P3-birlestirme-karari | Öneri satırı "İnceleyicinin hükmü: …" (belgedeki "Hüküm:"); "Doğrulama: geçti" simgeli satır; yalnız "Değişikliği gör" (ayrı "Belgeyi oku" yok) | ikisi aynı inceleme belgesini açıyordu, yinelenen düğme kaldırıldı; hüküm metni tarifte yok |
| P3-takildi | Uyarı simgesi + ilk satır kalın ret tonunda; "Tümünü gör" yalnız ikinci satır varsa; "Yeniden dene" simgeli birincil, tam genişlik; hata metni yokken "İş iptal edildi." / "İş hata verdi." | tarif hata metni yokken ne yazılacağını söylemiyor |
| P3-birlestirildi | Karar ya da takıldı kartı yok; menüde yalnız "Projeyi kaldır" | süren iş yok |
| P4 | Başlık ortalı, sağda kopyala (simge, ipucu "Kopyala"); Markdown tema stilleriyle; görseller çizilmez, alt metni görünür | §15.1: başka alan adına istek yok |
| P3 menü onayları | Onaylar alt sayfa (onay düğmesi bekleme tonunda); "İşi iptal et" gövdesi "Süren iş durur. Sonra yeniden deneyebilirsin." | tarif "onay ister" diyor, metin vermiyor; uygulamada diyalog kalıbı yok |

## Paketler
| Paket | Sürüm | Neden | Lisans | Ağ |
|---|---|---|---|---|
| `http` (onay: mobile/AGENTS.md §15.2) | 1.6.0 | köprü istekleri ve SSE | BSD-3-Clause (Dart projesi) | yalnız kullanıcının Ayarlar'da girdiği köprü adresi |
| `flutter_secure_storage` (onay: mobile/AGENTS.md §15.2) | 11.2.0 | köprü belirteci ve adresi | BSD-3-Clause | yok (yerel Keystore) |
| `flutter_markdown_plus` (onay: mobile/AGENTS.md §15.2) | ^1.0.12 (1.0.12; geçişli `markdown` 7.3.1) | P4 belge gösterimi; yerleşik karşılığı yok. Bakımı sürüyor (doğrulanmış yayıncı foresightmobile.com, pub puanı 160/160), ardıla gerek yok | BSD-3-Clause | yok (görsel oluşturucu kapalı; bağlantılar yalnız `AgentBridge.openExternal` ile dış tarayıcıda) |

## Plandan sapmalar
- Görev 1, Görev 2'den sonra yapıldı (K2b'nin gerçek koşusu sürerken köprü çalışıyordu).

- Görev 3: `BridgeSettingsStore` arayüzü, `BridgeSettings` ve `normalizeBaseUrl` `lib/domain/team/bridge_settings.dart` içinde (sunum katmanı `data/`'yı içe aktaramaz); güvenli depo gerçeklemesi `lib/data/team/bridge_settings_store.dart` (`SecureBridgeSettingsStore`). Arayüze `Future<String?> readAddress()` eklendi (belirteç yokken eşleştirme ve `health` için adres).
- Görev 3: Provider'lar (`teamGatewayProvider`, `bridgeSettingsStoreProvider`) `lib/presentation/team/team_providers.dart` içinde; `bootstrap.dart` bağlar.
- Görev 3: §15.1 denetimi yorum satırlarını süzer (bkz. Görev 3 notu).
- Görev 6: köprü kapısındaki iki ertelenmiş bulgu (akışta 404, iptal edilemeyen bekleme) ayrı bir `fix(mobile-data)` commit'inde.
- Görev 6: birleştirme kapısında "Belgeyi oku" yerine yalnız "Değişikliği gör". Akışta otomatik kaydırma ve çip yalnız kullanıcı en az bir kez kaydırdıktan sonra (bkz. Görev 6 notu).
- Görev 6: K3-EKRANLAR'da olmayan yeni metinler: "Takım", "Akış", "Henüz olay yok.", "Seçenekler", "Kopyala", "Belge bulunamadı.", "İş iptal edildi.", "İş hata verdi.", iptal onay gövdesi, "İnceleyicinin hükmü: …", rol durumları ("tamam", "başlamadı", "takıldı", "reddedildi").

## Sorunlar
Yok.

## Ertelenen bulgular
- P2: proje oluşturulurken sayfa kapatılırsa ve istek başarılı olursa liste kendiliğinden yenilenmez (aşağı çekince gelir).
- P2: kimlik çakışması köprünün Türkçe iletisiyle ("Bu kimlikle bir proje zaten var.") birebir eşleşerek tanınır; köprü bir `rule` kodu dönerse ona geçilmeli.
- P5: eşleştirme sayfasındaki tutamaç genişliği (36) ve kod alanı harf aralığı (4) tema sabitinde karşılığı olmadığı için sayı olarak duruyor.
- Köprü: 5 yanlış eşleştirme denemesi kodu köprü yeniden başlayana dek kilitler (plan gereği); Tailscale ağı dışına açık değil.
- Köprü: aktif proje sayımı proje başına iş listesini okur; tek kullanıcı ölçeğinde sorun değil.

## İlyas'tan beklenen
1. Yapıldı (25 Kasım 20:54): yedek `C:\Users\aktas\founder_os_yedek\k3_oncesi_founder_os.sqlite` (69632 bayt, SHA-1 `1a5f35e3bcb256eb0caedcfccf6c47af29e10738`, `integrity_check` ok, `user_version` 2; 3 fikir, 2 karar, 12 olay); release APK `adb install -r` ile kuruldu, uygulama açıldı, Fikirler verisi yerinde (1 araştırmada, 2 karar).
2. Köprüyü kendi PowerShell pencerende başlat (`bridge/` içinde `dotnet run --project src/FounderOs.Bridge`). Eşleştirme kodu açılıştan 10 dakika geçerli ve tek kullanımlık; kodu girmeden hemen önce başlat.
3. Telefonda Ayarlar → adres `http://100.114.146.105:5080` → Eşleştir → kod → "Bağlantıyı dene" → "Bağlı". Fikirler sekmesindeki verinin yerinde olduğuna bak.
4. Projeler → Yeni proje ("Kronometre", "Başlat, durdur, sıfırla düğmeli basit kronometre.") → akışı izle → kapsam kararını telefondan ver → birleştirme kapısına kadar bekle. **Birleştirme kararı senin**: onaylarsan dal `main`'e birleşir, reddedersen proje durur.
5. Ekranları profesyonel bulup bulmadığını söyle (bulmazsan Figma). Görüntüler `docs/flutter/ekranlar/k3/` altına (P1, P3 üç durum, P4, P5); ilk açılıştan karar kartına kadar geçen süreyi ve gördüğün hata metinlerini rapora eklet.

## Mimara sorular
- K3-EKRANLAR'da olmayan metinler eklendi (Görev 4-6, bkz. Plandan sapmalar ve fark tablosu). Onaylanırsa K3-EKRANLAR'a işlenmeli.
