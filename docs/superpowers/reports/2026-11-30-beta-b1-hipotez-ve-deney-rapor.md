# BETA-B1 rapor: hipotez ve deney modeli (telefon)

- **Plan:** `docs/superpowers/plans/2026-11-30-beta-b1-hipotez-ve-deney.md` (blob `d4dfb8b`)
- **Issue:** #171 · **Dal:** `is/171-beta-b1` · **Taban:** `e4131b3`
- **Uygulayan:** Claude Code, tek oturum (Y-011 ile CTO başlattı; yetki Y-017, Y-028). Alt ajan kullanılmadı.

## Durum

Sürüyor.

## Kaldığı yer

- Son biten: Görev 2 (şema, tetikleyici, geçiş).
- Sıradaki: Görev 3 (depo).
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

## Plandan sapmalar

- `migration_test.dart`'taki var olan v1 → v2 ve v2 → v3 dosya testleri açılıştan sonra `schemaVersion` ve `user_version` için sabit `3` bekliyordu; bunlar `4` yapıldı (A2'de `2` → `3` yapıldığı gibi). Sınanan davranış aynı: uygulama dosyayı son sürüme taşır. Başka var olan test değişmedi.
- NUL: SQLite `length()` ilk NUL'da durduğundan yalnız baştaki NUL CHECK'e takılır; ortadaki NUL'u yalnız Dart reddeder. Sözleşme 4'teki yön (CHECK'e takılan her değer Dart'ta da reddedilir) tutuyor; şema testi baştaki NUL ile yazıldı.

## Sorunlar

- Yok.

## Ertelenen bulgular

- Yok.

## İlyas'tan beklenen

- Yok (kabul, mimar ve denetçi incelemesinden sonra).

## Mimara sorular

- Yok.
