# BETA-B1: hipotez ve deney modeli (telefon, veri ve alan)

| | |
|---|---|
| Sınıf | `risk:orta`: Drift v3 → v4 geçişi; yalnız yeni tablolar, var olan tablolar değişmez |
| Yetki | `YETKILER.md` Y-017, Y-028 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/<no>-beta-b1` |
| Rapor | `docs/superpowers/reports/2026-11-30-beta-b1-hipotez-ve-deney-rapor.md` |
| Program | `docs/superpowers/plans/2026-11-30-sprint-programi-alpha-beta.md` §3 (Beta) |
| Bağımlılık | A4 (#157) birleşmiş; aynı Claude yazan yeri |

## Beş satır

- **Sonuç:** Doğrulama adayı bir fikir (`status = go`, A4) hipotez taşır. Her hipotez deneylerle sınanır. Deneyin başarı ve durdurma eşiği deneyden **önce** yazılır ve sonradan değiştirilemez.
- **Neden:** K-047 Beta. B2'nin GO/PIVOT/STOP kararı ve B3'ün negatif testleri bu kayda dayanır. Bugün hipotez ve deney kaydı yok.
- **En küçük kanıt:** alan, şema, geçiş ve depo testleri yeşil; eşik güncellemesi veritabanında reddediliyor; mevcut testler değişmeden geçer.
- **Maliyet:** tek oturum, tahmin 60–90 dk. Kurucu yükü yok.
- **Kapsam dışı:** ekran (B2 ile gelir), GO/PIVOT/STOP kararı (B2), gerçek müşteri teması, telefona kurulum.

## Sözleşme

### 1. Tablolar (`schema.drift`)

**`hypotheses`**

| Sütun | Tanım |
|---|---|
| `id` | TEXT PK (UUID) |
| `owner_id` | FK `users` |
| `idea_id` | NOT NULL, FK `ideas` |
| `kind` | `icp`, `problem`, `channel`, `price`, `willingness_to_pay` |
| `statement` | kırpılmış, 1–280 karakter |
| `created_at` | INTEGER, `UtcMillisConverter` |

**`experiments`**

| Sütun | Tanım |
|---|---|
| `id` | TEXT PK (UUID) |
| `owner_id` | FK `users` |
| `hypothesis_id` | NOT NULL, FK `hypotheses` |
| `method` | kırpılmış, 1–280 |
| `metric` | kırpılmış, 1–200 |
| `success_threshold` | kırpılmış, 1–200 |
| `stop_threshold` | kırpılmış, 1–200 |
| `deadline` | INTEGER, UTC gün başı; `deadline >= created_at` günü |
| `result` | boş olabilir; kırpılmış, 1–500 |
| `result_recorded_at` | boş olabilir; `(result IS NULL) = (result_recorded_at IS NULL)` |
| `created_at` | INTEGER, `UtcMillisConverter` |

- Kısıtlar mevcut biçimde (`CONSTRAINT <tablo>_<ad> CHECK`). İndeksler `(owner_id, idea_id)` ve `(owner_id, hypothesis_id)`.
- **Değişmezlik tetikleyicileri** (`events_no_update` biçiminde):
  - `experiments_thresholds_frozen`: `method`, `metric`, `success_threshold`, `stop_threshold`, `deadline`, `hypothesis_id`, `owner_id` ya da `created_at` değişen UPDATE reddedilir.
  - `experiments_result_once`: `result` zaten doluyken yapılan UPDATE reddedilir.
  - `hypotheses_no_update`, `hypotheses_no_delete`, `experiments_no_delete`.

Düzenleme ve silme bu dilimde yok. Tek izinli güncelleme: sonucun bir kez yazılması.

### 2. Geçiş v3 → v4

- `schemaVersion => 4`; `stepByStep` içinde `from3To4`, A2'deki `from2To3` gibi yeniden koşulabilir (tablo, indeks, tetikleyici `IF NOT EXISTS`).
- Üretilenler yeniden üretilir: `dart run drift_dev make-migrations` (`drift_schema_v4.json`, `app_database.steps.dart`, `test/drift/founder_os/generated/**`) ve `dart run build_runner build --delete-conflicting-outputs`.

### 3. Alan (`mobile/lib/domain/experiments/`)

Saf kod: yalnız `mobile/AGENTS.md`'deki içe aktarımlar; `DateTime.now()` yok; Türkçe cümle kurulmaz.

- `Hypothesis`, `HypothesisKind`, `Experiment`, `ExperimentState` (`running`, `overdue`, `resulted`).
- `experimentState(Experiment, DateTime now)`: sonuç varsa `resulted`; yoksa `now` günü `deadline`'dan sonraysa `overdue`; değilse `running`.
- Doğrulama: alan sınırları; `deadline` oluşturma gününden önce olamaz.

### 4. Depo

Arayüz `domain/experiments/experiment_repository.dart`, uygulama `data/experiments/drift_experiment_repository.dart`. Kurucu yöntem ve kurallar `drift_evidence_repository.dart` ile aynı (`_userId`, `_clock`, `newId`, sahip süzgeci, aynı işlemde olay).

- `watchHypotheses(ideaId)`, `watchExperiments(hypothesisId)`.
- `addHypothesis({ideaId, kind, statement})`:
  - Fikir yoksa ya da başka sahibinse `NotFoundError`.
  - Fikir `go` değilse yeni `HypothesisStateError` (`idea_errors.dart`): hipotez yalnız doğrulama adayında açılır.
  - Olay `hypothesis.added` {hypothesisId, kind}, aktör `user`.
- `addExperiment({hypothesisId, method, metric, successThreshold, stopThreshold, deadline})`:
  - Olay `experiment.added` {experimentId, hypothesisId}.
- `recordResult({experimentId, result})`:
  - Sonuç zaten varsa `ExperimentStateError`; ne kayıt ne olay yazılır.
  - Olay `experiment.result_recorded` {experimentId}.
- Geçersiz alan: `ValidationError`. Olay yazımı başarısız olursa işlem geri alınır.
- Sağlayıcı `presentation/experiments/experiment_providers.dart`, `app/bootstrap.dart`'ta bağlanır.

### 5. Belge

`docs/flutter/KAPSAM.md` §4.1'deki olay tipleri listesine üç yeni tip bu planın PR'ında eklenir.

### 6. Canlı veri

Ajan telefona ve canlı veritabanına dokunmaz. Geçiş yalnız tablo ve tetikleyici ekler. APK'yı telefona kurmak ayrı karardır ve yedek yolunu içerir.

## Kapsam

**Değişir:** `mobile/lib/data/db/schema.drift`, `app_database.dart` ve üretilen dosyaları; `mobile/drift_schemas/**`; yeni `mobile/lib/domain/experiments/**`, `mobile/lib/data/experiments/**` ve `mobile/lib/presentation/experiments/experiment_providers.dart`; `mobile/lib/domain/ideas/idea_errors.dart` (yalnız yeni hatalar); `mobile/lib/app/bootstrap.dart` (yalnız bağlama); `mobile/test/**`; rapor.

**Dokunulmaz:** `bridge/**`, `src/**`, ekranlar, `app_tr.arb`, `pubspec.yaml` ve kilit dosyası, var olan tabloların tanımı.

## Görevler

- [ ] **Görev 1: alan (sözleşme 3).** Önce testler: sınırlar (280/281, 200/201, 500/501), `deadline` dünü reddi, `experimentState` üç durumu ve gün sınırı.
- [ ] **Görev 2: şema ve geçiş (sözleşme 1–2).**
  - `schema_test.dart`: her CHECK, FK ve tetikleyici. Eşiklerin her biri, `deadline` ve `hypothesis_id` için ayrı UPDATE reddi; ikinci sonuç yazımı reddi; DELETE reddi.
  - `migration_test.dart`: `migrateAndValidate` v1/v2/v3 → v4; `testWithDataIntegrity` v3 → v4, fikstürde iki sahip, fikir, kanıt, karar ve olaylar korunur; mevcut dosya davaları (yarım kalan geçiş, yeniden açılış, `events` yalnız ekleme).
- [ ] **Görev 3: depo (sözleşme 4).** Bellek içi veritabanı ve `FixedClock`: geçerli eklemeler; `go` olmayan fikirde (`pool`, `researching`, `no_go`, `parked`) hipotez reddi; başka sahip ya da yok fikir; sonucun bir kez yazılması; olay tipi, aktör ve yük; olay yazımı reddedilince geri alma (A2'deki geçici tetikleyici yöntemi).
- [ ] **Görev 4: teslim.** `mobile` klasöründe `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test` (sayı önce ve sonra), `flutter build apk --debug`.

## Kurallar

- Kök `AGENTS.md`, `mobile/AGENTS.md` ve `docs/flutter/KURALLAR.md` geçerlidir.
- Cihaz ve köprü çalıştırılmaz.

## Kabul

- Mimar farkı okur ve testleri kendi kopyasında koşar.
- Codex CTO test matrisini karşı kontrol eder (Y-028 a).
- `risk:orta`: aynı SHA için denetçinin ACCEPT'i de gerekir.
