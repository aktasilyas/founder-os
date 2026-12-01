# BETA-B1 rapor: hipotez ve deney modeli (telefon)

- **Plan:** `docs/superpowers/plans/2026-11-30-beta-b1-hipotez-ve-deney.md` (blob `d4dfb8b`)
- **Issue:** #171 · **Dal:** `is/171-beta-b1` · **Taban:** `e4131b3`
- **Uygulayan:** Claude Code, tek oturum (Y-011 ile CTO başlattı; yetki Y-017, Y-028). Alt ajan kullanılmadı.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (önce mimar incelemesi, Codex CTO test matrisi karşı kontrolü ve, `risk:orta` olduğundan, aynı SHA için denetçinin ACCEPT'i).

## Kaldığı yer

- Son biten: düzeltme turu R1 (rowid REPLACE açığı; taban `cfe7941`). Taslak PR #186.
- Sıradaki: yok; mimarın ve denetçinin yeni uçta yeniden incelemesi.
- Yarım iş: yok.

## Görevler

### Görev 1: alan

- `domain/common/text_rules.dart` (yeni): `hasControlChar` (A2'deki `_hasControl`, davranış aynı) ve `trimmedWithin(s, max)`. `evidence.dart` artık ortak kuralı çağırır; A2'nin kanıt testleri değişmeden yeşil.
- `domain/experiments/experiment.dart` (yeni): `HypothesisKind`, `Direction`, `ResultSource`, `ExperimentState`; taslaklar `HypothesisDraft`, `ExperimentDraft.validated(createdAt)`, `ResultDraft.validated(experimentCreatedAt, recordedAt)`; kayıtlar `Hypothesis`, `Experiment`; `experimentState(e, now)` ve `utcDay`.
  - Değer kuralı `isExperimentValue`: sonlu ve ±1e15 içinde (şemadaki CHECK ile aynı).
  - Eşik sırası kesin: `higher_is_better` için `stop < success`, `lower_is_better` için `stop > success`; eşit eşik reddedilir (`IdeaField.stopValue`).
  - `deadline` tam UTC gün başı olmalı ve oluşturma anının UTC gününden önce olamaz.
  - `real` sonuçta kaynak zorunlu; kayıt anı oluşturma anından önce olamaz (milisaniye, şemayla aynı).
- `idea_errors.dart`: `IdeaField`'a B1 alanları; `HypothesisStateError`, `ExperimentStateError`.
- Testler `test/domain/experiments/experiment_test.dart`: beş metin alanında sınır (280/281, 120/121, 40/41, 500/501), boş, kırpma, kod noktası sayımı, 32 C0 karakteri (sekme, satır sonu, satır başı geçer); NaN, ±sonsuz, aralık dışı (iki eşik ve sonuç); iki yönde eşik sırası ve eşit eşik; son gün (bugün, dün, gün başı olmayan an, UTC günü); sonuç kaynağı ve kayıt anı; `experimentState` üç durum ve UTC gün sınırı.
- Denetim: `flutter test test/domain` yeşil (1057), `flutter analyze` sıfır bulgu, biçim temiz.

### Görev 2: şema, tetikleyici ve geçiş

- `schema.drift`: `hypotheses` ve `experiments` (sözleşme 1), iki indeks, dokuz tetikleyici (sözleşme 2). Ek CHECK'ler: REAL sütunlarda `typeof = 'real'` (metin değer reddi), zaman sütunlarında `typeof = 'integer'`; `deadline % 86400000 = 0` ve oluşturma gününden önce değil.
- `app_database.dart`: `schemaVersion => 4`; `from3To4` tabloları `createTable` ile, indeks ve tetikleyicileri üretilen şemadaki deyime `IF NOT EXISTS` ekleyerek yazar (`_ifNotExists`); yeniden koşulabilir. Üretilenler yeniden üretildi (`drift_schema_v4.json`, `app_database.steps.dart`, `app_database.g.dart`, `test/drift/founder_os/generated/schema.dart` ve `schema_v4.dart`).
- `schema_test.dart` "hipotez ve deney (BETA-B1)" grubu (ham SQL, normal uygulama bağlantısı): her redde `hypotheses`, `experiments` ve `events` anlık görüntüsü aynı kalır.
  - Hipotez: tür, boş, kırpılmamış, 281, baştaki NUL; başka sahibin fikri, sahip NULL, olmayan fikir, bilinmeyen sahip; UPDATE (`statement`, `id`, `owner_id`) ve DELETE; aynı kimlikle `INSERT` ve `INSERT OR REPLACE` (cümle değişmez).
  - Deney INSERT: metin sınırları, yön, iki yönde eşit ve ters eşik, ±1e15 dışı, ±sonsuz, metin değer, eşiklerde NaN (`NOT NULL`), dünkü ve gün başı olmayan son gün, başka sahibin hipotezi, sahip NULL, olmayan hipotez; dört sonuç sütunundan her biri tek başına ve dördü birlikte geçerliyken red.
  - Sonuç UPDATE: boş INSERT → tek geçerli UPDATE geçer; ikinci yazım, boşaltma ve yalnız `result_ref` değişikliği red; kısmi üçlü, tek başına `result_ref`, `real` ile boş kaynak, boş/kırpılmamış/501 kaynak, bilinmeyen kaynak, `result_recorded_at < created_at`, `result_value` NaN, sonsuz, aralık dışı, metin red. Kilitli 11 sütunun her biri için tek başına ve geçerli sonuçla birlikte UPDATE red. DELETE (sonuçlu ve sonuçsuz) red. Aynı kimlikle `INSERT` ve `INSERT OR REPLACE` (sonuçlu satırda da) red; eşik ve sonuç değişmez.
- `migration_test.dart`: v1/v2/v3 → v4 `migrateAndValidate` (var olan döngü); `testWithDataIntegrity` v3 → v4 (iki sahip, go fikirler, dosya, kanıt, karar, dört olay korunur); dosyada v3 → v4 (veri korunur, `events` yalnız ekleme, dokuz tetikleyici var, sahiplik zinciri çalışır); yarım kalan geçiş (tablolar, bir indeks ve iki tetikleyici yazılmış, sürüm 3) açılır ve şema sıfırdan v4 ile aynı; deney yazılmış dosya kapatılıp açılınca aynı satır, tetikleyiciler çalışır, geçiş ikinci kez koşmaz.
- Denetim: `flutter test` 2059 yeşil (önce 1759), analiz sıfır, biçim temiz.

### Görev 3: depo

- `domain/experiments/experiment_repository.dart` (arayüz), `data/experiments/drift_experiment_repository.dart` (gerçekleme; kurucu ve kurallar `drift_evidence_repository.dart` ile aynı: `_userId`, `_clock`, `newId`, sahip süzgeci, aynı işlemde olay, aktör `user`).
  - `addHypothesis`: fikir yok ya da başka sahibin → `NotFoundError`; `go` değil → `HypothesisStateError`; olay `hypothesis.added` {hypothesisId, kind}.
  - `addExperiment`: hipotez yok ya da başka sahibin → `NotFoundError`; fikir artık `go` değil → `HypothesisStateError`; olay `experiment.added` {experimentId, hypothesisId}.
  - `recordResult`: deney yok ya da başka sahibin → `NotFoundError`; sonuç var → `ExperimentStateError`; fikir artık `go` değil → `HypothesisStateError`; UPDATE `result_recorded_at IS NULL` koşuluyla, etkilenen satır 1 değilse `ExperimentStateError`; olay `experiment.result_recorded` {experimentId, source}.
  - Alan doğrulaması işlemden önce (`ValidationError`); kayıt anının deneyden önce olmaması işlem içinde, kayıt okunduktan sonra.
  - Olayın `idea_id` alanı hipotezin fikridir.
- `presentation/experiments/experiment_providers.dart`: `experimentRepositoryProvider`, `ideaHypothesesProvider`, `hypothesisExperimentsProvider`; `app/bootstrap.dart`'ta bağlandı.
- Testler `test/data/experiments/experiment_repository_test.dart` (21; bellek içi veritabanı, `FixedClock`): her redde `hypotheses`, `experiments`, `events` anlık görüntüsü aynı (sıfır yazım, sıfır olay).
  - Geçerli eklemeler, kırpma, olay tipi, aktör, `idea_id` ve yük; `pool`, `researching`, `no_go`, `parked` fikirde hipotez reddi; üç yöntemde yok ve başka sahip kimliğe `NotFoundError`; alan hataları; sonucun bir kez yazılması; `synthetic` ve `unknown` kaynaksız; saat deneyden önceyse red.
  - Fikir yeniden açılınca (go → pool) yeni hipotez, deney ve sonuç `HypothesisStateError`; eski kayıtlar okunur.
  - Okuma yalnız aynı sahibin zinciri, kayıt sırası; akış yeni deneyde ve sonuçta yeni değer verir.
  - Üç olay tipinde geçici tetikleyiciyle olay yazımı reddedilince işlem geri alınır (A2 yöntemi).
- Codex CTO matrisi (PR #172 yorum 7291463082 ve 7292302251): boş INSERT zorunluluğu, tek tek ve birlikte dolu sonuç reddi, tek başına `result_ref`, boş INSERT → tek UPDATE → ikinci UPDATE reddi, NULL sahip, eksik ana satır, başka sahip, eşiklerde NaN; hepsi Görev 2'nin şema testlerinde.
- Denetim: `flutter test` 2080 yeşil, analiz sıfır, biçim temiz; katman denetimleri (`mobile/AGENTS.md` §3) boş.

### Görev 4: teslim

`mobile` klasöründe:

- `dart format --set-exit-if-changed lib test`: 0 değişen.
- `flutter analyze`: sıfır bulgu.
- `flutter test`: 2080 yeşil (önce 1759; +321 yeni test).
- `flutter build apk --debug`: derlendi. Telefona kurulmadı (kapsam dışı).

### Düzeltme turu R1: rowid REPLACE açığı

Issue #171 yorum 7304276196 (denetçi CHALLENGE, mimar doğruladı). İki yeni tablo rowid tablosuydu; `recursive_triggers` kapalıyken `INSERT OR REPLACE INTO <tablo> (rowid, id, …)` (yeni kimlik, var olan rowid) ve `UPDATE OR REPLACE experiments SET rowid = <öteki>, <geçerli ilk sonuç>` korunan satırı DELETE tetikleyicisi çalışmadan siliyordu.

- Çözüm, tercih edilen yol: `hypotheses` ve `experiments` `WITHOUT ROWID`. Kimlik çakışması zaten `*_no_reinsert` ve kilitli `id` ile kapalı. Var olan tablolar ve tetikleyicileri değişmedi; `recursive_triggers` açılmadı.
- v4 tanımı yerinde değişti (telefona kurulmadı): `drift_schema_v4.json` silinip yeniden üretildi; `app_database.steps.dart`, `app_database.g.dart`, `test/drift/founder_os/generated/schema_v4.dart` yeniden üretildi. `from3To4` aynı (tabloyu üretilen şemadan kurar).
- Depo: `ORDER BY created_at, rowid` → `ORDER BY created_at, id`.
- Önce kırmızı (3 test, eski şemada düştü), sonra yeşil. `schema_test.dart`'a 4 test: iki tabloda yeni kimlik ve var olan rowid ile `INSERT OR REPLACE` reddi (deneyde sonuçsuz ve sonuçlu satırda); `UPDATE OR REPLACE … SET rowid` reddi, iki deney yerinde; meşru yol (boş INSERT ve tek sonuç UPDATE'i) geçer. Her redde `hypotheses`, `experiments`, `events` anlık görüntüsü aynı.
- Geçiş: `migrateAndValidate` v1/v2/v3 → v4, veri bütünlüğü, yarım geçiş ve yeniden açılış testleri değişmeden yeşil.
- Denetim (`mobile`): biçim temiz, analiz sıfır, `flutter test` 2084 yeşil (önce 2080), `flutter build apk --debug` derlendi.

## Plandan sapmalar

- `migration_test.dart`'taki var olan v1 → v2 ve v2 → v3 dosya testleri açılıştan sonra `schemaVersion` ve `user_version` için sabit `3` bekliyordu; bunlar `4` yapıldı. Sınanan davranış aynı: uygulama dosyayı son sürüme taşır. Başka var olan test değişmedi.
- NUL: SQLite `length()` ilk NUL'da durduğundan yalnız baştaki NUL CHECK'e takılır; ortadaki NUL'u yalnız Dart reddeder. Sözleşme 4'teki yön (CHECK'e takılan her değer Dart'ta da reddedilir) tutuyor; şema testi baştaki NUL ile yazıldı.

- R1: `schema_test.dart` ve `experiment_repository_test.dart`'taki anlık görüntü yardımcıları satırları `ORDER BY rowid` ile okuyordu; `WITHOUT ROWID` tablolarda rowid olmadığından B1 tabloları için `ORDER BY id` yapıldı (`events` rowid ile kalır). Depo testlerinin beklentileri değişmedi; yalnız bu okuma sırası.

## Sorunlar

- Yok.

## Ertelenen bulgular

- Yok.

## İlyas'tan beklenen

- Yok (kabul, mimar ve denetçi incelemesinden sonra).

## Mimara sorular

- Yok.
