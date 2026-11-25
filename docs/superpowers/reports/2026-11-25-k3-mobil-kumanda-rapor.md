# K3 mobil kumanda — rapor

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 5 (Projeler listesi ve yeni proje; commit: bkz. git log, `feat(mobile-ui): projects list and new project sheet`).
- Sıradaki görev: Görev 6.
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

## Paketler
| Paket | Sürüm | Neden | Lisans | Ağ |
|---|---|---|---|---|
| `http` (onay: mobile/AGENTS.md §15.2) | 1.6.0 | köprü istekleri ve SSE | BSD-3-Clause (Dart projesi) | yalnız kullanıcının Ayarlar'da girdiği köprü adresi |
| `flutter_secure_storage` (onay: mobile/AGENTS.md §15.2) | 11.2.0 | köprü belirteci ve adresi | BSD-3-Clause | yok (yerel Keystore) |

## Plandan sapmalar
- Görev 1, Görev 2'den sonra yapıldı (K2b'nin gerçek koşusu sürerken köprü çalışıyordu).

- Görev 3: `BridgeSettingsStore` arayüzü, `BridgeSettings` ve `normalizeBaseUrl` `lib/domain/team/bridge_settings.dart` içinde (sunum katmanı `data/`'yı içe aktaramaz); güvenli depo gerçeklemesi `lib/data/team/bridge_settings_store.dart` (`SecureBridgeSettingsStore`). Arayüze `Future<String?> readAddress()` eklendi (belirteç yokken eşleştirme ve `health` için adres).
- Görev 3: Provider'lar (`teamGatewayProvider`, `bridgeSettingsStoreProvider`) `lib/presentation/team/team_providers.dart` içinde; `bootstrap.dart` bağlar.
- Görev 3: §15.1 denetimi yorum satırlarını süzer (bkz. Görev 3 notu).

## Sorunlar
Yok.

## Ertelenen bulgular
Yok.

## İlyas'tan beklenen
Şimdilik yok.

## Mimara sorular
Yok.
