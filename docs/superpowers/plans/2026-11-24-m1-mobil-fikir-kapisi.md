# Founder OS Mobil M1: Fikir Kapısı Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** İlyas'ın Android telefonunda fikir yakalayan, 24 saat ve tek araştırma kuralını kural sayfasıyla uygulayan, kararı kaydeden ve verisi yalnızca cihazda duran Flutter uygulamasının ilk dilimi.

**Architecture:** `mobile/` altında Clean Architecture. Domain saf Dart'tır ve web'deki `src/domain/ideas.ts` dosyasının satır satır taşımasıdır. Veri katmanı Drift ile SQLite kullanır; şema web şemasının `suggestions` dışındaki kısmıdır, aynı CHECK kısıtları ve tetikleyicilerle. Depo arayüzü domain'de, gerçeklemesi data'da durur ve `app/` içinde Riverpod provider'ına bağlanır; ekranlar yalnızca arayüzü görür.

**Tech Stack:** Flutter 3.47 / Dart 3.13 (kanal değişmez), flutter_riverpod (kod üretimi yok), drift + drift_flutter (sqlite3 3.x), go_router, flutter_localizations + intl, uuid, flutter_lucide, Plus Jakarta Sans gömülü.

**Spec:** `docs/flutter/KAPSAM.md` (onaylı; §0, §2 A ve C, §4.1, §6 M1 satırı, §7), `docs/flutter/KURALLAR.md`, `docs/flutter/TASARIM.md`. Ekranlar: Figma `mKBkVjVj1L3Snc8WACw0YW`, sayfa `Mobil v1`, ya da `docs/flutter/ekranlar/` altındaki PNG'ler. Davranışın referansı web kodudur: `src/domain/ideas.ts`, `src/services/ideas.ts`, `src/db/schema.ts`, `drizzle/0000_*.sql`, `drizzle/0001_*.sql`, `src/ui/messages.tr.ts` ve testleri.

## Global Constraints

- Kök `AGENTS.md` (çalışma protokolü, oturum ve bağlam kuralı) ve `docs/flutter/KURALLAR.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-24-m1-mobil-fikir-kapisi-rapor.md`; her görevden sonra Kaldığı yer satırı güncellenir, commit ve push edilir.
- Bir görev, `mobile/` içinde şu beşi yeşilken biter: `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `bash tool/audit.sh`, `flutter build apk --debug`.
- Web kodu (`src/`, `drizzle/`) yalnızca okunur. Web donduruldu; mobilde bir kural webden farklı olursa `docs/flutter/web-farklari.md` dosyasına yazılır (dosya ilk fark çıkınca oluşturulur).
- Sınırlar yalnızca `Limits` içinde: 1 araştırma, 2 aktif proje, 24 saat, 7 gün.
- Zaman: veritabanında UTC milisaniye tamsayı (`INTEGER` + `UtcMillisConverter`). Domain ve data `DateTime.now()` çağırmaz; tek saat kaynağı `Clock`. Saatli damgalar ekranda yerel saatle, yalnız tarihli alanlar (yeniden bakma tarihi) UTC gün bileşenleriyle gösterilir (web A3 kararı).
- Yerel kullanıcı kimliği `local`, adı boş metin. Selam: ad boşsa "Merhaba". M1'de ad girme yeri yok (Ayarlar M4).
- Olay tipleri ve payload'ları web ile aynıdır: `idea.captured {title, importance}`, `idea.importance_set {importance}`, `research.started {}`, `limit.overridden {rule, reason}`, `idea.decided {verdict, decisionId}`, `idea.reopened {reason}`. `actor` her zaman `user`.
- Arayüz metinleri `lib/l10n/app_tr.arb` içindedir. Görev 5'teki metinler başlangıçtır; Figma'daki metin farklıysa Figma geçerlidir ve fark rapora yazılır. Tek bilinçli fark: `TASARIM.md` "Metin farkları".
- Paketler: Görev 1'de `flutter_riverpod`, `go_router`, `intl`, `meta`, `collection`, `flutter_localizations`; Görev 3'te `drift`, `drift_flutter`, `drift_dev` (dev), `build_runner` (dev); Görev 4'te `uuid`; Görev 5'te `flutter_lucide`. Başka paket yok. Sürüm aralıklarını `flutter pub add` çözer; çözülen sürümler rapora yazılır. `drift` en az 2.32 ve `sqlite3` 3.x olmalıdır (Windows'ta `flutter test` ek DLL istemesin diye); değilse görev "takıldı".
- Ana manifestte `INTERNET` izni yok.
- Ekran görevleri (6, 7, 8) ilgili Figma çerçevesine ya da `docs/flutter/ekranlar/` altındaki PNG'sine bakılmadan yazılmaz. İkisine de erişilemiyorsa görev "takıldı" olur (Figma bağlantısı ayda 20 çağrıyla sınırlı olabilir; `ACIK-KONULAR.md` A17).
- Ekranda görünen her ekran için `test/goldens/` altında 390 × 844 mantıksal boyutta (piksel oranı 2) bir golden görüntü üretilir ve commit edilir. Mimar arayüzü bu görüntülerden denetler.

## Review Focus

1. **Boş ya da uzun başlık:** yalnız boşluktan oluşan ya da 120 karakteri aşan başlık hiçbir yoldan satır yazdırmaz; yakalama sayfasında "Havuza at" pasif kalır. Testler: Görev 4 (depo), Görev 6 (sayfa).
2. **Çift dokunma:** "Araştırmaya al" aynı anda iki kez çağrılırsa yalnızca biri geçer, tek `research.started` yazılır, ikincisi hata verir ve ekran çökmez. Test: Görev 4.
3. **Saat sınırı:** havuza gireli 23 saat 59 dakika olan fikirde çip "1 sa sonra" der; tam 24. saatte çip kaybolur ve K4 kalkar. Testler: Görev 2 (`cooldownHoursLeft`), Görev 6 (çip).
4. **Kapatıp açma:** dosya tabanlı veritabanı kapatılıp yeniden açılınca fikirler ve olaylar yerinde durur, yerel kullanıcı ikinci kez eklenmez. Test: Görev 3.
5. **K1 aşıldıktan sonra iki araştırma:** gerekçeyle ikinci fikir araştırmaya alınınca Fikirler ekranı iki odak kartı ve "2/1" sayacı gösterir; hiçbiri kaybolmaz. Test: Görev 6.

---

### Task 1: Proje iskeleti, yazı tipi ve kural denetimi

**Files:**
- Create: `mobile/` (`flutter create` çıktısı), `mobile/AGENTS.md`, `mobile/l10n.yaml`, `mobile/tool/audit.sh`, `mobile/assets/fonts/PlusJakartaSans-Regular.ttf`, `-Medium.ttf`, `-SemiBold.ttf`, `-Bold.ttf`, `mobile/assets/fonts/OFL.txt`, `mobile/lib/l10n/app_tr.arb`, `mobile/lib/app/app.dart`, `mobile/test/app_smoke_test.dart`
- Modify: `mobile/pubspec.yaml`, `mobile/analysis_options.yaml`, `mobile/lib/main.dart`, `mobile/android/app/src/main/AndroidManifest.xml` (`android:label="Founder OS"`)

**Interfaces:**
- Produces: paket adı `founder_os` (içe aktarmalar `package:founder_os/...`), uygulama kimliği `com.aktasilyas.founder_os`; `FounderOsApp` (Görev 6'da router'a geçer); `AppLocalizations` (`lib/l10n/` altında üretilir, commit edilir); `bash tool/audit.sh`.

- [ ] **Step 1: Projeyi oluştur**

Repo kökünde: `flutter create --org com.aktasilyas --project-name founder_os --platforms android --empty mobile`. Beklenen: `mobile/pubspec.yaml` var, `mobile/android/app/src/main/AndroidManifest.xml` içinde `INTERNET` yok.

- [ ] **Step 2: Paketleri ve ayarları ekle**

`flutter pub add flutter_riverpod go_router intl meta collection` ve `flutter pub add flutter_localizations --sdk=flutter`. `pubspec.yaml`: `environment.sdk: ^3.13.0`, `environment.flutter: ">=3.47.0"`; `flutter.generate: true`; `PlusJakartaSans` ailesi dört dosyayla, ağırlıklar 400, 500, 600, 700. `l10n.yaml`: `arb-dir: lib/l10n`, `template-arb-file: app_tr.arb`, `output-localization-file: app_localizations.dart`, `nullable-getter: false`. `app_tr.arb` şimdilik yalnızca `"@@locale": "tr"` ve `"appName": "Founder OS"` içerir. `analysis_options.yaml`: `flutter_lints` üstüne `always_use_package_imports`, `avoid_print`, `prefer_single_quotes`, `unawaited_futures`, `prefer_final_locals`; `analyzer.language`: `strict-casts: true`, `strict-raw-types: true`.

- [ ] **Step 3: Yazı tipini göm**

Dört statik TTF (Regular, Medium, SemiBold, Bold) ve `OFL.txt` `assets/fonts/` altına. Kaynak: Google Fonts indirme paketindeki `static/` klasörü ya da tasarımcının deposu `tokotype/PlusJakartaSans`. Değişken yazı tipi (`[wght]` adlı dosya) kullanılmaz. Raporda kaynak adresi ve dört dosyanın SHA-256 özeti yazılır.

- [ ] **Step 4: Kuralları ve denetim betiğini koy**

`docs/flutter/KURALLAR.md` olduğu gibi `mobile/AGENTS.md` olarak kopyalanır. `tool/audit.sh`, KURALLAR'daki her "Denetim" komutunu çalıştırır (§3 tablo ve ek kurallar 1, 5; §7.2, §7.6; §9.2; §10.2; §11.5, §11.6; §14.1). Markdown tablosundaki `\|` betikte `|` olarak yazılır. Türkçe karakter denetimi yorum satırlarını atlar. Her bulgu kuralın adıyla yazdırılır; bulgu varsa betik 1 ile, yoksa 0 ile çıkar. `lib/app/` içindeki `DateTime.now()` serbesttir.

- [ ] **Step 5: Duman testini yaz ve geçir**

```dart
testWidgets('uygulama açılır ve adını gösterir', (tester) async {
  await tester.pumpWidget(const FounderOsApp());
  await tester.pumpAndSettle();
  expect(find.text('Founder OS'), findsOneWidget);
});
```

`FounderOsApp`: `MaterialApp`, `locale: Locale('tr')`, `supportedLocales: [Locale('tr')]`, `AppLocalizations.localizationsDelegates`, ana sayfada `appName`. `main.dart`: `runApp(const FounderOsApp())` (Görev 6'da değişir).

- [ ] **Step 6: Denetimin kırmızı ve yeşil olduğunu gör**

Geçici `lib/domain/_deneme.dart` içine `import 'package:flutter/material.dart';` yaz → `bash tool/audit.sh` 1 ile çıkar ve satırı yazdırır. Dosyayı sil → 0 ile çıkar.

- [ ] **Step 7: Doğrula ve commit et**

Global Constraints'teki beş komut yeşil; `grep -n "android.permission.INTERNET" android/app/src/main/AndroidManifest.xml` boş. Rapor dosyası oluşturulur (bölümler kök `AGENTS.md` sırasıyla). Commit: `chore(mobile): scaffold flutter app with fonts, l10n and rules audit`.

---

### Task 2: Domain: fikir kuralları (web taşıması)

**Files:**
- Create: `mobile/lib/domain/common/clock.dart`, `mobile/lib/domain/ideas/limits.dart`, `idea_status.dart`, `violation.dart`, `gate.dart`, `idea_rules.dart`
- Test: `mobile/test/domain/ideas/idea_rules_test.dart`

**Interfaces:**
- Produces:
  - `abstract interface class Clock { DateTime now(); }` (UTC döner)
  - `abstract final class Limits { static const int maxResearching = 1, maxActiveProjects = 2, cooldownHours = 24, staleDays = 7; }`
  - `enum IdeaStatus { pool, researching, go, noGo, parked }`: `String get dbValue` (`pool`, `researching`, `go`, `no_go`, `parked`), `static IdeaStatus fromDb(String)`, `bool get isDecided`
  - `enum Verdict { go, noGo, parked }`: `dbValue` (`go`, `no_go`, `parked`), `IdeaAction get action`
  - `enum IdeaAction { startResearch, decideGo, decideNoGo, decidePark, reopen }`
  - `enum Importance { low(1), medium(2), high(3) }`: `final int value`, `static Importance fromValue(int)`
  - `sealed class Violation { String get rule; }` ve `final class K1Violation(String researchingIdeaId)`, `K2Violation(int activeCount)`, `K3Violation()`, `K4Violation(int hoursLeft)`, `K5Violation(String projectId, int? daysSinceEvidence)`; hepsi `const` kurucu, değer eşitliği, okunur `toString`
  - `sealed class Gate`; `GatePassed(List<Violation> overridden)`, `GateBlocked(List<Violation> violations)`; değer eşitliği (`ListEquality`)
  - `final class IdeaFact({required String id, required IdeaStatus status, required DateTime pooledAt})`
  - `final class ActiveProjectFact({required String id, required DateTime activatedAt, required DateTime? lastEvidencedCloseAt})`
  - `int cooldownHoursLeft(DateTime pooledAt, DateTime now)`: kalan saat, yukarı yuvarlanır, en az 0
  - `Gate canStartResearch(IdeaFact idea, List<IdeaFact> ideas, List<ActiveProjectFact> activeProjects, DateTime now, {String? overrideReason})`
  - `Gate canDecideGo(bool hasAcceptedBrief, {String? overrideReason})`
  - `Gate canActivateProject(List<ActiveProjectFact> activeProjects, {String? overrideReason})`
  - `IdeaStatus? nextIdeaStatus(IdeaStatus status, IdeaAction action)`

- [ ] **Step 1: Başarısız testleri yaz**

Web'deki `src/domain/ideas.test.ts` dosyasının 25 durumu aynı Türkçe adlarla, artı `cooldownHoursLeft` tablosu:

```dart
const h = Duration(hours: 1);
const d = Duration(days: 1);
final now = DateTime.utc(2026, 12, 1, 12);
DateTime ago(Duration x) => now.subtract(x);
IdeaFact idea(String id, {IdeaStatus status = IdeaStatus.pool, Duration age = const Duration(days: 2)}) =>
    IdeaFact(id: id, status: status, pooledAt: ago(age));
ActiveProjectFact project({String id = 'p1', Duration active = const Duration(days: 8), Duration? sinceEvidence = const Duration(days: 1)}) =>
    ActiveProjectFact(id: id, activatedAt: ago(active), lastEvidencedCloseAt: sinceEvidence == null ? null : ago(sinceEvidence));

void main() {
  group('canStartResearch', () {
    test('kural ihlali yoksa geçer', () {
      expect(canStartResearch(idea('a'), [idea('a')], [project()], now), const GatePassed([]));
    });
    test('K1: başka fikir araştırmada', () {
      expect(canStartResearch(idea('a'), [idea('a'), idea('b', status: IdeaStatus.researching)], [], now),
          const GateBlocked([K1Violation('b')]));
    });
    test('K4: 23 saat önce havuza girdi, 1 saat kaldı', () {
      expect(canStartResearch(idea('a', age: h * 23), [], [], now), const GateBlocked([K4Violation(1)]));
    });
    test('K4: tam 24 saatte geçer', () {
      expect(canStartResearch(idea('a', age: h * 24), [], [], now), isA<GatePassed>());
    });
    for (final (name, p, expected) in [
      ('8 günlük proje, son kanıt 8 gün önce', project(sinceEvidence: d * 8), [const K5Violation('p1', 8)]),
      ('8 günlük proje, hiç kanıt yok', project(sinceEvidence: null), [const K5Violation('p1', null)]),
      ('8 günlük proje, son kanıt 6 gün önce', project(sinceEvidence: d * 6), <Violation>[]),
      ('6 günlük proje, hiç kanıt yok', project(active: d * 6, sinceEvidence: null), <Violation>[]),
    ]) {
      test('K5: $name', () {
        final r = canStartResearch(idea('a'), [], [p], now);
        expect(r is GateBlocked ? r.violations : <Violation>[], expected);
      });
    }
    test('ihlaller kural sırasıyla birlikte döner', () {
      final r = canStartResearch(idea('a', age: h), [idea('b', status: IdeaStatus.researching)], [project(sinceEvidence: null)], now);
      expect((r as GateBlocked).violations.map((v) => v.rule), ['K1', 'K4', 'K5']);
    });
    test('gerekçe ihlali istisnaya çevirir; yalnız boşluk çevirmez', () {
      expect(canStartResearch(idea('a', age: h), [], [], now, overrideReason: '   '), isA<GateBlocked>());
      expect(canStartResearch(idea('a', age: h), [], [], now, overrideReason: 'Rakip dün çıktı, beklenemez'),
          const GatePassed([K4Violation(23)]));
    });
  });

  test('canDecideGo: dosya yoksa K3, gerekçeyle aşılır', () {
    expect(canDecideGo(true), const GatePassed([]));
    expect(canDecideGo(false), const GateBlocked([K3Violation()]));
    expect(canDecideGo(false, overrideReason: "Araştırma skill'i henüz yok"), const GatePassed([K3Violation()]));
  });

  test('canActivateProject: iki aktif projede K2', () {
    expect(canActivateProject([project()]), isA<GatePassed>());
    expect(canActivateProject([project(), project(id: 'p2')]), const GateBlocked([K2Violation(2)]));
  });

  for (final (s, a, e) in [
    (IdeaStatus.pool, IdeaAction.startResearch, IdeaStatus.researching),
    (IdeaStatus.pool, IdeaAction.decideNoGo, IdeaStatus.noGo),
    (IdeaStatus.pool, IdeaAction.decidePark, IdeaStatus.parked),
    (IdeaStatus.pool, IdeaAction.decideGo, null),
    (IdeaStatus.pool, IdeaAction.reopen, null),
    (IdeaStatus.researching, IdeaAction.decideGo, IdeaStatus.go),
    (IdeaStatus.researching, IdeaAction.decideNoGo, IdeaStatus.noGo),
    (IdeaStatus.researching, IdeaAction.decidePark, IdeaStatus.parked),
    (IdeaStatus.researching, IdeaAction.startResearch, null),
    (IdeaStatus.noGo, IdeaAction.reopen, IdeaStatus.pool),
    (IdeaStatus.parked, IdeaAction.reopen, IdeaStatus.pool),
    (IdeaStatus.go, IdeaAction.reopen, null),
    (IdeaStatus.go, IdeaAction.startResearch, null),
  ]) {
    test('geçiş: ${s.name} + ${a.name} -> ${e?.name}', () => expect(nextIdeaStatus(s, a), e));
  }

  for (final (age, left) in [
    (Duration.zero, 24), (h, 23), (h * 23 + const Duration(minutes: 59), 1), (h * 24, 0), (h * 30, 0),
  ]) {
    test('cooldownHoursLeft: $age -> $left', () => expect(cooldownHoursLeft(ago(age), now), left));
  }
}
```

- [ ] **Step 2: Testin derlenmediğini ya da düştüğünü gör**

Run: `flutter test test/domain/ideas/idea_rules_test.dart` → FAIL (tanımlar yok).

- [ ] **Step 3: Kodu yaz**

`ideas.ts` satır satır: K1, K4, K5 ihlalleri bu sırayla; K4 kalanı `cooldownHoursLeft` ile; K5'te proje yaşı `staleDays` günü geçmediyse atlanır, son kanıt yoksa `daysSinceEvidence` null, varsa gün tam sayıya aşağı yuvarlanır; gerekçe `trim()` sonrası boş değilse bütün ihlaller `overridden` olur. Geçiş tablosu `TRANSITIONS` ile aynı.

- [ ] **Step 4: Testlerin geçtiğini gör**

Run: `flutter test test/domain/ideas/` → PASS (25 + 5 durum).

- [ ] **Step 5: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-domain): port idea gate rules from web`.

---

### Task 3: Veritabanı: Drift şeması

**Files:**
- Create: `mobile/lib/data/db/converters.dart`, `mobile/lib/data/db/schema.drift`, `mobile/lib/data/db/app_database.dart` (+ üretilen `app_database.g.dart`), `mobile/lib/data/db/open_database.dart`, `mobile/test/support/fixed_clock.dart`, `mobile/test/support/test_database.dart`
- Test: `mobile/test/data/db/schema_test.dart`

**Interfaces:**
- Consumes: `Clock` (Görev 2)
- Produces:
  - `class UtcMillisConverter extends TypeConverter<DateTime, int>`: `toSql` → `value.toUtc().millisecondsSinceEpoch`; `fromSql` → `DateTime.fromMillisecondsSinceEpoch(v, isUtc: true)`
  - `class AppDatabase extends _$AppDatabase { AppDatabase(QueryExecutor e, {required Clock clock}); static const localUserId = 'local'; }`, `schemaVersion` 1; tablolar `users`, `ideas`, `decisions`, `events`; satır sınıfları `UserRow`, `IdeaRow`, `DecisionRow`, `EventRow`
  - `AppDatabase openAppDatabase(Clock clock)`: `drift_flutter`'ın `driftDatabase(name: 'founder_os')` ile
  - Test desteği: `class FixedClock implements Clock { FixedClock(DateTime start); void advance(Duration d); }`; `AppDatabase memoryDatabase(Clock clock)` → `DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true)`

- [ ] **Step 1: Paketleri ekle ve sürümü denetle**

`flutter pub add drift drift_flutter` ve `flutter pub add dev:drift_dev dev:build_runner`. `flutter pub deps --style=compact` çıktısında `drift` 2.32 ya da üstü, `sqlite3` 3.x. Değilse dur ve raporu "takıldı" yap.

- [ ] **Step 2: Başarısız şema testlerini yaz**

Web'deki `src/db/schema.test.ts` durumları (suggestions hariç) aynı adlarla, artı iki yeni durum. Hata eşleyici: `throwsA(predicate<Object>((e) => '$e'.contains(<beklenen>)))`.

```dart
test('ilk açılış: yerel kullanıcıyı bir kez ekler', () async {
  // geçici klasörde aynı dosyayı iki kez aç (NativeDatabase(File(...))), her açılışta bir sorgu çalıştır ve kapat
  // ikinci açılıştan sonra: users satırları == [(id: 'local', name: '')]
});
test('yeniden açılış: fikir ve olay kaydı korunur', () async {
  // dosya veritabanına bir fikir ve bir olay yaz, kapat, yeniden aç: ikisi de okunur
});
// 'ideas reddeder: %s' tablosu, beklenen hata parçasıyla:
//   'önem 4' importance: 4 → 'CHECK'
//   'yalnız boşluk başlık' title: '   ' → 'CHECK'
//   '121 karakter başlık' title: 'a' * 121 → 'CHECK'
//   'karar tarihi olmadan go' status: 'go' → 'CHECK'
//   'başlangıç tarihi olmadan araştırma' status: 'researching' → 'CHECK'
//   'bilinmeyen sahip' ownerId: 'yok' → 'FOREIGN KEY'
test('decisions: hedefsiz, boş gerekçeli ve halefsiz "superseded" kayıt reddedilir', () async {
  // ideaId: null → CHECK; rationale: '  ' → CHECK; status: 'superseded' (supersededBy yok) → CHECK; geçerli kayıt yazılır
});
test('events yalnız eklenir', () async {
  // bir olay ekle; update ve delete 'append-only' ile reddedilir
});
test('zaman UTC milisaniye olarak saklanır', () async {
  final t = DateTime.utc(2026, 12, 1, 12, 0, 0, 123);
  // pooledAt: t ile fikir ekle
  final raw = await db.customSelect('SELECT pooled_at FROM ideas').getSingle();
  expect(raw.read<int>('pooled_at'), t.millisecondsSinceEpoch);
  final row = await db.select(db.ideas).getSingle();
  expect(row.pooledAt, t);
  expect(row.pooledAt.isUtc, isTrue);
});
```

- [ ] **Step 3: Testin düştüğünü gör**

Run: `flutter test test/data/db/schema_test.dart` → FAIL.

- [ ] **Step 4: Şemayı yaz**

`schema.drift`: `import 'converters.dart';` ile başlar. `users`, `ideas`, `decisions`, `events` tabloları `drizzle/0000_steady_captain_america.sql` ile aynı sütun, varsayılan, yabancı anahtar ve aynı adlı CHECK kısıtlarıyla yazılır; tarih sütunları `INTEGER [NOT NULL] MAPPED BY \`const UtcMillisConverter()\``; tablolar `AS UserRow`, `AS IdeaRow`, `AS DecisionRow`, `AS EventRow`. İndeksler `ideas_owner_status_idx`, `decisions_owner_idea_idx`, `events_owner_created_idx`. Tetikleyiciler `events_no_update`, `events_no_delete`: `drizzle/0001_events_append_only.sql` ile aynı, mesaj `events are append-only`. `AppDatabase.migration`: `onCreate` → `createAll()`; `beforeOpen` → `PRAGMA foreign_keys = ON`, sonra `INSERT OR IGNORE INTO users (id, name, created_at) VALUES ('local', '', <clock.now() ms>)`. Kod üretimi: `dart run build_runner build --delete-conflicting-outputs`; `app_database.g.dart` commit edilir.

- [ ] **Step 5: Testlerin geçtiğini gör**

Run: `flutter test test/data/db/` → PASS.

- [ ] **Step 6: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-data): drift schema with checks and append-only events`.

---

### Task 4: Fikir deposu

**Files:**
- Create: `mobile/lib/domain/ideas/idea.dart`, `mobile/lib/domain/ideas/idea_errors.dart`, `mobile/lib/domain/ideas/idea_repository.dart`, `mobile/lib/data/ideas/drift_idea_repository.dart`
- Test: `mobile/test/data/ideas/idea_repository_test.dart`

**Interfaces:**
- Consumes: Görev 2'nin tipleri ve kuralları, `AppDatabase`, `FixedClock`, `memoryDatabase`
- Produces:
  - `final class Idea`: `id`, `title`, `pitch`, `Importance importance`, `IdeaStatus status`, `DateTime? revisitAt`, `createdAt`, `pooledAt`, `DateTime? researchStartedAt`, `DateTime? decidedAt`
  - `final class IdeaLists(List<Idea> researching, List<Idea> pool, List<Idea> decided)`, `bool get isEmpty` (üçü de boş)
  - `final class IdeaEvent`: `int id`, `String type`, `String actor`, `Map<String, Object?> payload`, `DateTime createdAt`
  - `final class IdeaDecision`: `Verdict verdict`, `String rationale`, `String? rejectedAlternative`, `DateTime decidedAt`
  - Hatalar (`implements Exception`): `NotFoundError(String ideaId)`, `InvalidTransitionError(String ideaId, IdeaStatus status, IdeaAction action)`, `StaleStateError(String ideaId)`, `ValidationError(IdeaField field)`; `enum IdeaField { title, rationale, rejectedAlternative, reason }`
  - `sealed class GateOutcome`; `Applied(Idea idea, List<Violation> overridden)`, `Blocked(List<Violation> violations)` (`Blocked` değer eşitliğiyle)
  - `abstract interface class IdeaRepository`:
    - `Future<Idea> capture({required String title, String pitch = '', required Importance importance})`
    - `Future<IdeaLists> lists()` ve `Stream<IdeaLists> watchLists()`
    - `Stream<Idea?> watchIdea(String id)`, `Stream<List<IdeaEvent>> watchHistory(String ideaId)`, `Stream<IdeaDecision?> watchDecision(String ideaId)`
    - `Future<Idea> setImportance(String ideaId, Importance importance)`
    - `Future<GateOutcome> startResearch(String ideaId, {String? overrideReason, IdeaStatus? expectedStatus})`
    - `Future<GateOutcome> decide(String ideaId, {required Verdict verdict, required String rationale, String? rejectedAlternative, DateTime? revisitAt, String? overrideReason, IdeaStatus? expectedStatus})`
    - `Future<Idea> reopen(String ideaId, {required String reason, IdeaStatus? expectedStatus})`
  - `DriftIdeaRepository(AppDatabase db, {required String userId, required Clock clock, String Function()? newId})`; `newId` verilmezse UUID v4

Davranış `src/services/ideas.ts` ile aynıdır; farklar ve kesinleştirmeler:
- Durum değiştiren her metot tek `db.transaction` içinde: sahibe göre okur (yoksa `NotFoundError`), `expectedStatus` verilmiş ve farklıysa ya da `nextIdeaStatus` null ise `InvalidTransitionError`, kuralı denetler, `UPDATE ... WHERE id = ? AND owner_id = ? AND status = <okunan>` yazar (etkilenen satır 0 ise `StaleStateError`), olayları ekler. Engellenen işlemde hiçbir şey yazılmaz.
- `startResearch`: aktif proje listesi M1'de boştur (M3'te gelir; kodda yorumla işaretlenir).
- `decide`: sıra web ile aynı: önce gerekçe (`ValidationError(rationale)`), Go ise reddedilen alternatif (`ValidationError(rejectedAlternative)`), sonra geçiş. Go'da `canDecideGo(false, ...)`: M1'de kabul edilmiş dosya yoktur (M2'de `suggestions` gelince değişir; kodda yorumla işaretlenir). Yeni karar: `category 'idea'`, `question 'Bu fikir yapılmalı mı?'`, `choice` = `verdict.dbValue`, `alternatives` = `jsonEncode([{'name': alt}])` ya da `'[]'`. Önceki `accepted` kararlar `superseded` olur ve `superseded_by` yeni kararı gösterir. `revisit_at` yalnızca Park'ta yazılır, diğerlerinde null.
- `reopen`: durum `pool`, `pooled_at` şimdi, `decided_at` ve `revisit_at` null.
- Sıralama: araştırmadakiler `research_started_at` artan; havuz önem azalan, sonra `pooled_at` artan; karara bağlananlar `decided_at` azalan. Geçmiş olay kimliğine göre artan.

- [ ] **Step 1: Paketi ekle**

`flutter pub add uuid`.

- [ ] **Step 2: Başarısız testleri yaz**

Web'deki `src/services/ideas.test.ts` dokuz durumu aynı adlarla, artı üç yeni durum. Kurulum ve iki örnek:

```dart
late FixedClock clock;
late AppDatabase db;
late DriftIdeaRepository repo;
Future<List<String>> types() async => (await db.select(db.events).get()).map((e) => e.type).toList();

setUp(() {
  clock = FixedClock(DateTime.utc(2026, 12, 1, 12));
  db = memoryDatabase(clock);
  repo = DriftIdeaRepository(db, userId: AppDatabase.localUserId, clock: clock);
});
tearDown(() => db.close());

test('capture: başlığı kırpar, olay yazar; geçersiz başlıkta satır oluşmaz', () async {
  expect((await repo.capture(title: '  Fatura hatırlatıcı  ', importance: Importance.high)).title, 'Fatura hatırlatıcı');
  expect(await types(), ['idea.captured']);
  await expectLater(repo.capture(title: '   ', importance: Importance.medium), throwsA(isA<ValidationError>()));
  await expectLater(repo.capture(title: 'a' * 121, importance: Importance.medium), throwsA(isA<ValidationError>()));
  expect(await db.select(db.ideas).get(), hasLength(1));
});

test('çift dokunma: aynı anda iki başlatmadan yalnızca biri geçer, tek olay yazılır', () async {
  final a = await repo.capture(title: 'a', importance: Importance.medium);
  clock.advance(const Duration(hours: 24));
  Future<Object> attempt() => repo.startResearch(a.id, expectedStatus: IdeaStatus.pool).then<Object>((r) => r, onError: (Object e) => e);
  final results = await Future.wait([attempt(), attempt()]);
  expect(results.whereType<Applied>(), hasLength(1));
  expect(results.whereType<InvalidTransitionError>(), hasLength(1));
  expect((await types()).where((t) => t == 'research.started'), hasLength(1));
});
```

Diğer durumlar ve beklenen değerleri (web testindeki değerlerle):
- `list: havuz önem azalan, sonra eski olan önce` → `['yüksek-eski', 'yüksek-yeni', 'düşük']`
- `K4: 24 saat dolmadan araştırma başlamaz, dolunca başlar` → önce `Blocked([K4Violation(24)])`, 24 saat sonra `Applied` ve durum `researching`; olaylar `['idea.captured', 'research.started']`
- `K1: art arda iki başlatmada ikincisi takılır; gerekçeyle aşılır ve kayda geçer` → `Blocked([K1Violation(a.id)])`; `'   '` gerekçesi yine `Blocked`; gerçek gerekçeyle `overridden == [K1Violation(a.id)]`; `limit.overridden` payload'ı `{'rule': 'K1', 'reason': 'İkisi aynı pazarda, birlikte bakılmalı'}`
- `bayat sekme: zaten araştırmadaki fikir yeniden başlatılamaz` → `InvalidTransitionError`
- `bayat sekme: görülen durum değişmişse geçerli geçiş de reddedilir` → web testindeki dört adım ve sonunda tek karar satırı
- `decide go: dosya yoksa K3; gerekçeyle geçer; karar ve olay yazılır` → boşluk gerekçe ve eksik alternatif `ValidationError`; gerekçesiz Go `Blocked([K3Violation()])`; gerekçeyle `go`; karar satırı `category 'idea'`, `choice 'go'`, `status 'accepted'`, `alternatives '[{"name":"Önce web sürümü"}]'`; son iki olay `['idea.decided', 'limit.overridden']`
- `park, yeniden aç: bekleme süresi yeniden başlar; yeni karar eskisinin yerini alır` → `revisitAt == DateTime.utc(2027, 1, 12)`; boşluk gerekçeli `reopen` `ValidationError`; 48 saat sonra `reopen` → `pool`, `pooledAt == clock.now()`, `decidedAt` ve `revisitAt` null; `startResearch` → `Blocked([K4Violation(24)])`; No-go sonrası eski karar `superseded`, `supersededBy` yeni kararın kimliği
- `sahiplik: başka kullanıcı yerel kullanıcının fikrini göremez ve değiştiremez` → `other` kullanıcısı eklenir; onun deposunda listeler boş, `startResearch` `NotFoundError`
- `watchLists: yakalanan fikir havuz akışına düşer` → `expectLater(repo.watchLists().map((l) => l.pool.map((i) => i.title).toList()), emitsThrough(['yeni']))`, ardından `capture`
- `olay payloadları web ile aynı` → capture (high) `{'title': 'a', 'importance': 3}`; setImportance (low) `{'importance': 1}`; Park `{'verdict': 'parked', 'decisionId': <karar kimliği>}`; reopen `{'reason': 'r'}`

- [ ] **Step 3: Testin düştüğünü gör**

Run: `flutter test test/data/ideas/` → FAIL.

- [ ] **Step 4: Kodu yaz**

Arayüz domain'de, gerçekleme data'da. Satırdan `Idea`'ya dönüşüm data içinde (`IdeaStatus.fromDb`, `Importance.fromValue`). Payload `jsonEncode` / `jsonDecode` ile.

- [ ] **Step 5: Testlerin geçtiğini gör**

Run: `flutter test` → PASS (Görev 2 ve 3 dahil).

- [ ] **Step 6: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-data): idea repository with gates, events and stale guard`.

---

### Task 5: Tema, metinler ve ortak bileşenler

**Files:**
- Create: `mobile/lib/presentation/theme/app_colors.dart`, `app_text_styles.dart`, `app_metrics.dart`, `app_motion.dart`, `app_theme.dart`; `mobile/lib/presentation/common/status_tag.dart`, `app_buttons.dart`, `importance_dots.dart`, `importance_selector.dart`, `info_row.dart`, `violation_text.dart`, `rule_sheet.dart`, `format.dart`; `mobile/test/flutter_test_config.dart`, `mobile/test/support/pump_app.dart`
- Modify: `mobile/lib/l10n/app_tr.arb`, `mobile/lib/app/app.dart` (tema)
- Test: `mobile/test/presentation/theme/app_theme_test.dart`, `mobile/test/l10n/messages_test.dart`, `mobile/test/presentation/common/importance_dots_test.dart`, `mobile/test/presentation/common/rule_sheet_test.dart`

**Interfaces:**
- Consumes: `Violation` ve alt sınıfları, `Importance`
- Produces:
  - `class AppColors extends ThemeExtension<AppColors>`: `bgPage`, `bgCard`, `bgField`, `textPrimary`, `textSecondary`, `textMuted`, `line`, `accent`, `accentStrong`, `onAccent`, `statusResearchBg/Fg`, `statusPoolBg/Fg`, `statusGoBg/Fg`, `statusNoGoBg/Fg`, `statusHoldBg/Fg`; `static const light`; `static AppColors of(BuildContext)`. Değerler `TASARIM.md` "Renk" tablosundan (`zemin/tuval` uygulamada yok); dosya başında Figma adı → alan adı eşlemesi yorum olarak durur
  - `abstract final class AppTextStyles`: `titleXl` (Bold 22/28), `titleL` (Bold 20/28), `titleM` (Bold 18/24), `focusTitle` (SemiBold 17/24), `cardTitle` (SemiBold 15/21), `body` (Regular 14/20), `button` (SemiBold 14/20), `bodySmall` (Regular 13/19), `label` (SemiBold 12/16), `chip` (SemiBold 11/14), `nav` (Medium 10/12). Hepsi `fontFamily: 'PlusJakartaSans'`, `height = satır / boyut`, `fontFeatures: [FontFeature.disable('liga')]`
  - `AppSpacing`, `AppRadius`, `AppShadows`: `TASARIM.md` "Köşe, boşluk, gölge" tablosu (gölge rengi `#1F2440`; %5 → `0x0D`, %9 → `0x17`, %10 → `0x1A`)
  - `abstract final class AppMotion { static const standard = Duration(milliseconds: 200); static const curve = Curves.easeOut; static Duration of(BuildContext c); }` (`MediaQuery.disableAnimationsOf` doğruysa `Duration.zero`)
  - `ThemeData buildAppTheme()`: Material 3, `scaffoldBackgroundColor` = `bgPage`, `extensions: [AppColors.light]`
  - `enum StatusTone { research, pool, go, noGo, hold, neutral }`; `StatusTag({required String label, required StatusTone tone, bool small = false})`
  - `PrimaryButton({required String label, required VoidCallback? onPressed, IconData? icon})`, `SecondaryButton({..., bool warning = false})`: yükseklik 48, `onPressed == null` iken pasif görünüm
  - `ImportanceDots(Importance importance)`: ekran okuyucu etiketi `importanceSemantics`
  - `ImportanceSelector({required Importance value, required ValueChanged<Importance> onChanged})`: Düşük, Orta, Yüksek
  - `InfoRow({required IconData icon, required String text, required StatusTone tone})`
  - `String violationMessage(AppLocalizations l, Violation v)`, `String ruleTitle(AppLocalizations l, Violation v)`, `String ruleWhy(AppLocalizations l, Violation v)`
  - `Future<String?> showRuleSheet(BuildContext context, {required List<Violation> violations, String? researchingTitle, VoidCallback? onGoToResearching})`: ihlalleri verilen sırayla listeler; "Bekle" → `null`; "Gerekçeyle aş" ilk dokunuşta gerekçe alanını açar ve odaklar, alan kırpıldıktan sonra boşken düğme pasiftir, doluyken dokunuş kırpılmış gerekçeyi döndürür. K1 varsa araştırmadaki fikrin adı ve "Araştırmadakine git" eylemi görünür
  - `Future<String?> showReasonSheet(BuildContext context, {required String title, required String body, required String reasonLabel, required String confirmLabel})`: aynı kalıp, gerekçe alanı baştan açık
  - `format.dart`: `String dayHeader(DateTime utc)` (`EEEE, d MMMM`, `tr`, yerel saat), `String clockTime(DateTime utc)` (`HH:mm`, yerel), `String shortDate(DateTime utc)` (`d MMMM y`, yerel), `String utcDate(DateTime utcDate)` (`d MMMM y`, UTC gün bileşenleri)
  - Test desteği: `flutter_test_config.dart` `initializeDateFormatting('tr')` çağırır ve `FontManifest.json`'daki bütün aileleri (Plus Jakarta Sans, Lucide, Material Icons) `FontLoader` ile yükler; `pumpApp(WidgetTester t, Widget child, {List<Override> overrides = const []})`

`app_tr.arb` (yer tutucular ICU biçiminde, `@` açıklamalarıyla):

| Anahtar | Metin |
|---|---|
| `appName` | Founder OS |
| `greeting` / `greetingNamed` | Merhaba / Merhaba {name} |
| `navToday`, `navIdeas`, `navProjects`, `navSettings`, `navCapture` | Bugün, Fikirler, Projeler, Ayarlar, Fikir yakala |
| `notReady` | Bu bölüm henüz hazır değil. |
| `counterResearching`, `counterPool`, `counterDecided` | Araştırmada, Havuzda, Karar |
| `researchingRatio` | {count}/{max} |
| `researchingNow` | Şu an araştırmada |
| `sectionPool`, `emptyPool` | Havuz; Havuz boş. Aklındaki fikri + ile yaz. |
| `cooldownChip` | {hours} sa sonra |
| `statusPool`, `statusResearching`, `statusGo`, `statusNoGo`, `statusParked` | Havuzda, Araştırmada, Go, No-go, Park |
| `importanceLegend`, `importanceLow`, `importanceMedium`, `importanceHigh` | Önem, Düşük, Orta, Yüksek |
| `importanceSemantics` | Önem: {level, select, low{düşük} medium{orta} high{yüksek} other{}} |
| `captureTitle`, `captureTitleHint` | Yeni fikir; Tek satır yeter. Ayrıntıyı sonra eklersin. |
| `captureAddPitch`, `capturePitchHint` | Açıklama ekle; Tek cümlelik açıklama |
| `capturePoolInfo` | Havuzda 24 saat bekler, sonra araştırmaya alınabilir. |
| `captureSubmit`, `cancel` | Havuza at, Vazgeç |
| `firstRunTitle`, `firstRunBody`, `firstRunAction` | Her fikir aynı kapıdan geçer; Aklındaki fikri yaz. 24 saat havuzda bekler, sonra araştırır ve karar verirsin.; İlk fikrini yaz |
| `startResearch`, `decide` | Araştırmaya al, Karar ver |
| `cooldownBox` | {hours} saat sonra araştırmaya alınabilir |
| `pooledAtLine`, `whenToday`, `whenYesterday` | Havuza girdi: {when}; bugün {time}; dün {time} |
| `history` | Geçmiş |
| `evCaptured`, `evImportance`, `evResearch`, `evOverride`, `evDecided`, `evReopened` | Havuza girdi; Önem değişti: {level, select, …}; Araştırmaya alındı; {rule} gerekçeyle aşıldı: {reason}; Karar: {verdict}; Havuza geri alındı: {reason} |
| `reopen`, `reopenBody`, `reopenReasonLabel`, `reopenSubmit` | Havuza geri al; Fikir havuza döner ve 24 saat bekleme yeniden başlar.; Neden geri alıyorsun?; Geri al |
| `ruleWait`, `ruleOverride`, `ruleReasonLabel`, `ruleReasonHint`, `ruleOverrideNote` | Bekle; Gerekçeyle aş; İstisna gerekçesi; Örn. rakip dün çıktı, beklemek pahalı…; İstisna olay kaydına yazılır. |
| `ruleK1Title` … `ruleK5Title` | Aynı anda tek araştırma; En fazla iki aktif proje; Go için araştırma dosyası; 24 saat bekleme; Kanıtsız proje |
| `ruleK1Why` … `ruleK5Why` | İki fikri aynı anda araştırmak ikisini de yarım bırakır.; Üçüncü proje ilk ikisini yavaşlatır.; Go kararı bir araştırmaya dayanmalı; yoksa heves karar verir.; Yeni fikrin heyecanı bir günde geçer; ertesi gün hâlâ istiyorsan araştır.; İlerlemeyen proje varken yeni fikre geçmek ondan kaçmaktır. |
| `violationK1` … `violationK5`, `violationK5NoEvidence` | `src/ui/messages.tr.ts` `violationText` ile birebir ({hours}, {days}) |
| `ruleK1Researching`, `ruleGoToResearching` | Araştırmadaki fikir: {title}; Araştırmadakine git |
| `decisionTitle`, `decisionRationaleLabel`, `decisionRationaleHint`, `decisionOwnWords` | Bu fikir yapılmalı mı?; Gerekçe; Örn. üç rakibin hiçbiri mobilde değil…; Kararını kendi gerekçenle yaz. |
| `decisionRejectedLabel`, `decisionRejectedHint` | Reddedilen alternatif; Örn. önce yalnızca web sürümü… |
| `decisionRevisitLabel`, `decisionRevisitPick`, `decisionSubmit` | Yeniden bakma tarihi; Tarih seç (isteğe bağlı); Kararı kaydet |
| `goOnlyFromResearch` | Go kararı yalnızca araştırmadaki fikre verilir. |
| `decidedTitle`, `filterAll`, `queued`, `revisitOn`, `emptyDecided`, `decisionCardTitle` | Karara bağlananlar; Tümü; sırada; {date} tarihinde yeniden bak; Henüz karara bağlanan fikir yok.; Karar |
| `staleIdea`, `refresh`, `unexpectedError` | Bu fikir başka yerde değişti.; Yenile; Bir şey ters gitti ({code}). |
| `fieldErrorTitle`, `fieldErrorRationale`, `fieldErrorRejected`, `fieldErrorReason` | `src/ui/messages.tr.ts` `fieldError` ile birebir |
| `back` | Geri |

- [ ] **Step 1: Paketi ekle**

`flutter pub add flutter_lucide`.

- [ ] **Step 2: Başarısız testleri yaz**

```dart
// test/l10n/messages_test.dart — web'deki 'kural metinleri' testinin birebir karşılığı
test('kural metinleri', () {
  final l = lookupAppLocalizations(const Locale('tr'));
  expect(violationMessage(l, const K1Violation('x')), 'Araştırmada zaten bir fikir var. Önce onu karara bağla.');
  expect(violationMessage(l, const K2Violation(2)), 'İki aktif proje var. Yeni proje için birini duraklat.');
  expect(violationMessage(l, const K3Violation()), 'Kabul edilmiş araştırma dosyası yok. Go kararı araştırmaya dayanmalı.');
  expect(violationMessage(l, const K4Violation(21)), 'Bu fikir havuzda yeni. 21 saat sonra araştırmaya alınabilir.');
  expect(violationMessage(l, const K5Violation('p', 8)), 'Aktif bir projede 8 gündür kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.');
  expect(violationMessage(l, const K5Violation('p', null)), 'Aktif bir projede hiç kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.');
});
```

- `app_theme_test.dart`: `renkler TASARIM.md ile aynı` (20 satırlık tablo: alan → `Color(0xFF......)`); `her yazı stili Plus Jakarta Sans ve bitişik harf kapalı` (on bir stilin hepsinde `fontFamily` ve `FontFeature.disable('liga')`).
- `importance_dots_test.dart`: `önem noktaları ekran okuyucuya metin verir` → `find.bySemanticsLabel('Önem: yüksek')` bulur.
- `rule_sheet_test.dart`:
  - `kural sayfası: <kural> metni görünür, gerekçe boşken aşılamaz` (K1, K3, K4(23), K5('p1', 8) için): sayfa açılır; `violationMessage` metni görünür; "Gerekçeyle aş" dokunuşu alanı açar; düğme pasif; `'   '` yazılınca pasif; `'Rakip dün çıktı'` yazılınca etkin; dokununca sayfa kapanır ve sonuç `'Rakip dün çıktı'`.
  - `Bekle: sayfa kapanır ve sonuç null`.
  - `birden çok ihlal sırasıyla aynı sayfada` (K1, K4): iki başlık bu sırayla.
  - `K1: araştırmadaki fikrin adı ve ona gitme eylemi görünür`: "Araştırmadaki fikir: Kalem SDK" ve "Araştırmadakine git"; dokununca `onGoToResearching` çağrılır ve sayfa kapanır.

- [ ] **Step 3: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test test/l10n test/presentation` → önce FAIL, kod yazıldıktan sonra PASS. Bileşenlerin ölçüleri `TASARIM.md` ve Figma `Bileşenler` çerçevesinden; simgeler `flutter_lucide`.

- [ ] **Step 4: Doğrula ve commit et**

Beş komut yeşil; `bash tool/audit.sh` tema dışında renk ve süre sabiti bulmaz. Commit: `feat(mobile-ui): theme, l10n strings and shared components`.

---

### Task 6: Uygulama kabuğu, Fikirler, yakalama ve ilk açılış (A1, A2, C1)

**Files:**
- Create: `mobile/lib/app/system_clock.dart`, `mobile/lib/app/bootstrap.dart`, `mobile/lib/app/router.dart`; `mobile/lib/presentation/common/clock_provider.dart`; `mobile/lib/presentation/ideas/idea_providers.dart`; `mobile/lib/presentation/shell/home_shell.dart`, `not_ready_screen.dart`; `mobile/lib/presentation/common/app_bottom_nav.dart`; `mobile/lib/presentation/ideas/ideas_screen.dart`, `capture_sheet.dart`, `idea_detail_screen.dart` (geçici: yalnızca başlık; Görev 8 doldurur); `mobile/lib/presentation/ideas/widgets/focus_card.dart`, `idea_card.dart`, `counters_row.dart`; `mobile/test/goldens/screens_golden_test.dart`
- Modify: `mobile/lib/main.dart`, `mobile/lib/app/app.dart`
- Test: `mobile/test/presentation/ideas/ideas_screen_test.dart`, `capture_sheet_test.dart`, `mobile/test/presentation/shell/home_shell_test.dart`

**Interfaces:**
- Consumes: `IdeaRepository`, `DriftIdeaRepository`, `openAppDatabase`, Görev 5 bileşenleri
- Produces:
  - `class SystemClock implements Clock` (`DateTime.now().toUtc()`)
  - `Future<Widget> bootstrap()`: binding, `initializeDateFormatting('tr')`, veritabanı, `ProviderScope(overrides: [clockProvider…, ideaRepositoryProvider…], child: FounderOsApp())`; `main.dart`: `Future<void> main() async => runApp(await bootstrap());`
  - `clockProvider` (`Provider<Clock>`), `ideaRepositoryProvider` (`Provider<IdeaRepository>`): ikisi de override edilmezse `UnimplementedError`
  - `ideaListsProvider` (`StreamProvider<IdeaLists>`), `ideaProvider` (`StreamProvider.family<Idea?, String>`), `ideaHistoryProvider` (`StreamProvider.family<List<IdeaEvent>, String>`), `ideaDecisionProvider` (`StreamProvider.family<IdeaDecision?, String>`), `nowProvider` (`StreamProvider<DateTime>`: hemen `clock.now()`, sonra dakikada bir)
  - `routerProvider` (`Provider<GoRouter>`): `initialLocation: '/fikirler'`; `StatefulShellRoute.indexedStack` dalları `/bugun`, `/fikirler`, `/projeler`, `/ayarlar`; `/fikir/:id` → `IdeaDetailScreen(ideaId)`. Bir ekranın Figma çerçevesinde alt gezinme varsa kabuğun içinde, yoksa dışında durur
  - `Future<void> showCaptureSheet(BuildContext context)`

Davranış:
- A1 üst kısmı: `dayHeader(now)` ve selam (ad boş → "Merhaba"; ad boşken avatar gösterilmez). Sayaçlar: Araştırmada `researchingRatio(count, Limits.maxResearching)`, Havuzda, Karar.
- Her araştırmadaki fikir için bir odak kartı (durum etiketi, önem noktaları, başlık). M1'de dosya durumu satırı ve "Ajana ver" yok (M2). "Karar ver" düğmesi Görev 7'de eklenir.
- Havuz başlığı ve sayısı; kart: başlık, açıklamanın ilk satırı (tek satır, üç nokta), önem noktaları; `cooldownHoursLeft(pooledAt, now) > 0` ise bekleme çipi. Karta dokunmak `/fikir/:id` açar.
- C1: `IdeaLists.isEmpty` ise Fikirler sekmesi ilk açılış içeriğini gösterir; tek eylem yakalama sayfasını açar. "Yedekten yükle" bağlantısı M4'te gelir.
- A2: alt sayfa; başlık alanı açılışta odaklı (`maxLength: 120`), önem seçici (varsayılan Orta), "Açıklama ekle" açıklama alanını açar, bilgi satırı, "Vazgeç" ve "Havuza at". "Havuza at" kırpılmış başlık boşken pasif. Klavyedeki "Bitti" geçerli başlıkta "Havuza at" ile aynı işi yapar. Başarıda sayfa kapanır.
- Kabuktaki yakalama düğmesi her sekmeden A2'yi açar. Bugün, Projeler, Ayarlar sekmeleri M1'de `NotReadyScreen` (bilgi satırı, `notReady`) gösterir.

- [ ] **Step 1: Başarısız widget testlerini yaz**

Testler bellek içi veritabanı, `FixedClock(DateTime.utc(2026, 12, 1, 12))` ve provider override'larıyla çalışır; tohum veri depo üzerinden yazılır.

- `ilk açılış: fikir yokken tek eylem görünür ve yakalama sayfasını açar` → `firstRunAction` görünür; dokununca `captureTitle` görünür.
- `yakalama: başlık odakta açılır; Havuza at ile fikir havuza düşer` → başlık alanının `FocusNode.hasFocus` doğru; `Not uygulamasına sesli özet` yazılıp "Havuza at" dokunulunca sayfa kapanır, kart görünür, Havuzda sayacı `1`.
- `yakalama: yalnız boşluk başlıkta Havuza at pasif; 120 karakterden fazlası yazılmaz` → `'   '` ile `onPressed == null`; 130 karakter girilince alanda 120 karakter.
- `Fikirler: sayaçlar, odak kartı ve bekleme çipi` → tohum: biri araştırmada, havuzda biri 1 saatlik (çip `23 sa sonra`), biri 30 saatlik (çip yok), biri Park; sayaçlar `1/1`, `2`, `1`; tarih başlığı `Salı, 1 Aralık`.
- `bekleme çipi tam 24. saatte kaybolur` → 23 saat 59 dakikalık fikirde `1 sa sonra`; saat 1 dakika ilerletilip `nowProvider` yenilenince çip yok.
- `K1 aşıldıktan sonra iki odak kartı ve 2/1 sayacı` → iki fikir gerekçeyle araştırmaya alınmış; iki odak kartı, sayaç `2/1`.
- `havuz kartına dokununca fikir detayı açılır` → detay ekranında başlık görünür.
- `alt gezinme: hazır olmayan sekme bilgi satırı gösterir` → "Bugün"e dokununca `notReady`.

- [ ] **Step 2: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test test/presentation` → önce FAIL, sonra PASS.

- [ ] **Step 3: Golden görüntüleri üret**

`test/goldens/screens_golden_test.dart`: `tester.view.physicalSize = const Size(780, 1688)`, `devicePixelRatio = 2`; Figma örnek verisiyle (araştırmada "Flutter için kalem ve PDF işaretleme SDK'sı (ücretli paket)", havuzda "Microsoft Fabric kapasite ve maliyet bekçisi" ve "Flutter uygulamaları için mağaza uyum kiti (gizlilik beyanı, rıza, hesap silme)", ikisi 1 saatlik) `A1.png`; yakalama sayfası açıkken `A2.png`; boş veritabanıyla `C1.png`. Üret: `flutter test --update-goldens test/goldens`. Görüntüleri Figma çerçeveleriyle karşılaştır; fark varsa düzelt ya da rapordaki fark tablosuna yaz (Ekran · Fark · Neden).

- [ ] **Step 4: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-ui): app shell, ideas list, capture sheet and first run`.

---

### Task 7: Karar ver ve karara bağlananlar (A9, A10)

**Files:**
- Create: `mobile/lib/presentation/ideas/decision_screen.dart`, `decided_ideas_screen.dart`, `widgets/verdict_selector.dart`, `mobile/lib/presentation/common/stale_notice.dart`
- Modify: `mobile/lib/app/router.dart` (`/fikir/:id/karar`, `/fikirler/karara-baglanan`), `widgets/focus_card.dart` ("Karar ver"), `widgets/counters_row.dart` (Karar sayacı A10'u açar), `mobile/test/goldens/screens_golden_test.dart`
- Test: `mobile/test/presentation/ideas/decision_screen_test.dart`, `decided_ideas_screen_test.dart`

**Interfaces:**
- Consumes: `IdeaRepository.decide`, `showRuleSheet`, `ideaProvider`, `ideaListsProvider`
- Produces: `DecisionScreen(String ideaId)`, `DecidedIdeasScreen()`, `StaleNotice({required VoidCallback onRefresh})`, `VerdictSelector({required Verdict? value, required bool goEnabled, required ValueChanged<Verdict> onChanged})`

Davranış:
- A9: fikrin başlığı; Go, No-go, Park seçenekleri, başlangıçta hiçbiri seçili değil. Fikir havuzdaysa Go pasif ve altında `goOnlyFromResearch` yazar (bu bir K kuralı değil, geçersiz geçiştir). Gerekçe alanı boş başlar, altında `decisionOwnWords`. Go seçiliyse "Reddedilen alternatif" alanı, Park seçiliyse isteğe bağlı tarih seçici (en erken yarın, en geç iki yıl sonra; seçilen gün `DateTime.utc(y, m, d)` olarak saklanır).
- "Kararı kaydet": karar seçili, gerekçe kırpıldıktan sonra dolu ve Go ise alternatif dolu olduğunda etkin. Gönderim `expectedStatus` = ekrandaki durum. `Blocked([K3])` → `showRuleSheet`; gerekçe gelirse aynı çağrı `overrideReason` ile tekrarlanır. `Applied` → `context.go('/fikirler')`. `InvalidTransitionError` ya da `StaleStateError` → `StaleNotice`.
- A10: başlık `decidedTitle`; süzgeç Tümü, Go, No-go, Park; kart: başlık, karar etiketi (Go → `go`, No-go → `noGo`, Park → `hold` tonu), `shortDate(decidedAt)`; Park ve `revisitAt` varsa `revisitOn(utcDate(revisitAt))`; Go ise `queued`. Karta dokunmak `/fikir/:id`. Boşsa `emptyDecided`.

- [ ] **Step 1: Başarısız widget testlerini yaz**

- `go: araştırmadaki fikirde K3 sayfası açılır; gerekçeyle karar kaydedilir ve karara bağlananlarda Go görünür` → Go, gerekçe, alternatif; "Kararı kaydet" → K3 başlığı; gerekçe `Araştırma dosyası M2'de geliyor` ile aşılır; Fikirler'e dönülür; A10'da kart `Go` ve `sırada`; olaylar sonu `['idea.decided', 'limit.overridden']`.
- `havuzdaki fikirde Go seçilemez; No-go kaydedilir` → Go seçeneği pasif, `goOnlyFromResearch` görünür; No-go ve gerekçe ile kayıt; kural sayfası açılmaz.
- `Kararı kaydet: gerekçe boşken pasif; Go seçilince reddedilen alternatif zorunlu` → üç durumda `onPressed` değerleri.
- `Park: tarih seçici görünür; seçilen tarih kartta yazar` → Park seçilince `decisionRevisitPick`; tohumla `revisitAt: DateTime.utc(2027, 1, 12)` olan fikirde A10 kartı `12 Ocak 2027 tarihinde yeniden bak`.
- `süzgeç: Park seçilince yalnız park edilenler görünür`.
- `bayat durum: depo StaleStateError verince tek satırlık uyarı ve Yenile görünür` → `decide` çağrısında `StaleStateError` atan sahte `IdeaRepository` ile.

- [ ] **Step 2: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test test/presentation` → önce FAIL, sonra PASS.

- [ ] **Step 3: Golden görüntüleri üret**

`A9.png` (araştırmadaki örnek fikir, Go seçili, gerekçe ve alternatif dolu), `A10.png` (Go, No-go, Park örnekleri). Figma ile karşılaştır; farklar rapora.

- [ ] **Step 4: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-ui): decision screen and decided ideas list`.

---

### Task 8: Fikir detayı ve kural akışı (A3, A4, C2)

**Files:**
- Modify: `mobile/lib/presentation/ideas/idea_detail_screen.dart` (geçici ekranın yerine), `mobile/test/goldens/screens_golden_test.dart`
- Create: `mobile/lib/presentation/ideas/widgets/cooldown_box.dart`, `history_list.dart`, `decision_card.dart`; `mobile/lib/presentation/ideas/event_text.dart`; `mobile/lib/presentation/ideas/idea_actions.dart`
- Test: `mobile/test/presentation/ideas/idea_detail_screen_test.dart`, `event_text_test.dart`

**Interfaces:**
- Consumes: `startResearch`, `setImportance`, `reopen`, `watchHistory`, `watchDecision`, `showRuleSheet`, `showReasonSheet`, `StaleNotice`, `DecisionScreen` rotası
- Produces:
  - `String eventText(AppLocalizations l, IdeaEvent e)`: `idea.captured` → `evCaptured`; `idea.importance_set` → `evImportance`; `research.started` → `evResearch`; `limit.overridden` → `evOverride(rule, reason)`; `idea.decided` → `evDecided(<karar etiketi>)`; `idea.reopened` → `evReopened(reason)`; bilinmeyen tip → tipin kendisi
  - `Future<void> startResearchFlow(BuildContext context, WidgetRef ref, Idea idea)` ve `Future<void> reopenFlow(BuildContext context, WidgetRef ref, Idea idea)`: depo çağrısı, engelde kural sayfası, gerekçeyle yeniden deneme, hata eşleme (`InvalidTransitionError`/`StaleStateError` → `StaleNotice`, `NotFoundError` → `/fikirler`)

Davranış (`TASARIM.md` "Çizilmedi, kalıptan türetilir" tablosu dahil):
- Havuzdaki fikir (A3): durum etiketi, önem noktaları, başlık, açıklama; kalan süre varsa bekleme kutusu (`cooldownBox`, `pooledAtLine` + `whenToday`/`whenYesterday`/`shortDate`); önem seçici (`setImportance`); Geçmiş. Eylemler: "Araştırmaya al" (birincil, kural engeli olsa da etkin), "Karar ver" (ikincil, A9). M1'de üst menü (⋯) yok.
- Araştırmadaki fikir: aynı düzen, bekleme kutusu yok, birincil eylem "Karar ver".
- Karara bağlanan fikir: salt okunur; üstte karar kartı (karar etiketi, gerekçe, varsa reddedilen alternatif ve yeniden bakma tarihi); "Havuza geri al" → `showReasonSheet` → `reopen`.
- Kural sayfası K1'de "Araştırmadakine git" → `/fikir/<araştırmadaki kimlik>`.
- Durum değişince etiket ve eylemler `AppMotion` ile geçer.

- [ ] **Step 1: Başarısız testleri yaz**

- `eventText: her olay tipi Türkçe satıra çevrilir` → altı tip ve bilinmeyen tip tablosu (ör. `limit.overridden {rule: 'K4', reason: 'Rakip dün çıktı'}` → `K4 gerekçeyle aşıldı: Rakip dün çıktı`).
- `havuzdaki fikir: bekleme kutusu kalan saati ve giriş zamanını gösterir` → 1 saat önce yakalanan fikirde `23 saat sonra araştırmaya alınabilir` ve `Havuza girdi: bugün <clockTime(pooledAt)>`.
- `K4: Araştırmaya al kural sayfasını açar; gerekçeyle aşılınca fikir araştırmaya geçer ve geçmişte görünür` → etiket `Araştırmada`; Geçmiş'te `Araştırmaya alındı` ve `K4 gerekçeyle aşıldı: <gerekçe>`.
- `K1 ve K4 aynı sayfada sırayla; araştırmadaki fikrin adı görünür` → tohum: 30 saatlik araştırmadaki fikir ve 1 saatlik havuz fikri.
- `Bekle: sayfa kapanır, durum ve olay kaydı değişmez` → olay sayısı önce ve sonra aynı.
- `önem seçimi değişince geçmişe yazılır` → Yüksek seçilince Geçmiş'te `Önem değişti: yüksek`.
- `karara bağlanan fikir: karar kartı görünür; Havuza geri al gerekçe ister ve fikri havuza döndürür` → boş gerekçede onay düğmesi pasif; gerekçeyle durum `Havuzda`, bekleme kutusu `24 saat sonra…`.
- `bayat durum: depo InvalidTransitionError verince tek satırlık uyarı görünür` → sahte depo ile.

- [ ] **Step 2: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test` → önce FAIL, sonra PASS.

- [ ] **Step 3: Golden görüntüleri üret**

`A3.png` (havuzdaki örnek fikir, 1 saatlik), `A4.png` (K4 sayfası, gerekçe alanı açık), `C2-K1.png`, `C2-K3.png`, `C2-K5.png` (K5 bileşen düzeyinde, `K5Violation('p1', 8)` ile), araştırmadaki fikir `A3-arastirmada.png`, karara bağlanan fikir `A3-karar.png`. Figma ile karşılaştır; farklar rapora.

- [ ] **Step 4: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-ui): idea detail, rule sheets and reopen flow`.

---

### Task 9: Telefonda kurulum ve kabul

**Files:**
- Modify: `docs/superpowers/reports/2026-11-24-m1-mobil-fikir-kapisi-rapor.md`

- [ ] **Step 1: Bütün doğrulamayı yeniden çalıştır**

Beş komut yeşil; `flutter test` toplam test sayısı rapora yazılır.

- [ ] **Step 2: Telefona kur**

`flutter build apk --release` (şablonun hata ayıklama imzasıyla imzalanır; ana manifestte `INTERNET` yok). Telefon USB hata ayıklamayla bağlıysa `adb install -r build/app/outputs/flutter-apk/app-release.apk`. Bağlı cihaz yoksa raporda İlyas'tan beklenen: "Telefonu USB hata ayıklamayla bağla". Uyarı rapora yazılır: uygulamayı kaldırmak verileri siler (yedek M4'te gelir); güncelleme her zaman `install -r` ile yapılır.

- [ ] **Step 3: Golden ve Figma karşılaştırma tablosunu tamamla**

Raporda bir tablo: Ekran · Golden dosyası · Figma ile fark · Karar (düzeltildi / bilinçli / mimara soru).

- [ ] **Step 4: Kabul listesini rapora yaz ve dur**

Durum: "İlyas'ın telefon kabulünü bekliyor". İlyas'tan beklenen:
1. Uygulamayı aç, + ile bir fikir yaz ve havuza at; süre 10 saniyenin altında mı?
2. Fikri aç, "Araştırmaya al": 24 saat sayfası çıkmalı. Bir gerekçeyle aş; fikir araştırmaya geçmeli, Geçmiş'te istisna görünmeli.
3. İkinci bir fikir yaz ve araştırmaya almayı dene: K1 ve 24 saat aynı sayfada çıkmalı. "Bekle" de.
4. Araştırmadaki fikre Park ver (bir tarih seç), sonra Karara bağlananlar'dan aç ve gerekçeyle havuza geri al: bekleme 24 saatten yeniden başlamalı.
5. Bir fikri araştırmaya alıp Go ver: araştırma dosyası kuralı çıkmalı; gerekçeyle geçmeli.
6. Uygulamayı son uygulamalardan kapatıp yeniden aç: hepsi yerinde olmalı.
7. `docs/fikir-adaylari/2026-11-24-ilk-uc-fikir.json` içindeki üç fikri telefona elle yaz (KAPSAM §0, S3).

- [ ] **Step 5: Commit et**

Commit: `docs(mobile): m1 acceptance checklist and design comparison`. İlyas'ın kabulünden sonra mimar raporu okur ve M2 planını yazar.
