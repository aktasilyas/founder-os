# K3 Mobil Kumanda Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** İlyas telefondan bir fikir yazar, takımın çalışmasını canlı izler, kapsam ve birleştirme kararını telefondan verir. Kopyala-yapıştır yok, bilgisayar başında olmak gerekmez.

**Architecture:** Flutter uygulamasına yeni `team` alanı eklenir: saf Dart modeller ve türetmeler (`domain/team`), köprüye HTTP + SSE ile bağlanan gerçekleme (`data/team`), Projeler ve Ayarlar sekmelerini dolduran ekranlar (`presentation/team`, `presentation/settings`). Köprü durumu telefonda saklanmaz; her şey köprüden okunur, yalnız adres ve belirteç cihazda durur. Köprü tarafında üç küçük ek: aktif proje sınırı, eşleştirme kodu, özet alanları.

**Tech Stack:** Mevcut mobil yığın (Riverpod, go_router, l10n) + `http`, `flutter_secure_storage`, bir Markdown gösterici. Köprü: K2b ile aynı.

**Spec:** Ekranlar: `docs/flutter/K3-EKRANLAR.md` (Figma yerine geçer). Kurallar: `mobile/AGENTS.md` §15 (köprü dönemi; eski §14.1, §14.4, §14.6'nın yerini alır), `bridge/AGENTS.md`. Sözleşme: `bridge/README.md` ve bu planın Görev 1 tablosu. Tasarım: `docs/superpowers/specs/2026-11-25-ajan-takimi-ilk-dilim-design.md`. Önkoşul: K2b bitmiş olmalı (`verify` aşaması, arşivleme).

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü geçerlidir. Rapor: `docs/superpowers/reports/2026-11-25-k3-mobil-kumanda-rapor.md`; her görevden sonra güncelle, commit et, push et.
- Köprü görevi (Görev 1) `bridge/` içinde üç komut yeşilken biter. Mobil görevler `mobile/` içinde beşi yeşilken biter: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `bash tool/audit.sh`, `flutter build apk --debug`.
- Fikirler sekmesi (M1, M2 kodu, `domain/ideas`, `domain/brief`, Drift şeması) değiştirilmez. Telefondaki veri korunur; güncelleme `adb install -r` ile yapılır.
- `bridge/roles/`, `bridge/templates/`, `src/` değiştirilmez.
- Metinler `docs/flutter/K3-EKRANLAR.md`'deki kesin metinlerdir ve `app_tr.arb`'ye girer. Yeni renk ve yazı stili eklenmez.
- Köprü adresi koda yazılmaz. Belirteç yalnız güvenli depoda; günlüğe, hata iletisine, golden'a girmez.
- Onay, ret, yeniden deneme, iptal, kaldırma ve sınır aşma yalnız kullanıcı dokunuşuyla gönderilir; hiçbir istek kendiliğinden yinelenmez (yalnız okuma istekleri ve akış yeniden bağlanır).
- İstek zaman aşımı 15 saniye; akış yeniden bağlanma aralığı 2, 4, 8, sonra hep 15 saniye.
- Her ekran için 390 × 844 golden üretilir (`test/goldens/P1.png` …) ve rapora "ekran · K3-EKRANLAR'dan fark · neden" tablosu yazılır.

## Review Focus

1. **Çift dokunma:** "Onayla"ya iki kez hızlı dokunulursa tek istek gider; ikinci yanıt `409` gelse bile ekran hata göstermez, durumu yeniler. Test: Görev 6.
2. **Akışın kopması:** bağlantı koparsa şerit görünür, yeniden bağlanınca olaylar `Last-Event-ID` ile kaldığı yerden gelir; listede yineleme ve boşluk olmaz. Test: Görev 3 (ayrıştırıcı ve yeniden bağlanma), Görev 6 (ekran).
3. **Geçersiz ya da silinmiş belirteç:** `401` gelen her ekranda "Belirteç geçersiz, yeniden eşleştir" ve Ayarlar'a götüren düğme çıkar; uygulama çökmez, döngüye girmez. Test: Görev 3, 5.
4. **Uzun ve tuhaf içerik:** 8000 karakterlik fikir, 200 olaylı akış, 30 KB Markdown belge, bilinmeyen ajan adı ve bilinmeyen olay türü ekranı bozmaz; bilinmeyen `phase`/`stage` değeri "Bilinmiyor" olarak görünür. Test: Görev 2, 6.
5. **Türkçe kimlik türetme:** "Çiğ Köfte Sipariş!" → `cig-kofte-siparis`; yalnız simgelerden oluşan ad → `proje`; 60 karakterlik ad 40'ta, tire ile bitmeden kesilir. Test: Görev 2.
6. **Yanlış eşleştirme kodu:** 5 yanlış denemeden sonra kod geçersizleşir ve doğru kod da reddedilir; belirteç yanıtı yalnız doğru kodda döner. Test: Görev 1.

---

### Task 1: Köprü ekleri (sınır, eşleştirme, özet alanları)

**Files:**
- Create: `bridge/src/FounderOs.Bridge/Application/PairingService.cs`, `Api/PairEndpoints.cs`
- Modify: `Api/ProjectEndpoints.cs`, `Api/Contracts.cs`, `Api/BearerTokenMiddleware.cs` (eşleştirme ucu belirteçsiz), `Application/JobWorker.cs` (`verify` sonucu), `Application/IJobStore.cs` + `Infrastructure/SqliteJobStore.cs` (aktif proje sayımı, son olay zamanı), `Program.cs`, `bridge/README.md`
- Test: `tests/.../Application/PairingServiceTests.cs`, `Api/PairEndpointsTests.cs`, `Api/ProjectEndpointsTests.cs`

**Interfaces (Produces):**

```csharp
public sealed class PairingService   // kod açılışta üretilir, konsola yazılır
{
    public PairingService(IClock clock, string token, Func<string>? codeFactory = null);
    public string CurrentCode { get; }
    public string? Redeem(string code);   // doğruysa belirteç; kod tek kullanımlık
}
```

| Uç | Davranış |
|---|---|
| `POST /api/pair` `{"code":"123456"}` | belirteçsiz. Doğru kod → `200 {"token":"…"}`, kod tükenir. Yanlış, süresi dolmuş (10 dakika) ya da tükenmiş kod → `403 {"error":"Kod yanlış ya da süresi dolmuş."}`. 5 yanlış denemeden sonra kod geçersizleşir. Yeni kod yalnız köprü yeniden başlatılınca üretilir |
| açılış | konsola tek satır: `Eşleştirme kodu: 123456 (10 dakika geçerli)`. Kod günlüğe başka hiçbir yerde yazılmaz; belirteç hiç yazılmaz |
| `POST /api/projects` | aktif proje (arşivsiz ve evresi `working`, `awaitingDecision` ya da `failed`) sayısı 2 ise ve gövdede `overrideReason` yoksa → `409 {"error":"En çok 2 aktif proje olabilir.","rule":"activeProjects","active":[{"id","name"}]}`. `overrideReason` (kırpılmış, boş değil, en çok 500) varsa proje açılır ve ilk işe `kullanici` ajanıyla `status` olayı yazılır: "Sınır aşıldı: <gerekçe>". Sınır 2 tek bir sabittedir |
| proje özeti ve ayrıntısı | ek alan `lastEventAt` (projenin son olayının zamanı) |
| `verify` işi | `result` alanı = `cikti/dogrulama.md` içeriği (K2b yazmadıysa) |

- [ ] **Step 1: Başarısız testler.** Eşleştirme: doğru kod belirteci döner; aynı kod ikinci kez `null`; 10 dakika 1 saniye sonra `null` (sabit saat); 5 yanlıştan sonra doğru kod `null`; uç `403` gövdesi; belirteçsiz erişilir, diğer uçlar hâlâ `401`. Sınır: iki aktif projeyle üçüncü → `409`, gövdede `rule` ve iki `active` kaydı, klasör açılmaz; `overrideReason` ile → `201` ve olay; biri `merged`, biri `stopped`, biri arşivli iken yeni proje sınırsız açılır; boşluktan ibaret gerekçe → `409`. `lastEventAt` son olayla aynı. `verify` işinin `result`'u dolu.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. README'ye eşleştirme ve sınır bölümü.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): active project limit, pairing code, summary fields`, rapor, push.

### Task 2: `team` alanı (saf Dart)

**Files:**
- Create: `mobile/lib/domain/team/team_project.dart`, `team_job.dart`, `team_event.dart`, `team_decoding.dart`, `project_slug.dart`, `team_board.dart`, `team_gateway.dart`, `team_errors.dart`
- Test: `mobile/test/domain/team/` altında her dosya için bir test dosyası; `mobile/test/support/team_fixture.dart` (köprünün gerçek yanıtlarından: K2 raporu ve `bridge/README.md` örnekleri)

**Interfaces (Produces):**

```dart
enum TeamPhase { working, awaitingDecision, stopped, failed, merged, unknown }
enum TeamStage { research, scope, develop, verify, review, merge, unknown }
enum TeamJobStatus { queued, running, waitingGate, approved, rejected, failed, cancelled, done, unknown }
enum TeamEventType { status, message, tool, gate, result, error, unknown }

class TeamProjectSummary { id, name, idea, createdAt, phase, stage, gate, branch, lastEventAt, archivedAt }
class TeamProject extends TeamProjectSummary { List<TeamJob> jobs }
class TeamJob { id, projectId, stage, status, result, error, decisionNote, createdAt, updatedAt }
class TeamEvent { jobId, globalId, seq, ts, agent, type, text, stage }

TeamProject decodeProject(Map<String, Object?> json);          // bilinmeyen enum değeri → unknown; eksik zorunlu alan → FormatException
List<TeamProjectSummary> decodeProjectList(Object? json);
TeamEvent decodeEvent(Map<String, Object?> json);

String projectSlug(String name);                                // K3-EKRANLAR P2 kuralı
List<TeamProjectSummary> sortForList(List<TeamProjectSummary>); // K3-EKRANLAR P1 sırası

enum MemberState { idle, working, done, failed }
class TeamMember { agent, state, lastActivity }                 // lastActivity: son tool olayının metni
List<TeamMember> teamBoard(TeamProject project, List<TeamEvent> events); // dört rol, sabit sıra
String? recommendationLine(String? markdown);                   // ilk "Öneri:" ya da "Hüküm:" satırı
TeamJob? gateJob(TeamProject project);                          // karar bekleyen iş
bool? verifyPassed(TeamProject project);                        // son verify işi: done → true, failed → false, yok → null

sealed class TeamFailure { }   // Unreachable, Unauthorized, NotConfigured, Rejected(message, {rule, activeNames}), Unexpected(code)

abstract interface class TeamGateway {
  Future<List<TeamProjectSummary>> listProjects();
  Future<TeamProject> getProject(String id);
  Future<TeamProject> createProject({required String id, required String name, required String idea, String? overrideReason});
  Future<void> decide(String jobId, {required bool approve, String? note});
  Future<void> retry(String jobId);
  Future<void> cancel(String jobId);
  Future<void> archiveProject(String id);
  Stream<TeamEvent> projectEvents(String projectId, {int afterGlobalId = 0});  // kopunca kendisi yeniden bağlanır
  Future<bool> health();
  Future<String> pair(String baseUrl, String code);             // belirteci döner
}
```

Hatalar `TeamFailure` taşıyan `TeamException` ile atılır.

- [ ] **Step 1: Başarısız testler** (tablo güdümlü, Türkçe adlarla): çözümleme (tam örnek; bilinmeyen `phase`/`stage`/`type` → `unknown`; `gate: null`; `archivedAt` yok; `id` eksik → `FormatException`). `projectSlug`: Review Focus 5'teki üç örnek + `"  İş  Takip 2 "` → `is-takip-2`, `"ÇĞİÖŞÜ çğıöşü"` → `cgiosu-cgiosu`. `sortForList`: P1 sırası, beş evre karışık girdiyle. `teamBoard`: hiç iş yok → dördü `idle`; araştırma `done` + kapsam koşuyor → `arastirmaci done`, `sef working` ve `lastActivity` son `tool` metni; geliştirme `failed` → `gelistirici failed`; `kopru` ve `kullanici` olayları karta girmez. `recommendationLine`: "Öneri: go" ve "Hüküm: düzeltme gerekli" bulunur, yoksa `null`, satır başındaki `**` ve boşluk atılır. `verifyPassed` üç durum.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil; `grep` denetimleri (domain saf) temiz.
- [ ] **Step 5:** Commit `feat(mobile-domain): team models and derivations`, rapor, push.

### Task 3: Köprü istemcisi ve ayar deposu

**Files:**
- Create: `mobile/lib/data/team/http_team_gateway.dart`, `sse_parser.dart`, `bridge_settings_store.dart`
- Modify: `mobile/pubspec.yaml` (`http`, `flutter_secure_storage`), `android/app/src/main/AndroidManifest.xml` (`INTERNET`, `usesCleartextTraffic`), `mobile/tool/audit.sh` (§14.1 denetimi kalkar; §15.1 adres denetimi eklenir), `lib/app/bootstrap.dart` (provider bağlantısı)
- Test: `mobile/test/data/team/http_team_gateway_test.dart` (`package:http/testing.dart` `MockClient` ve akış için sahte `StreamedResponse`), `sse_parser_test.dart`, `bridge_settings_store_test.dart` (sahte güvenli depo)

**Interfaces (Produces):**

```dart
class SseMessage { String? id; String event; String data; }
class SseParser { Iterable<SseMessage> add(String chunk); }   // yarım satırları tutar; ": ping" yorumlarını atar

abstract interface class BridgeSettingsStore {
  Future<BridgeSettings?> read();                 // adres ya da belirteç yoksa null
  Future<void> saveAddress(String baseUrl);
  Future<void> saveToken(String token);
  Future<void> clearToken();
}
class BridgeSettings { final String baseUrl; final String token; }
String? normalizeBaseUrl(String input);            // http(s) şart, sondaki "/" atılır; geçersizse null
```

`HttpTeamGateway(http.Client client, BridgeSettingsStore store, {Duration timeout, List<Duration> backoff, Future<void> Function(Duration) sleep})`. Her istek `Authorization: Bearer`. Eşleme: ayar yok → `NotConfigured`; `SocketException`/zaman aşımı → `Unreachable`; `401` → `Unauthorized`; `400`/`409`/`404` → `Rejected(gövdedeki error, rule, active adları)`; diğer → `Unexpected(durum kodu)`. `projectEvents`: `Last-Event-ID` = son verilen `globalId`; akış biterse ya da koparsa bekleyip yeniden bağlanır; `401`'de yeniden denemez, hatayla biter; abonelik iptal edilince bağlantı kapanır.

- [ ] **Step 1: Başarısız testler.** Ayrıştırıcı: tek kayıt; iki parçaya bölünmüş kayıt; `\r\n` satır sonu; ping yorumu atılır; çok satırlı `data`; Türkçe karakterli gövde (UTF-8 çok baytlı karakter parça sınırında bölünmüş). Geçit: her yöntemin yolu, yöntemi, başlığı ve gövdesi (`createProject` `overrideReason` yokken alanı göndermez); beş hata eşlemesi; `409` sınır yanıtından `rule` ve `activeNames`; akış: üç olay → kopma → yeniden bağlanma isteğinde `Last-Event-ID: 3` → iki olay daha, toplam 5, yinelemesiz; `401` akışı hatayla biter ve yeniden denemez; iptal sonrası istek atılmaz. Depo: adres normalleştirme tablosu; belirteç yalnız güvenli depoya yazılır; `clearToken` sonrası `read` `null`.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. Paket sürümleri ve lisansları rapora.
- [ ] **Step 4:** Yeşil; `bash tool/audit.sh` temiz; release manifestinde `INTERNET` var.
- [ ] **Step 5:** Commit `feat(mobile-data): bridge gateway, sse client and settings store`, rapor, push.

### Task 4: Ayarlar ekranı (P5)

**Files:**
- Create: `mobile/lib/presentation/settings/settings_screen.dart`, `pair_sheet.dart`, `settings_providers.dart`
- Modify: `lib/app/router.dart` (`/ayarlar`), `lib/l10n/app_tr.arb`
- Test: `mobile/test/presentation/settings/settings_screen_test.dart`, golden `P5.png`, `P5-eslestir.png`

- [ ] **Step 1: Başarısız testler** (sahte `TeamGateway` ve depo): geçersiz adres alan altında hata, kaydedilmez; geçerli adres kaydedilir ve sondaki `/` atılır; "Eşleştir" → kod girilir → `pair` çağrılır, belirteç depoya yazılır, "Eşleştirildi" bildirimi; yanlış kod iletisi K3-EKRANLAR metniyle; "Bağlantıyı dene" üç sonucu gösterir; belirteç hiçbir widget metninde yok; "Eşleşmeyi kaldır" belirteci siler ve durum "Eşleştirilmedi" olur.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil, golden'lar üretildi.
- [ ] **Step 5:** Commit `feat(mobile-ui): settings screen with bridge pairing`, rapor, push.

### Task 5: Projeler listesi ve yeni proje (P1, P2)

**Files:**
- Create: `mobile/lib/presentation/team/projects_screen.dart`, `new_project_sheet.dart`, `team_providers.dart`, `widgets/project_card.dart`, `team_text.dart` (evre, aşama, ajan adlarının l10n karşılıkları)
- Modify: `lib/app/router.dart` (`/projeler`), `lib/l10n/app_tr.arb`
- Test: `mobile/test/presentation/team/projects_screen_test.dart`, `new_project_sheet_test.dart`, golden `P1.png`, `P1-bos.png`, `P1-ulasilamadi.png`, `P2.png`, `P2-sinir.png`

- [ ] **Step 1: Başarısız testler:** liste P1 sırasıyla; her evre için etiket metni ve tonu; boş, ayarsız, ulaşılamıyor ve `401` durumları (her birinin metni ve düğmesi); aşağı çekince `listProjects` yeniden çağrılır; karta dokununca `/proje/<id>`; yeni proje: alanlar boşken düğme pasif, gönderilen `id` `projectSlug(ad)`, kimlik çakışmasında `-2` ile yeniden dener, köprü doğrulama iletisi alan altında; sınır yanıtında kural sayfası aktif proje adlarıyla açılır, gerekçe boşken "Gerekçeyle aş" pasif, gerekçeyle ikinci istek `overrideReason` taşır; başarıda sayfa kapanır ve detaya gider.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil, golden'lar.
- [ ] **Step 5:** Commit `feat(mobile-ui): projects list and new project sheet`, rapor, push.

### Task 6: Proje detayı ve belge (P3, P4)

**Files:**
- Create: `mobile/lib/presentation/team/project_detail_screen.dart`, `document_screen.dart`, `project_detail_notifier.dart`, `widgets/team_board_card.dart`, `widgets/gate_card.dart`, `widgets/failure_card.dart`, `widgets/event_feed.dart`
- Modify: `lib/app/router.dart` (`/proje/:id`, `/proje/:id/belge`), `mobile/pubspec.yaml` (Markdown gösterici), `lib/l10n/app_tr.arb`
- Test: `mobile/test/presentation/team/project_detail_screen_test.dart`, `document_screen_test.dart`, `project_detail_notifier_test.dart`, golden `P3-calisiyor.png`, `P3-kapsam-karari.png`, `P3-birlestirme-karari.png`, `P3-takildi.png`, `P3-birlestirildi.png`, `P4.png`

**Interfaces (Produces):** `ProjectDetailNotifier` projeyi yükler, akışa abone olur, her `gate`, `result`, `error` olayında ve aşama değişen ilk olayda projeyi yeniden okur; durum: `project`, `events` (globalId sıralı, yinelemesiz), `connection` (`live` / `reconnecting`), `busyAction`.

- [ ] **Step 1: Başarısız testler:** takım kartı dört rolü `teamBoard` çıktısıyla gösterir; `kapsam` kapısında kart başlığı, öneri satırı, "Belgeyi oku" işin `result`'unu P4'te açar; "Onayla" tek `decide(approve: true)` gönderir, hızlı çift dokunmada da tek; gateway `Rejected` (409) dönerse hata gösterilmez, proje yeniden okunur; "Reddet" gerekçe sayfası açar, boşken pasif, gönderilen `note` gerekçe; birleştirme kapısında "Doğrulama: geçti" / "koşulmadı"; takıldı kartı hata metni ve "Yeniden dene" → `retry`; akış aşama başlıklarıyla, 200 olayla kaydırılabilir; yeni olay en alttayken alta kayar, yukarıdayken "Yeni olaylar ↓" çipi; bilinmeyen ajan ve olay türü satır olarak görünür; bağlantı `reconnecting` iken şerit; menüde "İşi iptal et" yalnız süren iş varken, onaydan sonra `cancel`; "Projeyi kaldır" onaydan sonra `archiveProject` ve listeye dönüş; `401` → yeniden eşleştir kartı. Belge: Markdown başlık ve liste olarak çizilir, 30 KB metin açılır, kopyala düğmesi panoya yazar ve "Kopyalandı", bağlantı dış tarayıcı köprüsünü çağırır.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil, golden'lar; fark tablosu rapora.
- [ ] **Step 5:** Commit `feat(mobile-ui): project detail with live feed, gates and documents`, rapor, push.

### Task 7: Telefonda uçtan uca

- [ ] **Step 1:** Köprüyü kendi penceresinde başlat; eşleştirme kodunu rapora **yazma**. `flutter build apk --release`; telefon bağlıysa veritabanı yedeğini al (M2 Görev 9'daki yöntem) ve `adb install -r`. Telefon bağlı değilse APK yolunu rapora yaz ve Step 2-3'ü İlyas'a bırak.
- [ ] **Step 2:** Emülatörde ya da bağlı telefonda: Ayarlar → adres → Eşleştir → "Bağlı". Fikirler sekmesindeki M1/M2 verisi yerinde.
- [ ] **Step 3:** Projeler → Yeni proje ("Kronometre", "Başlat, durdur, sıfırla düğmeli basit kronometre.") → akışı izle → kapsam kararını ekrandan ver → birleştirme kapısına kadar bekle; kapıda **karar verme** (İlyas verecek). Ekran görüntülerini `docs/flutter/ekranlar/k3/` altına koy (P1, P3 üç durum, P4, P5).
- [ ] **Step 4:** Rapora yaz: her ekranın görüntüsü ile K3-EKRANLAR farkı, akışta takılan ya da yavaş kalan yer, ilk açılıştan karar kartına kadar geçen süre, telefonda görülen hata metinleri.
- [ ] **Step 5:** Raporu "bitti — İlyas'ın kabulünü bekliyor" yap, commit `docs(mobile): K3 device run`, push.

**İlyas'tan beklenen (rapora yaz):** telefonda eşleştirme; bilgisayardan uzakken gerçek bir fikirle proje açmak; iki kararı telefondan vermek; ekranları profesyonel bulup bulmadığını söylemek (bulmazsa Figma).
