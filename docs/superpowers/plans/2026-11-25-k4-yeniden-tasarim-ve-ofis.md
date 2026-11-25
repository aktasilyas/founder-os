# K4 Yeniden Tasarım ve Ofis Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** K3 ekranları Figma'daki D çerçevelerine göre yeniden yazılır (önceki tasarım diliyle uyumlu, ham araç adları yerine insan diliyle), "Bugün" sekmesi çalışan bir ofis görünümü olur: ekibin kim olduğu, kimin ne yaptığı ve İlyas'tan ne beklendiği tek ekranda.

**Architecture:** Davranış (köprü istemcisi, akış, karar eylemleri, hata eşlemeleri) K3'ten aynen kalır; değişen sunum katmanı ve onu besleyen saf türetmelerdir. Yeni türetmeler `domain/team` altında saf Dart fonksiyonlarıdır (etkinlik metni, belge özeti, aşama ilerlemesi, ofis durumu) ve ekranlardan önce test edilir. Ofis sahnesi oyun motoru olmadan, `Stack` içinde konumlanan PNG parçalarıyla çizilir. Köprüye dört küçük ek gelir.

**Tech Stack:** K3 ile aynı. Yeni paket yok (PNG varlıklar `Image.asset` ile).

**Spec:** `docs/flutter/D-EKRANLAR.md` (ölçüler, metinler, türetme kuralları) ve `docs/flutter/ekranlar/d/*.png` (Figma'dan alınmış görüntüler; çelişkide görüntü geçerli). Ofis parçaları: `docs/flutter/ofis/parcalar/` ve `docs/flutter/OFIS.md`. Kurallar: `mobile/AGENTS.md` (§15 güncellendi), `bridge/AGENTS.md`. K3 raporu: `docs/superpowers/reports/2026-11-25-k3-mobil-kumanda-rapor.md`.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü geçerlidir. Rapor: `docs/superpowers/reports/2026-11-25-k4-yeniden-tasarim-ve-ofis-rapor.md`; her görevden sonra güncelle, commit et, push et.
- Köprü görevi `bridge/` içinde üç komut, mobil görevler `mobile/` içinde beş komut yeşilken biter (K3 ile aynı komutlar).
- K3'ün davranış testleri silinmez; ekran yapısı değiştiği için bulucuları (finder) güncellenir. Silinen her test rapora nedeniyle yazılır. K3'ün `P*.png` golden'ları silinir, yerlerine `D*.png` gelir.
- Fikirler sekmesi, `domain/ideas`, `domain/brief`, Drift şeması, `bridge/roles/`, `bridge/templates/`, `src/` ve `docs/flutter/ofis/parcalar/` değiştirilmez. Telefondaki veri korunur (`adb install -r`).
- Yeni renk, yazı stili ve paket eklenmez. Metinler `D-EKRANLAR.md`'deki kesin metinlerdir ve `app_tr.arb`'ye girer; belgede olmayan bir metin gerekirse rapora "yeni metin" olarak yazılır.
- Ekranda köprünün ham araç metni (`WebSearch: …`, `Read: …`) yalnız `activityText` tanımadığında görünür.
- Her D çerçevesi için 390 × 844 golden (`test/goldens/D1.png` … `D10.png` ve durum türevleri). Golden üretildikten sonra ilgili `docs/flutter/ekranlar/d/` görüntüsüyle yan yana bakılır; farklar rapora "çerçeve · fark · neden" tablosuyla yazılır.
- Onay, ret, yeniden deneme, iptal ve kaldırma yalnız kullanıcı dokunuşuyla gönderilir (§15.4).

## Review Focus

1. **Beklenmeyen belge biçimi:** kapsam ya da inceleme belgesinde beklenen başlık yoksa, başlık farklı yazılmışsa (`##Öneri`, `## Öneri:`, büyük-küçük harf) ya da belge boşsa karar kartı özet kutusuz çizilir, düğmeler çalışır; hiçbir durumda istisna atılmaz. Test: Görev 2, 5.
2. **Tanınmayan olay metni:** `activityText` bilinmeyen araç, boş metin, çok uzun metin ve iki nokta içermeyen `tool` metninde köprünün metnini (en çok 80 karakter) döndürür; boş dönmez. Test: Görev 2.
3. **Küçük ve büyük ekran:** ofis sahnesi 320 dp genişlikte ve 2.0 metin ölçeğinde taşmaz; karakterler ve balon sahne içinde kalır, durum satırı sarar. Test: Görev 6.
4. **Odak projenin değişmesi:** ofis açıkken bir proje biter ve diğeri başlarsa sahne yeni projeye geçer; eski projenin akış aboneliği kapanır (açık bağlantı sayısı 1'i geçmez). Test: Görev 6.
5. **Eksik varlık:** bir karakter görseli yüklenemezse (bilinmeyen rol, eksik dosya) o yer boş kalır ya da baş harfli daire çizilir; ekran çökmez. Test: Görev 3.
6. **Hiç proje yokken ve köprü yokken Bugün:** boş, ayarsız, ulaşılamıyor ve geçersiz belirteç durumlarının her biri kendi iletisini ve düğmesini gösterir; ofis kartı yanıltıcı "çalışıyor" göstermez. Test: Görev 6.

---

### Task 1: Köprü ekleri

**Files:**
- Modify: `bridge/src/FounderOs.Bridge/Api/Contracts.cs`, `Api/ProjectEndpoints.cs`, `Api/JobEndpoints.cs`, `Program.cs` (health), `Application/IJobStore.cs`, `Infrastructure/SqliteJobStore.cs`, `Application/JobWorker.cs` (`SaveWipAsync`), `bridge/README.md`
- Test: `tests/.../Api/ProjectEndpointsTests.cs`, `Api/JobEndpointsTests.cs`, `Application/JobWorkerTests.cs`, `Infrastructure/SqliteJobStoreTests.cs`

**Interfaces (Produces):**

| Değişiklik | Sözleşme |
|---|---|
| Proje özeti ve ayrıntısı | ek alan `lastActivity`: `{"agent","type","text","ts","stage"}` ya da `null`; projenin `message` türü dışındaki son olayı |
| `GET /api/health` | `{"status":"ok","activeProjectLimit":2}` (sayı `ProjectLimits` sabitinden) |
| `POST /api/projects` kimlik çakışması | `409 {"error":"Bu kimlikle bir proje zaten var.","rule":"projectIdTaken"}` |
| `develop` düşünce ya da iptal edilince | yarım iş dalda `wip:` commit'iyle saklanır ve **dalda kalınır** (`main`'e dönülmez); `retry` yeni dalı yine `main`'den açar. K2b raporundaki ertelenmiş bulguyu kapatır |

- [ ] **Step 1: Başarısız testler:** `lastActivity` son `tool` olayını verir, `message` olayını atlar, hiç olay yoksa `null`, alanları ve `stage` doğru; health yanıtında `activeProjectLimit == 2`; çakışmada `rule`; `develop` çıkış kodu 1 → dal geliştirme dalı, `main`'de izlenmeyen dosya yok, ardından `retry` yeni dal açar ve çalışır (gerçek git ile, dalda `.gitignore` ekleyip yok sayılan dosya üreten senaryo).
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. README'yi güncelle.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): last activity, limit in health, rule code, wip stays on branch`, rapor, push.

### Task 2: Türetmeler (saf Dart)

**Files:**
- Create: `mobile/lib/domain/team/stage_progress.dart`, `activity_text.dart`, `doc_summary.dart`, `feed_highlights.dart`, `office_state.dart`
- Modify: `mobile/lib/domain/team/team_project.dart`, `team_decoding.dart` (`lastActivity`), `team_board.dart` (durum adları D3'e göre)
- Test: `mobile/test/domain/team/` altında her dosya için bir test dosyası

**Interfaces (Produces):**

```dart
class StageProgress { final int done; final int current; final TeamPhase phase; String captionKey; }
StageProgress stageProgress(TeamProjectSummary p);            // D-EKRANLAR "Aşama çubuğu"

enum ActivityTense { past, present }
class ActivityText { final ActivityKind kind; final String? arg; }   // metin l10n'da üretilir
ActivityText activityText(TeamEvent e, {ActivityTense tense = ActivityTense.past});

enum Recommendation { go, noGo, unclear }
enum Verdict { mergeable, needsFix }
class ScopeSummary { Recommendation? recommendation; List<String> scope; String? firstFeature; }
class MergeSummary { Verdict? verdict; bool? verifyPassed; List<String> built; String? finding; }
ScopeSummary scopeSummary(String? scopeMarkdown);
MergeSummary mergeSummary({String? reviewMarkdown, String? developMarkdown, bool? verifyPassed});
List<String> sectionItems(String markdown, String heading, {int max = 3}); // başlık altındaki madde ya da satırlar

List<TeamEvent> feedHighlights(TeamProject p, List<TeamEvent> events, {int max = 6}); // yeni → eski

enum Pose { working, done, stuck, waiting }
class DeskState { final String role; final Pose pose; final ActivityText? bubble; final bool waitingBubble; }
enum OfficeMood { agentWorking, bridgeWorking, awaitingDecision, stuck, idle }
class OfficeState { final String? focusProjectId; final OfficeMood mood; final String? activeRole; final List<DeskState> desks; }
String? focusProjectId(List<TeamProjectSummary> projects);     // D-EKRANLAR "Odak proje"
OfficeState officeState(TeamProject? focus, List<TeamEvent> events);
```

`ActivityKind`, `D-EKRANLAR.md` "İnsan diliyle etkinlik" tablosundaki her satır için bir değerdir (`webSearch`, `webFetch`, `fileRead`, `fileWrite`, `fileEdit`, `fileSearch`, `testsRun`, `analyzeRun`, `projectCreated`, `packagesFetched`, `codeFormatted`, `commandRun`, `denied`, `testsPassed`, `testsFailed`, `analyzePassed`, `analyzeFailed`, `stageFinished`, `awaitingGate`, `userApproved`, `userRejected`, `raw`). Domain Türkçe cümle kurmaz; cümleyi sunum katmanı l10n ile üretir.

- [ ] **Step 1: Başarısız testler** (tablo güdümlü): `stageProgress` beş evre × altı aşama. `activityText`: tablodaki her satır için en az bir örnek (K1-K3 raporlarındaki ve `bridge/spike/samples/` içindeki gerçek olay metinleriyle); `WebFetch` adresinden alan adı; yoldan dosya adı (Windows ve POSIX ayırıcı); Review Focus 2'deki dört girdi. `scopeSummary` / `mergeSummary`: `bridge/roles/` biçimine uyan örnek belge; Review Focus 1'deki başlık türevleri; kalın yazılmış (`**Öneri: go**`) öneri; 5 maddeli listeden ilk 3; "Bulgu yok" → `finding == null`; boş ve `null` belge. `feedHighlights`: 30 olaylı örnekten en çok 6, koşan işin son `tool` olayı ilk sırada, `message` ve ara `tool` olayları yok. `focusProjectId` ve `officeState`: D-EKRANLAR'daki poz ve durum tablolarının her satırı; `verify` koşarken `bridgeWorking` ve hiçbir masa `working` değil; odak yokken dört masa `done`, `mood == idle`.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. Domain saflık denetimi (`grep`) temiz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(mobile-domain): activity text, document summaries, stage progress, office state`, rapor, push.

### Task 3: Varlıklar ve ortak parçalar

**Files:**
- Create: `mobile/assets/office/` (`docs/flutter/ofis/parcalar/` içindeki 21 PNG'nin kopyası), `mobile/lib/presentation/team/widgets/agent_avatar.dart`, `stage_segments.dart`, `phase_tag.dart`, `mobile/lib/presentation/team/activity_l10n.dart`
- Modify: `mobile/pubspec.yaml` (`assets/office/`), `lib/l10n/app_tr.arb`, `lib/presentation/team/team_text.dart`
- Test: `mobile/test/presentation/team/widgets/agent_avatar_test.dart`, `stage_segments_test.dart`, `activity_l10n_test.dart`; golden `D-parcalar.png` (dört avatar boyutu, beş evre için aşama çubuğu, beş etiket)

**Interfaces (Produces):**

```dart
class AgentAvatar extends StatelessWidget { const AgentAvatar({required this.agent, required this.size, this.dimmed = false}); }
class StageSegments extends StatelessWidget { const StageSegments({required this.progress}); }
class PhaseTag extends StatelessWidget { const PhaseTag({required this.project, this.detailed = false}); }
String activitySentence(AppLocalizations l, ActivityText a, {String? role}); // role verilirse "Geliştirici …" ile başlar
```

- [ ] **Step 1: Başarısız testler:** her rol için avatar görseli ve zemin rengi; köprü "K", kullanıcı baş harfleri, bilinmeyen ajan adının ilk harfi; görsel yüklenemezse baş harfe düşer (Review Focus 5); `Semantics` etiketleri; aşama çubuğu parça renkleri ve yazısı beş evrede; `activitySentence` her `ActivityKind` için geçmiş ve şimdiki zaman metni, `role` ile ve `role`'süz.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. Varlıkları kopyala (dosyalar değiştirilmeden).
- [ ] **Step 4:** Yeşil, golden üretildi.
- [ ] **Step 5:** Commit `feat(mobile-ui): office assets, agent avatar, stage segments, activity sentences`, rapor, push.

### Task 4: Projeler ve yeni proje (D2, D8)

**Files:**
- Modify: `mobile/lib/presentation/team/projects_screen.dart`, `new_project_sheet.dart`, `widgets/project_card.dart`, `team_providers.dart`
- Test: `mobile/test/presentation/team/projects_screen_test.dart`, `new_project_sheet_test.dart`; golden `D2.png`, `D2-bos.png`, `D2-ulasilamadi.png`, `D8.png`, `D8-sinir.png`

- [ ] **Step 1: Başarısız testler:** dört grup D-EKRANLAR sırasıyla, boş grup yok, sayı etiketleri; kartta son durum satırı (`lastActivity` → cümle, avatar), aşama çubuğu, alt satır; "Aktif n/2" köprünün sınırıyla; "Yeni proje" düğmesi sayfayı açar; sayfa: açıklama metni, avatar satırı, "Ekibe ver"; çakışma `rule: projectIdTaken` ile tanınır (iletinin metnine bakılmaz); proje oluşunca liste kendiliğinden yenilenir (K3 ertelenmiş bulgusu); K3'ün hata, sınır ve kimlik testleri geçer.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil, golden'lar; fark tablosu.
- [ ] **Step 5:** Commit `feat(mobile-ui): redesigned projects list and new project sheet`, rapor, push.

### Task 5: Proje detayı, belge ve tüm adımlar (D3-D7, D10)

**Files:**
- Create: `mobile/lib/presentation/team/all_steps_screen.dart`, `widgets/now_card.dart`, `widgets/team_strip.dart`, `widgets/decision_card.dart`, `widgets/documents_card.dart`, `widgets/highlight_feed.dart`
- Modify: `project_detail_screen.dart`, `document_screen.dart`, `widgets/failure_card.dart`, `lib/app/router.dart` (`/proje/:id/adimlar`); `widgets/gate_card.dart`, `widgets/team_board_card.dart`, `widgets/event_feed.dart` kaldırılır ya da yenilerine dönüşür
- Test: `mobile/test/presentation/team/project_detail_screen_test.dart`, `all_steps_screen_test.dart`, `document_screen_test.dart`; golden `D3.png`, `D4.png`, `D5.png`, `D6.png`, `D7.png`, `D10.png`, `D3-birlestirildi.png`, `D3-durduruldu.png`, `D4-ozetsiz.png`

- [ ] **Step 1: Başarısız testler:** D3: "Şu an" kartı rol ve şimdiki etkinlikle, köprü koşarken "Köprü çalışıyor"; takım şeridinde beş durum metni; akış en çok 6 satır ve "Tüm adımlar (N)" → adımlar ekranı; belgeli satır D7'yi açar. D4: başlık, öneri etiketi (üç değer), özet kutusu, "tamamını oku", belgeler kartı, eylem çubuğu; özet çıkmazsa kutu yok (Review Focus 1). D5: hüküm etiketi, doğrulama etiketi ("Geçti" / "Koşulmadı"), "Yazılan", bulgu satırı, "Birleştir". D6: hata başlığı ve gövdesi, "Hata ayrıntısını gör", "Yeniden dene", "Projeyi durdur" onay ister ve `archiveProject` çağırır. D7: üst bilgi, öneri etiketi, Markdown stilleri, kopyala. D10: aşamalar yeni → eski, adım sayısı etiketleri, reddedilen satır soluk, belgeli satır D7'yi açar. K3'ün çift dokunma, 409, ret gerekçesi, iptal, yeniden bağlanma, `401` testleri geçer.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil, golden'lar; fark tablosu.
- [ ] **Step 5:** Commit `feat(mobile-ui): redesigned project detail, decisions, documents and all steps`, rapor, push.

### Task 6: Bugün (ofis) ve Ayarlar (D1, D9)

**Files:**
- Create: `mobile/lib/presentation/today/today_screen.dart`, `today_notifier.dart`, `widgets/office_scene.dart`, `widgets/office_layout.dart`, `widgets/office_status_row.dart`, `widgets/pending_decision_card.dart`, `widgets/active_project_card.dart`
- Modify: `lib/app/router.dart` (`/bugun`), `lib/presentation/settings/settings_screen.dart`, `lib/l10n/app_tr.arb`
- Test: `mobile/test/presentation/today/today_screen_test.dart`, `office_scene_test.dart`, `today_notifier_test.dart`, `mobile/test/presentation/settings/settings_screen_test.dart`; golden `D1.png`, `D1-karar-bekliyor.png`, `D1-takildi.png`, `D1-bosta.png`, `D1-kopru-yok.png`, `D1-320dp.png`, `D9.png`, `D9-ulasilamadi.png`, `D9-eslesmemis.png`

**Interfaces (Produces):**

```dart
class OfficeSlot { final String role; final double x; final double y; }   // W'nin kesri
abstract final class OfficeLayout {
  static const double sceneAspect = 286 / 350;
  static const double roomWidth = 0.9026, roomLeft = 0.0486, roomTop = -0.12, characterWidth = 0.288, footLine = 0.86;
  static const List<OfficeSlot> slots = [/* D-EKRANLAR tablosu */];
}
class OfficeScene extends StatelessWidget { const OfficeScene({required this.state, required this.bubbleText}); }
```

`TodayNotifier`: proje listesini yükler, `focusProjectId` ile odak projeyi seçer, onun ayrıntısını ve akışını dinler, `officeState` üretir; odak değişince eski aboneliği kapatır; ekran görünürken listeyi 15 saniyede bir yeniden okur, görünmezken durur.

- [ ] **Step 1: Başarısız testler:** sahnede oda ve dört karakter `OfficeLayout` kesirleriyle konumlanır (390 dp'de piksel konumları D-EKRANLAR tablosundan hesaplanır), çizim sırası y'ye göre; her poz doğru görseli seçer; balon çalışan ya da bekleyen karakterin üstünde ve sahne sınırları içinde; durum satırının beş durumu; karta dokununca odak projeye gider; "Senden beklenen" kartı metni (önerili ve önerisiz) ve "Kararı ver"; aktif proje kartı; "Aktif n/2"; Review Focus 3, 4 ve 6; `disableAnimations` doğruyken döngü yok. Ayarlar: dört bağlantı durumu kartı, düğme metinleri, K3'ün eşleştirme testleri geçer.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil, golden'lar; fark tablosu.
- [ ] **Step 5:** Commit `feat(mobile-ui): today screen with office scene, redesigned settings`, rapor, push.

### Task 7: Telefonda koşu

- [ ] **Step 1:** Köprüyü başlat. `flutter build apk --release`; telefon bağlıysa veritabanı yedeği ve `adb install -r`; değilse APK yolunu rapora yaz.
- [ ] **Step 2:** Emülatörde ya da telefonda yeni bir proje aç ("Alışveriş Listesi", "Ürün ekle, işaretle, sil; liste cihazda kalsın."). Bugün ekranında ofisin aşamalarla birlikte değiştiğini izle: araştırmacı çalışıyor → şef çalışıyor → şef seni bekliyor. Kapsam kararını ekrandan ver; birleştirme kapısında **karar verme** (İlyas verecek).
- [ ] **Step 3:** Ekran görüntülerini `docs/flutter/ekranlar/d/cihaz/` altına koy: D1 (çalışıyor ve karar bekliyor), D2, D3, D4, D5, D10.
- [ ] **Step 4:** Rapora yaz: fark tablosunun son hâli, ham görünen (çevrilemeyen) olay metinleri tam metinleriyle, özet kutusunun çıkmadığı belgeler ve nedeni, ofiste yanlış poz ya da gecikme gözlemi.
- [ ] **Step 5:** Raporu "bitti — İlyas'ın kabulünü bekliyor" yap, commit `docs(mobile): K4 device run`, push.

**İlyas'tan beklenen (rapora yaz):** telefonda yeni görünümü denemek; ofis ve ekranların beğenilip beğenilmediği; geliştiricinin "bekliyor" pozundaki endişeli yüz için yeniden çizim istenip istenmediği.
