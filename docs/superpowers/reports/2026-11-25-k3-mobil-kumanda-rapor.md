# K3 mobil kumanda — rapor

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 3 (köprü istemcisi ve ayar deposu; commit: bkz. git log, `feat(mobile-data): bridge gateway…`).
- Sıradaki görev: Görev 4.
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

## Ekranlar: K3-EKRANLAR'dan farklar
| Ekran | Fark | Neden |
|---|---|---|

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
