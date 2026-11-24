# Founder OS Mobil M2: Araştırma Dosyası Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Araştırmadaki bir fikri telefondan ajana vermek, ajanın JSON dosyasını panodan, dosyadan ya da paylaşımla içe almak, doğrulamak, incelemek, kabul ya da reddetmek; kabul edilmiş dosya K3'ü gerçekten karşılasın. Telefondaki M1 verisi korunur.

**Architecture:** Dosya modeli ve doğrulaması saf Dart'tır (`lib/domain/brief/`), web'deki `src/domain/brief.ts` taşımasıdır. Dosya `suggestions` tablosuna yazılır (şema v2, v1'den geçişle). Ajan köprüsü (paylaşım, pano, dosya seçici, gelen paylaşım, dış tarayıcı) presentation'da bir arayüzdür, gerçeklemesi `app/` içindedir; testler sahtesini kullanır. İstem metni gömülü bir varlıktır ve `idea-research` skill'iyle aynı kaldığını bir test denetler.

**Tech Stack:** M1 ile aynı; yeni paketler `share_plus`, `file_picker`, `receive_sharing_intent`, `url_launcher`.

**Spec:** `docs/flutter/KAPSAM.md` (§2 A5-A8, §4.1, §5.1-§5.3, §5.5, §6 M2 satırı), `docs/flutter/KURALLAR.md`, `docs/flutter/TASARIM.md`, `docs/superpowers/ACIK-KONULAR.md` A19 ve A20. Ekranlar: `docs/flutter/ekranlar/A5.png` … `A8.png`, `C2.png`, `A1.png`, `A9.png`. Davranış referansı: `src/domain/brief.ts`, `src/services/briefs.ts`, `src/services/ideas.ts` (K3, karar anında bekleyen dosyanın süresinin dolması) ve testleri.

## Global Constraints

- Kök `AGENTS.md` ve `mobile/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-25-m2-mobil-arastirma-dosyasi-rapor.md` (M1 raporunun bölüm sırası, Kaldığı yer dahil).
- Bir görev, `mobile/` içinde şu beşi yeşilken biter: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `bash tool/audit.sh`, `flutter build apk --debug`.
- **Veri korunur.** Telefondaki veritabanı şema v1'dedir. Görev 1 bitmeden başka görev başlamaz. Hiçbir görevde kullanıcıya "kaldırıp yeniden kur" denmez; güncelleme `adb install -r` ile yapılır.
- Web kodu ve web testleri yalnızca okunur. Mobilde webden farklı olan her şey `docs/flutter/web-farklari.md` dosyasına bir satır olarak yazılır (dosya Görev 2'de oluşturulur): Konu · Web · Mobil · Neden.
- Doğrulama mesajları: web'deki özel mesajlar birebir aynı (`Özet boş olamaz`, `Öneri gerekçesi boş olamaz`, `Kaynak linki http(s) ile başlayan tam bir adres olmalı`, `Erişim tarihi YYYY-AA-GG biçiminde olmalı`, `Bu fikir araştırmada değil`, `En az 2 rakip ya da en az 3 arama sorgusu gerekli`). Tür ve eksik alan hataları Türkçedir (Görev 3); web zod'un İngilizce mesajını gösterir, fark `web-farklari.md`'ye yazılır.
- Alan yolları web ile aynı biçimde: nokta ile ayrılmış, dizi sırası sayı (`competitors.0.sourceUrl`). Kök hata yolu boş metin.
- K7: ajandan gelen veri yalnızca `suggestions` tablosuna `pending` olarak yazılır ve `brief.submitted` olayı `actor = agent` ile kaydedilir. Kabul, ret ve karar yalnızca kullanıcı dokunuşudur. Ajanın önerisi karar ekranına taşınmaz, alan doldurmaz.
- Ana manifestte `INTERNET` izni yok. Yeni paketler depolama izni eklemez; eklerse görev "takıldı" olur.
- İçe alma sınırı 1 MB (UTF-8 bayt), baştaki BOM atılır.
- Ekran görevleri `docs/flutter/ekranlar/` PNG'lerine bakılarak yazılır; her ekran için 390 × 844 (A8 için içerik boyu) golden üretilir ve rapordaki fark tablosuna (Ekran · Fark · Neden) işlenir. Figma'daki "Örnek veri" çipi ve durum çubuğu çizilmez.

## Review Focus

1. **Geçişte veri kaybı:** v1 veritabanındaki fikir, karar ve olaylar v2'ye geçince aynen okunur; geçiş iki kez çalışmaz. Test: Görev 1.
2. **Ajan yanıtı düz metin:** panoya ajanın tüm yanıtı (açıklama + ```json bloğu + sonrası) kopyalanmışsa dosya yine alınır; birden çok blok varsa ilki alınır; blok yoksa tek satırlık anlaşılır hata. Test: Görev 3.
3. **Başka fikrin dosyası:** A5'te açık olan fikirden farklı bir fikrin dosyası içe alınırsa dosya kendi fikrine yazılır ve ekran o fikre gider; fikir araştırmada değilse `ideaId` hatası görünür. Testler: Görev 4, Görev 7.
4. **Eski tur:** Park edilip yeniden araştırmaya alınan fikirde önceki turun kabul edilmiş dosyası K3'ü karşılamaz ve A5'te görünmez. Test: Görev 4.
5. **Gelen paylaşım uygulama kapalıyken:** uygulama paylaşımla soğuk açılırsa içerik kaybolmaz, içe alma çalışır. Test: Görev 8 (sahte köprüyle başlangıç paylaşımı).

---

### Task 1: Şema v2 ve v1'den geçiş

**Files:**
- Create: `mobile/build.yaml`, `mobile/lib/data/db/schema_steps.dart` (üretilen), `mobile/test/drift/` (üretilen geçiş testi ve şema yardımcıları), `mobile/drift_schemas/founder_os/drift_schema_v2.json`
- Modify: `mobile/lib/data/db/schema.drift`, `mobile/lib/data/db/app_database.dart`, `mobile/drift_schemas/` (v1 anlık görüntüsü aracın beklediği yere taşınır: `drift_schemas/founder_os/drift_schema_v1.json`)
- Test: `mobile/test/data/db/schema_test.dart`, `mobile/test/drift/founder_os/migration_test.dart`

**Interfaces:**
- Produces: `suggestions` tablosu, satır sınıfı `SuggestionRow`; `AppDatabase.schemaVersion == 2`.

- [ ] **Step 1: Geçiş aracını kur**

`build.yaml`: `drift_dev` seçeneklerinde `databases: { founder_os: lib/data/db/app_database.dart }`, `schema_dir: drift_schemas/`, `test_dir: test/drift/`. v1 anlık görüntüsünü `drift_schemas/founder_os/drift_schema_v1.json` yoluna taşı; içeriği değişmez (`git diff -M` yeniden adlandırma göstermeli).

- [ ] **Step 2: Tabloyu ekle**

`schema.drift`'e `suggestions`: `drizzle/0002_silent_infant_terrible.sql` ile aynı sütunlar, varsayılanlar, yabancı anahtarlar, beş CHECK kısıtı (`suggestions_kind`, `suggestions_status`, `suggestions_source`, `suggestions_resolved`, `suggestions_target`) ve `suggestions_owner_idea_status_idx` indeksi; tarih sütunları `UtcMillisConverter` ile; `AS SuggestionRow`. `schemaVersion` 2.

- [ ] **Step 3: Geçişi üret ve yaz**

`dart run drift_dev make-migrations`. `onUpgrade: stepByStep(from1To2: (m, schema) async { await m.createTable(schema.suggestions); await m.createIndex(schema.suggestionsOwnerIdeaStatusIdx); })`. `beforeOpen` aynı kalır.

- [ ] **Step 4: Testleri yaz ve çalıştır**

Üretilen geçiş testine ek olarak veri testi:

```dart
test('v1 → v2: fikir, karar ve olaylar korunur', () async {
  // v1 şemasıyla aç (üretilen v1 yardımcısı), bir fikir (status 'parked', decided_at dolu), bir karar ve iki olay ekle, kapat
  // AppDatabase ile aynı dosyayı aç: schemaVersion 2, fikir/karar/olay satırları aynı değerlerle okunur,
  // suggestions tablosu boş ve yazılabilir
});
test('v2 açılışı ikinci kez geçiş çalıştırmaz', () async {
  // v2'ye geçmiş dosyayı yeniden aç: hata yok, satır sayıları aynı
});
```

`schema_test.dart`'a web'deki `suggestions: hedefsiz ve "pending" iken çözülmüş kayıt reddedilir` durumu aynı adla (iki CHECK hatası ve geçerli kayıt) ve `suggestions_target` için iki hedefli kayıt (fikir ve proje birlikte) reddi.

Run: `flutter test test/drift test/data/db` → önce FAIL, sonra PASS.

- [ ] **Step 5: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-data): schema v2 with suggestions and v1 migration`.

---

### Task 2: M1'den kalanlar (A19, A20)

**Files:**
- Modify: `mobile/lib/presentation/common/rule_sheet.dart`, `violation_text.dart`, `mobile/lib/l10n/app_tr.arb`, `mobile/lib/presentation/ideas/decided_ideas_screen.dart`, `idea_actions.dart`, `decision_screen.dart`, `capture_sheet.dart`, `idea_providers.dart`, `mobile/tool/audit.sh`, ilgili testler ve golden'lar
- Create: `docs/flutter/web-farklari.md`, `mobile/lib/presentation/common/action_error.dart`

**Interfaces:**
- Produces:
  - `sealed class ActionIssue`; `StaleIssue()`, `NotFoundIssue()`, `UnexpectedIssue(String code)`; `ActionIssue mapActionError(Object error)`: `InvalidTransitionError`, `StaleStateError` → `StaleIssue`; `NotFoundError` → `NotFoundIssue`; diğer her şey (`Error` dahil) → `UnexpectedIssue(<çağıranın kodu>)`. Detay, yakalama ve karar ekranları bu tek eşlemeyi kullanır; hepsinde `StaleIssue` → `StaleNotice` ("Yenile"), `NotFoundIssue` → `/fikirler`, `UnexpectedIssue` → `LoadFailure` ("Yenile")
  - `nowProvider` uygulama ön plana dönünce (`AppLifecycleState.resumed`) hemen yeni değer yayar

Değişiklikler:
- Kural sayfası Figma'ya geçer: K kod etiketi gösterilmez; başlık durumu söyler; gövde tek paragraf. ARB:

| Anahtar | Metin |
|---|---|
| `ruleK1Title` | Araştırmada zaten bir fikir var |
| `ruleK1Body` | Aynı anda tek fikir araştırılır. Önce onu karara bağla. |
| `ruleK2Title` | İki aktif proje var |
| `ruleK2Body` | Yeni proje için birini duraklat. Üçüncü proje ilk ikisini yavaşlatır. |
| `ruleK3Title` | Kabul edilmiş araştırma dosyası yok |
| `ruleK3Body` | Go kararı araştırmaya dayanır. No-go ve park her zaman serbest. |
| `ruleK4Title` | Bu fikir havuzda yeni |
| `ruleK4Body` | {hours} saat sonra araştırmaya alınabilir. Bekleme, hevesi gerçek ihtiyaçtan ayırmak için var. |
| `ruleK5Title` | Bir projede {days} gündür kanıt yok |
| `ruleK5TitleNoEvidence` | Bir projede hiç kanıt yok |
| `ruleK5Body` | Yeni araştırma başlamadan önce o işi ilerlet ya da dürüstçe duraklat. |

`ruleK*Why` anahtarları ve ayrı neden satırı kaldırılır. `violationMessage` (web'le birebir metin) kalır: tek satırlık bildirimlerde ve testte kullanılır. K1'de ilgili öğe Figma'daki gibi kutu içinde (başlık, chevron), eylemi "Fikre git". Gerekçe alanı açık gelir; "Gerekçeyle aş" boşken pasif.
- A10: Park kartında etiket yalnız "Park"; altında ayrı satır `revisitLine` = "Yeniden bak: {date}" (`utcDate`).
- `audit.sh`: her `grep` çağrısının çıkış kodu 2 ise betik "denetim komutu hata verdi: <kural>" yazar ve 1 ile çıkar.
- `web-farklari.md` ilk satırları: kural sayfası metinleri; A10 Park satırı.

- [ ] **Step 1: Başarısız testleri yaz**

- `rule_sheet_test.dart`: K1, K3, K4(23), K5('p1', 8), K5('p1', null) için başlık ve gövde yukarıdaki metinlerle; `find.text('K4')` bulunmaz.
- `action_error_test.dart`: dört girdi (`StaleStateError`, `InvalidTransitionError`, `NotFoundError`, `StateError('x')`) için eşleme.
- `capture_sheet_test.dart`: `capture: beklenmeyen hata LoadFailure ve Yenile gösterir` (sahte depo `StateError` atar).
- `idea_providers_test.dart`: `nowProvider ön plana dönüşte yeni değer yayar` (saat 2 saat ilerletilir, `resumed` gönderilir, dakika tiki beklenmeden yeni değer).
- `ideas_screen_test.dart`: `bekleme çipi dakika tikiyle kaybolur` (`tester.pump(const Duration(minutes: 1))` ile periyodik tik).
- `decided_ideas_screen_test.dart`: Park kartında `Park` ve `Yeniden bak: 12 Ocak 2027` ayrı metinler.

- [ ] **Step 2: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test` → önce FAIL, sonra PASS. `audit.sh` için geçici bozuk desenle 1 çıkışı elle doğrulanır ve rapora yazılır.

- [ ] **Step 3: Golden'ları yenile**

`A4.png`, `C2-K1.png`, `C2-K3.png`, `C2-K5.png`, `A10.png`. Figma ile fark tablosu güncellenir.

- [ ] **Step 4: Doğrula ve commit et**

Beş komut yeşil. Commit: `fix(mobile-ui): figma rule sheet copy, park line, unified action errors`.

---

### Task 3: Domain: araştırma dosyası

**Files:**
- Create: `mobile/lib/domain/brief/research_brief.dart`, `brief_validation.dart`, `source_url.dart`, `brief_extraction.dart`, `research_prompt.dart`
- Test: `mobile/test/domain/brief/brief_validation_test.dart`, `source_url_test.dart`, `brief_extraction_test.dart`, `research_prompt_test.dart`

**Interfaces:**
- Produces:
  - Değer sınıfları (değer eşitliği, `Map<String, Object?> toJson()`): `ResearchBrief` (`ideaId`, `summary`, `problem`, `demandSignals`, `trends`, `competitors`, `complaints`, `regulatory`, `platformOptions`, `risks`, `openQuestions`, `recommendation`, `searchLog`), `BriefProblem(who, pain, currentAlternatives)`, `DemandSignal(claim, Strength strength, sourceUrl, accessedAt)`, `TrendItem(term, TrendDirection direction, …)`, `Competitor(name, String? pricing, gaps, …)`, `Complaint(theme, paraphrase, …)`, `RegulatoryItem(topic, risk, mitigation, …)`, `PlatformOption(platform, why, tradeoff)`, `Recommendation(BriefVerdict verdict, rationale, Confidence confidence)`
  - `enum Strength { weak, medium, strong }`, `enum TrendDirection { up, flat, down, unknown }`, `enum BriefVerdict { go, noGo, park }` (JSON değerleri `go`, `no_go`, `park`), `enum Confidence { low, medium, high }`
  - `final class BriefIssue(String path, String message)` (değer eşitliği)
  - `sealed class BriefParse`; `BriefParsed(ResearchBrief brief)`, `BriefInvalid(List<BriefIssue> issues)`
  - `BriefParse parseBrief(Object? json)`: bütün hataları toplar (ilkinde durmaz); bilinmeyen alanlar yok sayılır ve `toJson` çıktısına girmez (zod `object` davranışı)
  - `List<BriefIssue> validateBrief(ResearchBrief brief, Iterable<String> researchingIdeaIds)`: web ile aynı iki kural, aynı sıra
  - `bool isFullHttpUrl(String value)`: boşluk içermez; `Uri.tryParse` başarılı; şema `http` ya da `https`; `sourceHost(value)` nokta içerir (A10 davranışı korunur)
  - `String? sourceHost(String url)`: `://` sonrasından ilk `/`, `?`, `#` karakterine kadar; `kullanıcı@` ve `:port` atılır; küçük harf; boşsa null. Unicode alan adı olduğu gibi kalır (A11 mobilde kapanır)
  - `String sourceLabel(String url, {required String fallback})`: `sourceHost` başındaki `www.` atılmış hâli, yoksa `fallback`
  - `const int maxBriefBytes = 1024 * 1024;`
  - `sealed class Extraction`; `Extracted(Object? json)`, `EmptyInput()`, `TooLarge()`, `NoJsonBlock()`, `InvalidJson()`
  - `Extraction extractBriefJson(String raw)`: BOM atılır; UTF-8 bayt sayısı sınırı aşarsa `TooLarge`; kırpılmış metin boşsa `EmptyInput`; `{` ile başlıyorsa tamamı ayrıştırılır; değilse ilk ```` ```json ```` (büyük/küçük harf duyarsız) bloğunun içi ayrıştırılır; blok yoksa `NoJsonBlock`; `FormatException` → `InvalidJson`
  - `final class ResearchPromptInput({required String ideaId, required String title, required int importance, required String pitch, required DateTime researchStartedAt, String? previousRejectReason})`
  - `String buildResearchPrompt(String template, ResearchPromptInput input)`: yer tutucular `{{ideaId}}`, `{{title}}`, `{{importance}}`, `{{pitch}}` (boşsa `-`), `{{researchStartedAt}}` (UTC `YYYY-AA-GG`), `{{previousBrief}}` (ret gerekçesi varsa `Önceki dosya: reddedildi, gerekçe: "<gerekçe>"` satırı, yoksa satır tamamen silinir)

Tür hataları (Türkçe, yol web ile aynı): eksik zorunlu alan `Alan eksik`; yanlış tür `Metin olmalı`, `Liste olmalı`, `Nesne olmalı`; geçersiz seçenek `Şunlardan biri olmalı: <değerler virgülle>`. Kök nesne değilse yol `''`, mesaj `Nesne olmalı`. `pricing` isteğe bağlı; varsa metin olmalı.

- [ ] **Step 1: Başarısız testleri yaz**

Web'deki `src/domain/brief.test.ts` dosyasının bütün durumları aynı adlarla (`skill iskeleti şemayla uyumlu` Görev 5'te), artı:

```dart
test('tür hataları Türkçe ve yolları web ile aynı', () {
  final r = parseBrief({...valid(), 'competitors': [{'name': 3, 'gaps': 'x', 'sourceUrl': 'https://e.com', 'accessedAt': '2026-12-01'}], 'trends': null});
  expect((r as BriefInvalid).issues, containsAll([
    const BriefIssue('competitors.0.name', 'Metin olmalı'),
    const BriefIssue('competitors.0.gaps', 'Liste olmalı'),
    const BriefIssue('trends', 'Liste olmalı'),
  ]));
});
test('eksik alan ve geçersiz seçenek', () { /* summary silinir → ('summary', 'Alan eksik'); strength 'çok' → 'Şunlardan biri olmalı: weak, medium, strong' */ });
test('bilinmeyen alanlar yok sayılır, toJson onları içermez', () { /* 'extra': 1 → BriefParsed; toJson anahtar kümesi 13 alan */ });
test('toJson ile parseBrief gidiş dönüşü aynı dosyayı verir', () {});
```

- `source_url_test.dart`: web'deki `sourceLabel` üç durumu (`reddit.com`, `news.ycombinator.com`, `kaynak`), artı `https://www.şikayetvar.com/x` → `şikayetvar.com`, `https://kullanici@ornek.com:8080/a` → `ornek.com`.
- `brief_extraction_test.dart`: tablo: düz JSON; BOM'lu JSON; açıklama + ```` ```json ```` bloğu + sonrası; iki blok (ilki alınır); ```` ```JSON ```` büyük harf; blok yok → `NoJsonBlock`; bozuk JSON → `InvalidJson`; boşluk → `EmptyInput`; 1 MB + 1 bayt → `TooLarge`; çok baytlı karakterle sınır bayt olarak sayılır.
- `research_prompt_test.dart`: örnek şablonla bütün yer tutucular dolar; `previousRejectReason` null iken satır ve boş satır kalmaz; tarih UTC (yerel saatte ertesi güne geçen an testte).

- [ ] **Step 2: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test test/domain/brief` → önce FAIL, sonra PASS.

- [ ] **Step 3: Doğrula ve commit et**

Beş komut yeşil (domain katman denetimi dahil). Commit: `feat(mobile-domain): research brief model, validation, extraction and prompt`.

---

### Task 4: Dosya deposu ve gerçek K3

**Files:**
- Create: `mobile/lib/domain/brief/brief_repository.dart`, `mobile/lib/data/brief/drift_brief_repository.dart`
- Modify: `mobile/lib/data/ideas/drift_idea_repository.dart` (K3 ve karar anında bekleyen dosyanın süresi), `mobile/lib/domain/ideas/idea_errors.dart` (`BriefStateError`)
- Test: `mobile/test/data/brief/brief_repository_test.dart`, `mobile/test/data/ideas/idea_repository_test.dart`

**Interfaces:**
- Consumes: Görev 3, `AppDatabase` v2
- Produces:
  - `enum BriefStatus { pending, accepted, rejected, expired }`
  - `enum ImportVia { clipboard, file, share }`; kayıt `source` değeri `agent:unknown via clipboard|file|share`
  - `final class BriefRecord`: `id`, `ideaId`, `BriefStatus status`, `String source`, `ImportVia? via` (kaynak metninden), `ResearchBrief brief`, `DateTime createdAt`, `DateTime? resolvedAt`, `String? rejectReason`
  - `sealed class SubmitResult`; `Submitted(String suggestionId, String ideaId)`, `SubmitRejected(List<BriefIssue> issues)`
  - `final class BriefStateError(String suggestionId, BriefStatus status) implements Exception`
  - `abstract interface class BriefRepository`:
    - `Future<SubmitResult> submit(Object? json, {required ImportVia via})`
    - `Stream<BriefRecord?> watchCurrent(String ideaId)`: bu araştırma turundaki (`created_at >= research_started_at`) en yeni dosya; fikir araştırmada değilse son turun en yeni dosyası; hiç yoksa null. `rejectReason` olay kaydından (`brief.rejected` payload'ı) doldurulur
    - `Future<BriefRecord?> current(String ideaId)`
    - `Future<BriefRecord> accept(String suggestionId)`
    - `Future<BriefRecord> reject(String suggestionId, {required String reason})`
  - `DriftBriefRepository(AppDatabase db, {required String userId, required Clock clock, String Function()? newId})`

Davranış `src/services/briefs.ts` ile aynı: `submit` önce `parseBrief`, sonra araştırmadaki fikirlere göre `validateBrief`; geçerse tek transaction'da aynı fikrin bekleyen dosyalarını `expired` yapar, `pending` satırı (`payload` = `jsonEncode(brief.toJson())`) ve `brief.submitted {suggestionId, source}` olayını (`actor 'agent'`) yazar. `accept` ve `reject` yalnız `pending` satırda (`UPDATE ... WHERE status = 'pending'`; 0 satır → `BriefStateError`), olaylar `brief.accepted {suggestionId}`, `brief.rejected {suggestionId, reason}` (`actor 'user'`), `reject` kırpılmış gerekçe ister (`ValidationError(IdeaField.reason)`). Fikir deposunda: `decide` Go için `canDecideGo(<bu turda accepted dosya var mı>, …)`; her kararda aynı transaction içinde fikrin bekleyen dosyaları `expired` olur (web `ideas.ts` satır 194). M1'deki "M2" yorumları silinir.

- [ ] **Step 1: Başarısız testleri yaz**

Web'deki `src/services/briefs.test.ts` dokuz durumu aynı adlarla (`latestForIdea` yerine `current`; `since` yerine tur kuralı), artı:
- `başka fikrin dosyası kendi fikrine yazılır` → iki fikir araştırmada (K1 gerekçeyle aşılmış), B'nin dosyası gönderilir: `Submitted(_, B)`; A'nın `current`'ı null.
- `kaynak içe alma yolunu taşır` → `via: ImportVia.share` → `source == 'agent:unknown via share'`, `via == ImportVia.share`.
- `reddedilen dosyada gerekçe kayıtla birlikte gelir` → `current(...).rejectReason == 'Rakipler eksik'`.
- `watchCurrent: gönderim akışa düşer` → `emitsThrough(predicate((r) => r?.status == BriefStatus.pending))`.
- Fikir deposu testinde `decide go: dosya yoksa K3…` durumu değişmez; yeni durum `kabul edilmiş dosya varken go istisnasız geçer` (`overridden` boş, olaylar sonu yalnız `idea.decided`).

- [ ] **Step 2: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test test/data` → önce FAIL, sonra PASS.

- [ ] **Step 3: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-data): brief repository, real K3 and brief expiry on decision`.

---

### Task 5: İstem varlığı ve skill

**Files:**
- Create: `mobile/assets/agent/research_prompt_tr.txt`, `mobile/test/assets/research_prompt_asset_test.dart`
- Modify: `.claude/skills/idea-research/SKILL.md`, `.agents/skills/idea-research/SKILL.md` (aynı içerik), `mobile/pubspec.yaml` (varlık)

**Interfaces:**
- Produces: varlık yolu `assets/agent/research_prompt_tr.txt`; skill'in 2, 3, 4, 6 ve 7. bölümleri istemin içinde birebir.

Skill (KAPSAM §5.5): başlıklar `## 2. Değişmez kurallar`, `## 3. Arama planı`, `## 4. Bölümler`, `## 6. Dosya iskeleti`, `## 7. Kayıt biçimleri` adlarını ve içeriklerini korur (web testi 6. bölümü okur). Değişen bölümler:
- `## 1. Fikri oku`: fikir bilgisi kullanıcının yapıştırdığı "Founder OS araştırma istemi" metnindedir; kimlik, başlık, açıklama ve araştırma başlangıcı oradan okunur. İstem yoksa kullanıcıdan istemi ister; fikri araştırmaya almak, karar vermek ve kural aşmak ajanın işi değildir.
- `## 5. Yaz ve teslim et`: yanıtın sonunda tek bir ```` ```json ```` bloğu (iskeletle başlar, `ideaId` değişmez). Dosya sistemi erişimi varsa ek olarak `research/<fikir-kimliği>.json` yazar ve kullanıcıya dosyayı telefona taşıma yolunu söyler (Paylaş → Founder OS, ya da dosyayı telefona gönderip "Dosya seç"). Kullanıcı "Founder OS araştırma dosyası doğrulamadan geçmedi" ile başlayan metni yapıştırırsa yalnız listelenen alanları düzeltir ve bloğu yeniden verir; en fazla üç tur. Kararı kullanıcının vereceğini hatırlatan en fazla beş satırlık özet.
- `fos` komutları skill'den kalkar (web donduruldu; `web-farklari.md`'ye satır).

İstem varlığı (KAPSAM §5.1 biçimi):

```text
Founder OS araştırma istemi (biçim 1)

Aşağıdaki fikri araştır ve sonucu tek bir JSON bloğu olarak ver. Karar verme; dosya bir öneridir, kararı kullanıcı verir.

Fikir kimliği: {{ideaId}}
Başlık: {{title}}
Önem: {{importance}}/3
Açıklama: {{pitch}}
Araştırma başladı: {{researchStartedAt}}
{{previousBrief}}

<skill'in 2, 3, 4, 6, 7. bölümleri, başlıklarıyla, birebir>

Yanıtın son bölümü 6. bölümdeki iskeletle başlayan tek bir ```json bloğu olsun; ideaId'yi değiştirme.
```

- [ ] **Step 1: Başarısız testleri yaz**

`research_prompt_asset_test.dart` (dosyaları repo yolundan okur; `flutter test` `mobile/` içinde çalışır):
- `istem varlığı skill bölümlerini birebir içerir` → `../.claude/skills/idea-research/SKILL.md`'den beş bölüm (başlıktan bir sonraki `## ` başlığına kadar, sondaki boşluklar kırpılmış) varlıkta aynen geçer.
- `iki skill kopyası aynı` → `.claude` ve `.agents` dosyaları bayt bayt eşit.
- `skill iskeleti şemayla uyumlu` → web testinin Dart karşılığı (6. bölümdeki JSON, `summary` ve `recommendation.rationale` doldurulunca `BriefParsed`).
- `istem fikirle doldurulur` → varlık + `buildResearchPrompt`: `{{` kalmaz, kimlik ve başlık geçer.
- `skill fos komutu içermez` → `npm run fos` geçmez.

- [ ] **Step 2: Testin düştüğünü gör, dosyaları yaz, geçtiğini gör**

Run: `flutter test test/assets` → önce FAIL, sonra PASS. Web testleri çalıştırılmaz (web donduruldu); `## 6. Dosya iskeleti` başlığı ve iskelet değişmediği için web testi de kırılmaz, rapora not düşülür.

- [ ] **Step 3: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile): research prompt asset; idea-research skill without fos`.

---

### Task 6: Ajan köprüsü

**Files:**
- Create: `mobile/lib/presentation/brief/agent_bridge.dart`, `mobile/lib/app/platform_agent_bridge.dart`, `mobile/test/support/fake_agent_bridge.dart`
- Modify: `mobile/pubspec.yaml`, `mobile/android/app/src/main/AndroidManifest.xml` (paylaşım hedefi), `mobile/lib/app/bootstrap.dart`, `mobile/AGENTS.md` ve `docs/flutter/KURALLAR.md` §6 paket tablosu (`receive_sharing_intent` seçildi)
- Test: `mobile/test/presentation/brief/agent_bridge_contract_test.dart`

**Interfaces:**
- Produces:
  - `sealed class IncomingShare`; `SharedText(String text)`, `SharedFile(String name, String text)`, `SharedUnreadable()`
  - `abstract interface class AgentBridge`: `Future<void> shareText(String text)`; `Future<void> copyText(String text)`; `Future<String?> readClipboardText()`; `Future<PickedFile?> pickJsonFile()` (`PickedFile(String name, String text)`; okunamazsa `PickedFileUnreadable`); `Future<IncomingShare?> initialShare()`; `Stream<IncomingShare> incomingShares()`; `Future<void> resetShare()`; `Future<bool> openExternal(Uri uri)`
  - `agentBridgeProvider` (`Provider<AgentBridge>`, override edilmezse `UnimplementedError`)
  - `PlatformAgentBridge implements AgentBridge`: `share_plus` (`SharePlus.instance.share(ShareParams(text: …))`), `Clipboard` (Flutter), `file_picker` (`FileType.custom`, `allowedExtensions: ['json', 'txt']`, `withData: true`; içerik UTF-8 çözülür, çözülemezse `PickedFileUnreadable`; boyut sınırını `extractBriefJson` denetler), `receive_sharing_intent` (metin ve `application/json` ya da `text/*` dosya; dosya içeriği UTF-8 okunur), `url_launcher` (`LaunchMode.externalApplication`)
  - `FakeAgentBridge`: çağrıları kaydeder, panoyu, seçilen dosyayı ve paylaşımları testin vermesine izin verir

Manifest: `MainActivity`'ye `SEND` için `text/plain` ve `application/json` intent filtreleri; `launchMode="singleTask"`. `INTERNET` ve depolama izinleri eklenmez; `url_launcher` için `<queries>` içinde `https` `VIEW` niyeti.

- [ ] **Step 1: Paketleri ekle ve izinleri denetle**

`flutter pub add share_plus file_picker receive_sharing_intent url_launcher`. Çözülen sürümler rapora. `flutter build apk --debug` sonrası birleşik manifest: `grep -E "INTERNET|STORAGE|MEDIA" build/app/intermediates/merged_manifest/debug/*/AndroidManifest.xml` → yalnız Flutter'ın debug `INTERNET` izni; `release` birleşik manifestinde (`flutter build apk --release` sonrası) hiçbiri. Bir paket depolama izni ekliyorsa görev "takıldı".

- [ ] **Step 2: Sözleşme testi ve gerçekleme**

`agent_bridge_contract_test.dart`: `FakeAgentBridge` ile `copyText` sonrası `readClipboardText` aynı metni döner; `initialShare` bir kez verilir, `resetShare` sonrası null. `PlatformAgentBridge` cihaz testine bırakılır (Görev 9).

- [ ] **Step 3: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile): agent bridge for share, clipboard, file picker and share target`.

---

### Task 7: A5, A6 ve A1 odak kartı

**Files:**
- Create: `mobile/lib/presentation/brief/brief_providers.dart`, `brief_card.dart` (A5 adımlar kartı), `import_sheet.dart` (A6), `import_flow.dart`, `brief_status_text.dart`
- Modify: `mobile/lib/presentation/ideas/idea_detail_screen.dart` (araştırmadaki fikir), `widgets/focus_card.dart`, `mobile/lib/app/bootstrap.dart` (`briefRepositoryProvider`), `mobile/lib/l10n/app_tr.arb`, golden testi
- Test: `mobile/test/presentation/brief/import_sheet_test.dart`, `brief_card_test.dart`, `mobile/test/presentation/ideas/ideas_screen_test.dart`

**Interfaces:**
- Consumes: `BriefRepository`, `AgentBridge`, `extractBriefJson`, `buildResearchPrompt`
- Produces:
  - `briefRepositoryProvider`, `currentBriefProvider` (`StreamProvider.autoDispose.family<BriefRecord?, String>`), `researchPromptTemplateProvider` (`FutureProvider<String>`, `rootBundle.loadString`)
  - `Future<void> handToAgent(BuildContext context, WidgetRef ref, Idea idea)`: istemi kurar (bu turda reddedilmiş dosya varsa gerekçesiyle), önce `copyText`, sonra `shareText`; "Kopyalandı" bildirimi
  - `sealed class ImportOutcome`; `ImportDone(String ideaId)`, `ImportFailed(ImportProblem problem)`; `sealed class ImportProblem`: `ClipboardEmpty`, `FileUnreadable`, `ShareUnreadable`, `ExtractionProblem(Extraction e)`, `SchemaProblem(List<BriefIssue> issues)`
  - `Future<ImportOutcome> importBrief(WidgetRef ref, {required String raw, required ImportVia via})`
  - `Future<void> showImportSheet(BuildContext context, {ImportOutcome? initial})`
  - `String issuesForAgent(AppLocalizations l, List<BriefIssue> issues)`: KAPSAM §5.3 metni

Davranış:
- Araştırmadaki fikrin detayında, dosya durumuna göre:
  - dosya yok, süresi dolmuş: A5 adımlar kartı ("Araştırma dosyası", "Bekleniyor" etiketi; 1 "İstemi ajana ver" + "Ajana ver"; 2 "Ajan araştırsın"; 3 "Dosyayı içe aktar" + "İçe aktar"); altında "Ajan yalnızca öneri yazar; karar sende."; alt çubukta "Karar ver" ikincil.
  - reddedilmiş: aynı kart, etiket "Reddedildi", kartın üstünde ret gerekçesi satırı (`briefRejectedWith`), adım 1 metni "Ret gerekçesi isteme eklenir."
  - bekleyen ve kabul edilmiş: Görev 8'in A7 kartı (bu görevde geçici olarak yalnız başlık ve durum etiketi).
- A6: alt sayfa, başlık "Dosyayı içe aktar", kapat; iki seçenek "Panodan yapıştır", "Dosya seç" (seçilen yöntem vurgulu). Başarıda sayfa kapanır, `context.go('/fikir/<ideaId>')`, "Dosya içe aktarıldı" bildirimi. Hata:
  - `SchemaProblem`: ret tonunda kutu, başlık `briefIssuesTitle(count)` ("Dosya {count} yerde şemaya uymuyor"), her hata için yol (ret rengi) ve mesaj; altında `briefIssuesHint`; "Hataları kopyala" (`issuesForAgent` → `copyText`, "Kopyalandı") ve "Yeniden dene" (son yöntemi tekrar çalıştırır).
  - Diğerleri: tek satırlık hata: `ClipboardEmpty` "Panoda metin yok.", `FileUnreadable` "Dosya okunamadı.", `ShareUnreadable` "Paylaşılan içerik okunamadı.", `TooLarge` "Dosya çok büyük (en fazla 1 MB).", `EmptyInput` "Metin boş.", `NoJsonBlock` "Metinde JSON bloğu yok. Ajanın yanıtındaki ```json bloğunu kopyala.", `InvalidJson` "JSON okunamadı. Bloğu eksiksiz kopyala.".
- A1 odak kartı: başlığın altında dosya durumu satırı (`briefWaiting` "Araştırma dosyası bekleniyor", `briefArrived` "Dosya geldi, karar bekliyor", `briefRejectedLine` "Dosya reddedildi, yenisi bekleniyor", `briefAcceptedLine` "Dosya kabul edildi, karar bekliyor"); düğmeler yan yana: sol "Ajana ver" (birincil), sağ "Karar ver" (ikincil). Dosya bekliyor ya da kabul edilmişse sol düğme "İncele" olur ve detayı açar.

- [ ] **Step 1: Başarısız widget testlerini yaz**

- `Ajana ver: istem panoya kopyalanır ve paylaşılır` → `FakeAgentBridge.copied` ve `shared` aynı metin, kimlik ve başlık içerir, "Kopyalandı" görünür.
- `reddedilen dosyadan sonra istem ret gerekçesini taşır`.
- `panodan: ajanın tüm yanıtı yapıştırılınca dosya içe alınır ve kart bekleyen duruma geçer`.
- `panodan: şema hataları kutuda yol ve mesajla; Hataları kopyala §5.3 metnini panoya koyar` → beklenen metin:

```text
Founder OS araştırma dosyası doğrulamadan geçmedi (2 hata). Düzeltip JSON bloğunu yeniden ver:
- competitors.0.sourceUrl: Kaynak linki http(s) ile başlayan tam bir adres olmalı
- recommendation.rationale: Öneri gerekçesi boş olamaz
```

- `Yeniden dene son yöntemi tekrar çalıştırır` → pano düzeltilmiş metinle değiştirilir, "Yeniden dene" → başarı.
- `boş pano, blok yok, bozuk JSON, büyük dosya tek satırlık hata verir` (tablo).
- `dosya seç: seçilen dosya içe alınır; vazgeçilirse hiçbir şey olmaz`.
- `başka fikrin dosyası o fikre yönlendirir` (Review Focus 3).
- `odak kartı dosya durumunu ve Ajana ver / Karar ver düğmelerini gösterir` (dört durum).

- [ ] **Step 2: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test test/presentation` → önce FAIL, sonra PASS.

- [ ] **Step 3: Golden'lar**

`A1.png` (yenilenir: dosya bekleniyor satırı, iki düğme), `A5.png`, `A5-reddedildi.png`, `A6.png` (iki şema hatası). Fark tablosu.

- [ ] **Step 4: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-ui): hand to agent, import sheet and brief steps card`.

---

### Task 8: A7, A8, kabul ve ret; gelen paylaşım

**Files:**
- Create: `mobile/lib/presentation/brief/brief_summary_card.dart` (A7), `brief_screen.dart` (A8), `widgets/source_chip.dart`, `widgets/brief_section.dart`, `brief_actions.dart`, `mobile/lib/presentation/brief/share_listener.dart`
- Modify: `mobile/lib/app/router.dart` (`/fikir/:id/dosya`), `idea_detail_screen.dart`, `decision_screen.dart` (kabul satırı), `mobile/lib/presentation/common/rule_sheet.dart` (K3'te "Araştırma dosyasına dön"), `mobile/lib/app/app.dart` (paylaşım dinleyicisi), ARB, golden testi
- Test: `mobile/test/presentation/brief/brief_summary_card_test.dart`, `brief_screen_test.dart`, `share_listener_test.dart`, `mobile/test/presentation/ideas/decision_screen_test.dart`

**Interfaces:**
- Consumes: Görev 4, 6, 7
- Produces: `BriefSummaryCard(BriefRecord record)`, `BriefScreen(String ideaId)`, `SourceChip(String url)`, `Future<void> acceptBriefFlow(...)`, `Future<void> rejectBriefFlow(...)`, `ShareListener` (uygulama kökünü sarar)

Davranış:
- A7 (detayda, bekleyen ya da kabul edilmiş dosya): kart başlığı "Araştırma dosyası" ve etiket ("Ajan önerisi"; kabulden sonra "Kabul edildi"); "Özet"; "Rakipler" sayısı ve ilk üç rakip (ad, fiyat ya da ilk boşluk, `SourceChip`); "Şikâyetler · n" ve "Arama kaydı · n" satırları A8'i açar; en sonda nötr kutu: "Ajanın önerisi: {verdict}" ve "{n} rakip · {m} şikâyet · {k} kaynak" (k = farklı `sourceUrl` sayısı). Karta dokunmak A8'i açar. Alt çubuk: bekleyen dosyada "Reddet" (ikincil) ve "Kabul et" (birincil); kabul edilmişte "Karar ver" (birincil).
- A8: başlık "Araştırma dosyası"; üst satır "Ajan önerisi" etiketi, kaynak (`via` → "Panodan", "Dosyadan", "Paylaşımla") ve `historyTime(createdAt)`; bölümler `TASARIM.md` A8 sırasıyla: Özet, Sorun (Kim, Acı, Bugünkü çözümler), Talep sinyalleri (güç etiketi), Rakipler (Fiyat, Boşluk), Şikâyetler, Düzenleme ve KVKK (Risk, Önlem; altında "Hukuki görüş değildir. Karardan önce bir uzmana danış."), Trendler (her kayıtta "zayıf sinyal" etiketi), Platform seçenekleri (Neden, Bedel), Riskler, Açık sorular, ajanın önerisi (nötr kutu, gerekçe ve "Güven: …"), Arama kaydı. Boş bölüm "Kayıt yok." ile görünür. Alt çubuk A7 ile aynı.
- `SourceChip`: `sourceLabel`; dokunma `openExternal`, açılamazsa "Bağlantı açılamadı."; uzun basma adresi panoya kopyalar ("Adres kopyalandı"). Ekran okuyucu etiketi tam adres.
- Kabul: onay sormadan `accept`; "Dosya kabul edildi". Ret: `showReasonSheet` (başlık "Dosyayı reddet", gövde "Ret gerekçesi bir sonraki isteme eklenir.", etiket "Neden reddediyorsun?", onay "Reddet"). `BriefStateError` → `StaleIssue`.
- A9: bu turda kabul edilmiş dosya varsa fikir kartında "Araştırma dosyası kabul edildi" satırı; öneri karar alanlarına taşınmaz.
- K3 sayfası: araştırmadaki fikir için birincil "Araştırma dosyasına dön" (sayfayı kapatır, fikrin detayına gider), altında Bekle / Gerekçeyle aş.
- `ShareListener`: açılışta `initialShare`, çalışırken `incomingShares`; her paylaşımda `importBrief(via: share)`; başarıda fikre gider ve bildirim; hatada `showImportSheet(initial: <hata>)`; işlendikten sonra `resetShare`. Araştırmada fikir yoksa da içe alma denenir; `ideaId` hatası kutuda görünür.

- [ ] **Step 1: Başarısız testleri yaz**

- `A7: özet, ilk üç rakip, sayılar ve en sonda nötr öneri` (dört rakipli dosya; dördüncüsü görünmez; kaynak sayısı tekrar eden adresi bir sayar).
- `kabul: dosya kabul edilir, alt çubuk Karar ver olur; Go kural sayfası açılmadan kaydedilir`.
- `ret: gerekçe boşken pasif; reddedince adımlar kartı ret gerekçesiyle döner`.
- `A8: bütün bölümler sırasıyla; boş bölüm Kayıt yok; hukuki not ve zayıf sinyal etiketi görünür`.
- `kaynak çipi: dokununca dış tarayıcı, uzun basınca adres kopyalanır`.
- `K3 sayfası Araştırma dosyasına dön ile fikre götürür`.
- `paylaşım: soğuk açılışta gelen metin içe alınır ve fikre gidilir` ve `paylaşım: çalışırken gelen hatalı dosya içe aktarma sayfasını hatayla açar`.
- `bayat: başka yerde kabul edilmiş dosyada Kabul et bayat uyarısı verir`.

- [ ] **Step 2: Testin düştüğünü gör, kodu yaz, geçtiğini gör**

Run: `flutter test` → önce FAIL, sonra PASS.

- [ ] **Step 3: Golden'lar**

`A7.png`, `A8.png` (içerik boyu), `A3-arastirmada.png` (kabul edilmiş dosyayla), `A9.png` (kabul satırıyla), `C2-K3.png`. Fark tablosu.

- [ ] **Step 4: Doğrula ve commit et**

Beş komut yeşil. Commit: `feat(mobile-ui): brief summary and full view, accept/reject, share target`.

---

### Task 9: Telefonda uçtan uca kabul

**Files:**
- Modify: rapor dosyası

- [ ] **Step 1: Bütün doğrulamayı çalıştır**

Beş komut yeşil; test sayısı rapora.

- [ ] **Step 2: Telefonu güncelle (veri korunarak)**

Kurmadan önce cihazdaki veritabanının kopyası alınır: `adb exec-out run-as com.aktasilyas.founder_os cat databases/founder_os.sqlite > founder_os_v1_yedek.sqlite` (yol `drift_flutter`'ın kullandığı konumdur; farklıysa `adb shell run-as com.aktasilyas.founder_os ls -R` ile bulunur; kopya repoya girmez). Sonra `flutter build apk --release` ve `adb install -r …`. Uygulama açılır; M1'de girilen fikirler yerinde olmalıdır. Değilse dur, raporu "takıldı" yap ve yedeği koru.

- [ ] **Step 3: Kabul listesini rapora yaz ve dur**

Durum: "İlyas'ın telefon kabulünü bekliyor". İlyas'tan beklenen:
1. Güncellemeden sonra M1'deki fikirler duruyor mu?
2. Araştırmadaki gerçek bir fikirde "Ajana ver" → telefondaki Claude uygulamasını seç; istem eksiksiz geldi mi?
3. Claude yanıtını bitirince yanıtı kopyala, Founder OS'ta "İçe aktar → Panodan yapıştır". Doğrulama hatası çıkarsa "Hataları kopyala" ile Claude'a geri ver; kaç turda geçti?
4. Aynı yanıtı bir kez de "Paylaş → Founder OS" ile dene.
5. Dosya kartını ve tam dosyayı incele; kaynak çiplerinden birini aç. Gereksiz ya da eksik bölüm var mı?
6. Dosyayı kabul et ve kendi gerekçenle karar ver. Go seçtiysen kural sayfası çıkmamalı.
7. Notlar (A9): toplam süre, doğrulama turu sayısı, işe yaramayan bölüm.

- [ ] **Step 4: Commit et**

Commit: `docs(mobile): m2 acceptance checklist`. M2, 2-6. maddeler gerçek bir fikirle telefonda yapılmadan bitmiş sayılmaz (KAPSAM §6).
