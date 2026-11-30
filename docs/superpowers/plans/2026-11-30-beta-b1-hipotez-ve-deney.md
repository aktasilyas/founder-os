# BETA-B1: hipotez ve deney modeli (telefon, veri ve alan)

| | |
|---|---|
| Sınıf | `risk:orta`: Drift v3 → v4 geçişi; yalnız yeni tablolar, var olan tablolar değişmez |
| Yetki | `YETKILER.md` Y-017, Y-028 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/<no>-beta-b1` |
| Rapor | `docs/superpowers/reports/2026-11-30-beta-b1-hipotez-ve-deney-rapor.md` |
| Program | `docs/superpowers/plans/2026-11-30-sprint-programi-alpha-beta.md` §3 (Beta) |
| Bağımlılık | A4 (#157) birleşmiş; aynı Claude yazan yeri |
| Sürüm | R2: denetçi R1 CHALLENGE ve Codex CTO R1 CHALLENGE (PR #172 yorum 7291463082); R1: denetçi T1 CHALLENGE (yorum 7291118455) |

## Beş satır

- **Sonuç:** Doğrulama adayı bir fikir (`status = go`, A4) hipotez taşır. Her hipotez deneylerle sınanır. Deneyin tek ölçütü, birimi, yönü ve sayısal başarı ile durdurma eşiği deneyden **önce** yazılır ve sonradan değiştirilemez. Sonuç sayısaldır ve kaynağı (sentetik, gerçek, belirsiz) kayıtlıdır.
- **Neden:** K-047 Beta. B2'nin GO/PIVOT/STOP kararı ve B3'ün negatif testleri bu kayda dayanır; serbest metin eşik belirlenimci değerlendirilemez.
- **En küçük kanıt:** alan, şema, geçiş ve depo testleri yeşil; eşik ve sonuç değişikliği her yoldan (UPDATE, DELETE, aynı kimlikle INSERT ya da REPLACE) veritabanında reddediliyor; mevcut testler değişmeden geçer.
- **Maliyet:** tek oturum, tahmin 90–120 dk. Kurucu yükü yok.
- **Kapsam dışı:** ekran ve GO/PIVOT/STOP motoru (B2), gerçek müşteri teması, telefona kurulum.

## Sözleşme

### 1. Tablolar (`schema.drift`)

**`hypotheses`**

| Sütun | Tanım |
|---|---|
| `id` | TEXT PK (UUID) |
| `owner_id` | NOT NULL, FK `users` |
| `idea_id` | NOT NULL, FK `ideas` |
| `kind` | `icp`, `problem`, `channel`, `price`, `willingness_to_pay` |
| `statement` | kırpılmış, 1–280 karakter |
| `created_at` | INTEGER, `UtcMillisConverter` |

**`experiments`**

| Sütun | Tanım |
|---|---|
| `id` | TEXT PK (UUID) |
| `owner_id` | NOT NULL, FK `users` |
| `hypothesis_id` | NOT NULL, FK `hypotheses` |
| `method` | kırpılmış, 1–280 |
| `metric` | kırpılmış, 1–120; ölçülen tek büyüklük (örnek: "ödeme isteyen görüşme") |
| `unit` | kırpılmış, 1–40 (örnek: "kişi", "%", "TL") |
| `direction` | `higher_is_better` ya da `lower_is_better` |
| `success_value` | REAL, NOT NULL, sonlu |
| `stop_value` | REAL, NOT NULL, sonlu; `higher_is_better` için `stop_value < success_value`, `lower_is_better` için `stop_value > success_value` |
| `deadline` | INTEGER, UTC gün başı; oluşturma gününden önce olamaz |
| `result_value` | REAL, boş olabilir; sonlu; aynı `metric` ve `unit` cinsinden |
| `result_source` | boş olabilir; `synthetic`, `real` ya da `unknown` |
| `result_ref` | boş olabilir; kırpılmış, 1–500; kaynak ya da kanıt etiketi |
| `result_recorded_at` | INTEGER, boş olabilir; `>= created_at` |
| `created_at` | INTEGER, `UtcMillisConverter` |

- **Sonuç bütünlüğü (CHECK):** `result_value`, `result_source` ve `result_recorded_at` ya üçü boş ya üçü dolu. Sonuç yokken `result_ref` de boş (`result_ref IS NULL OR result_recorded_at IS NOT NULL`). Sonuç varsa `real` için `result_ref` zorunlu, `synthetic` ve `unknown` için isteğe bağlı. Sonuç doluyken her değer kendi tipinde ve aralığında.
- **SQLite NaN davranışı:** SQLite, REAL sütuna yazılan NaN'ı NULL'a çevirir. Bu yüzden eşiklerde NaN `NOT NULL` ile, `result_value`'da kısmi sonuç kuralıyla reddedilir; ikisi de testte ayrı sınanır.
- **Sonlu değer:** REAL sütunlarda NaN ve sonsuz reddedilir (CHECK `x = x AND x BETWEEN -1e15 AND 1e15`).
- **Etiket gerçeklik kanıtı değildir:** `real` yalnız kurucunun beyanıdır. B2, `synthetic` ve `unknown` sonuçla ticari GO vermez; `real` için de ayrı kanıt kuralı B2'dedir. B1 değerlendirme yapmaz.
- Kısıtlar mevcut biçimde (`CONSTRAINT <tablo>_<ad> CHECK`). İndeksler `(owner_id, idea_id)` ve `(owner_id, hypothesis_id)`.

### 2. Değişmezlik ve sahiplik tetikleyicileri

`events_no_update` biçiminde, `RAISE(ABORT, ...)`:

- `hypotheses_no_update`, `hypotheses_no_delete`, `experiments_no_delete`.
- `experiments_insert_empty` (BEFORE INSERT): yeni deneyde `result_value`, `result_source`, `result_ref` ve `result_recorded_at`'ın hepsi NULL değilse reddedilir. Sonuç yalnız aşağıdaki tek UPDATE ile yazılır; bekleyen deney → sonuç geçişi atlanamaz.
- `experiments_result_once` (BEFORE UPDATE): yalnız tek geçişe izin verir: eski satırda `result_recorded_at IS NULL`, yeni satırda dört sonuç sütunu geçerli; `id`, `owner_id`, `hypothesis_id`, `method`, `metric`, `unit`, `direction`, `success_value`, `stop_value`, `deadline`, `created_at` aynı (`IS` ile karşılaştırılır). Öteki her UPDATE reddedilir.
- `hypotheses_no_reinsert`, `experiments_no_reinsert` (BEFORE INSERT): aynı `id` zaten varsa reddedilir. Neden: `INSERT OR REPLACE` satırı silip yeniden yazar; SQLite, `recursive_triggers` kapalıyken bu silmede DELETE tetikleyicisini çalıştırmaz.
- `hypotheses_owner_chain` (BEFORE INSERT): `WHEN NEW.owner_id IS NULL OR NOT EXISTS (SELECT 1 FROM ideas WHERE id = NEW.idea_id AND owner_id = NEW.owner_id)` reddedilir.
- `experiments_owner_chain` (BEFORE INSERT): `WHEN NEW.owner_id IS NULL OR NOT EXISTS (SELECT 1 FROM hypotheses WHERE id = NEW.hypothesis_id AND owner_id = NEW.owner_id)` reddedilir.
- Neden `EXISTS`: ham FK sahip eşitliğini sağlamaz ve NULL'ı reddetmez; `NEW.owner_id <> (SELECT ...)` ise NULL'da ya da ana satır yokken bilinmeyen döner ve tetikleyici çalışmaz. `EXISTS` ana satır yok, ana satırın sahibi NULL ya da başka sahip durumlarının üçünde de reddeder (fail-closed).

### 3. Geçiş v3 → v4

- `schemaVersion => 4`; `stepByStep` içinde `from3To4`, A2'deki `from2To3` gibi yeniden koşulabilir (tablo, indeks, tetikleyici `IF NOT EXISTS`).
- Üretilenler yeniden üretilir: `dart run drift_dev make-migrations` (`drift_schema_v4.json`, `app_database.steps.dart`, `test/drift/founder_os/generated/**`) ve `dart run build_runner build --delete-conflicting-outputs`.

### 4. Alan (`mobile/lib/domain/experiments/`)

Saf kod: yalnız `mobile/AGENTS.md`'deki içe aktarımlar; `DateTime.now()` yok; Türkçe cümle kurulmaz.

- `Hypothesis`, `HypothesisKind`, `Experiment`, `Direction`, `ResultSource`, `ExperimentState` (`running`, `overdue`, `resulted`).
- `experimentState(Experiment, DateTime now)`: sonuç varsa `resulted`; yoksa `now`'ın UTC günü `deadline`'dan sonraysa `overdue`; değilse `running`.
- **Doğrulama, A2 ile aynı kurallar:** A2'deki denetim karakteri kuralı (`evidence.dart` `_hasControl`) `domain/common/text_rules.dart`'a taşınır ve iki alan da onu kullanır; davranışı değişmez. Gün sınırı A2'deki UTC gece yarısı kuralıyla aynıdır. Dart doğrulaması ile CHECK aynı kararı verir; ham SQL ile CHECK'e takılan her değer Dart'ta da reddedilir.

### 5. Depo

Arayüz `domain/experiments/experiment_repository.dart`, uygulama `data/experiments/drift_experiment_repository.dart`. Kurucu yöntem ve kurallar `drift_evidence_repository.dart` ile aynı (`_userId`, `_clock`, `newId`, sahip süzgeci, aynı işlemde olay).

- `watchHypotheses(ideaId)`, `watchExperiments(hypothesisId)`: yalnız aynı sahibin zinciri.
- `addHypothesis({ideaId, kind, statement})`:
  - Fikir yoksa ya da başka sahibinse `NotFoundError`.
  - Fikir `go` değilse yeni `HypothesisStateError` (`idea_errors.dart`).
  - Olay `hypothesis.added` {hypothesisId, kind}, aktör `user`.
- `addExperiment({hypothesisId, method, metric, unit, direction, successValue, stopValue, deadline})`:
  - Hipotez yoksa ya da başka sahibinse `NotFoundError`; bağlı fikir artık `go` değilse `HypothesisStateError`.
  - Olay `experiment.added` {experimentId, hypothesisId}.
- `recordResult({experimentId, value, source, ref})`:
  - Deney yoksa ya da başka sahibinse `NotFoundError`; sonuç zaten varsa `ExperimentStateError`; bağlı fikir artık `go` değilse `HypothesisStateError`.
  - Olay `experiment.result_recorded` {experimentId, source}.
- **Fikir `go` olmaktan çıkarsa** (yeniden açma): yeni hipotez, deney ve sonuç reddedilir; var olan kayıtlar silinmez ve okunur. B2 kararı sırasında durumu yeniden denetler.
- Hata durumlarında **sıfır yazım ve sıfır olay**. Geçersiz alan: `ValidationError`. Olay yazımı başarısız olursa işlem geri alınır.
- Sağlayıcı `presentation/experiments/experiment_providers.dart`, `app/bootstrap.dart`'ta bağlanır.

### 6. Belge

`docs/flutter/KAPSAM.md` §4.1'deki olay tipleri listesine üç yeni tip bu planın PR'ında eklenmiştir.

### 7. Canlı veri

Ajan telefona ve canlı veritabanına dokunmaz. Geçiş yalnız tablo ve tetikleyici ekler. APK'yı telefona kurmak ayrı karardır ve yedek yolunu içerir.

## Kapsam

**Değişir:** `mobile/lib/data/db/schema.drift`, `app_database.dart` ve üretilen dosyaları; `mobile/drift_schemas/**`; yeni `mobile/lib/domain/experiments/**`, `mobile/lib/data/experiments/**`, `mobile/lib/domain/common/text_rules.dart` ve `mobile/lib/presentation/experiments/experiment_providers.dart`; `mobile/lib/domain/evidence/evidence.dart` (yalnız denetim karakteri kuralını ortak dosyaya taşımak); `mobile/lib/domain/ideas/idea_errors.dart` (yalnız yeni hatalar); `mobile/lib/app/bootstrap.dart` (yalnız bağlama); `mobile/test/**`; rapor.

**Dokunulmaz:** `bridge/**`, `src/**`, ekranlar, `app_tr.arb`, `pubspec.yaml` ve kilit dosyası, var olan tabloların tanımı.

## Görevler

- [ ] **Görev 1: alan (sözleşme 4).** Önce testler: sınırlar (280/281, 120/121, 40/41, 500/501); NUL ve C0 reddi (sekme, satır sonu, satır başı hariç); NaN, sonsuz ve aralık dışı değer reddi; yön ile eşik sırası (iki yön, eşit eşik reddi); `deadline` dünü reddi; `experimentState` üç durumu ve UTC gün sınırı. A2'nin mevcut kanıt testleri taşımadan sonra değişmeden yeşil.
- [ ] **Görev 2: şema, tetikleyici ve geçiş (sözleşme 1–3).**
  - `schema_test.dart`, normal uygulama bağlantısında: her CHECK ve FK; sonuç üçlüsünün kısmi dolumu; `real` ile boş `result_ref`; `result_recorded_at < created_at`; NaN. Kilitli her sütun ve `id` için ayrı UPDATE reddi; ikinci sonuç yazımı reddi; sonuç sütunlarını boşaltma reddi; DELETE reddi; aynı kimlikle `INSERT` ve `INSERT OR REPLACE` reddi ve eşiğin değişmediği; başka sahibin fikrine hipotez ve başka sahibin hipotezine deney reddi.
  - R2 eklemeleri (ham SQL): yeni deney INSERT'inde dört sonuç sütunundan her biri tek başına doluyken ve dördü birlikte geçerli doluyken red; tek başına `result_ref` red; ardından boş INSERT → tek geçerli UPDATE geçer, ikinci UPDATE red. İki tabloda `owner_id = NULL` red; olmayan `idea_id` ya da `hypothesis_id` ile red; eşiklerde NaN (NULL'a döner) red; `result_value` NaN ile sonuç UPDATE'i red. Her redde satır sayısı ve var olan satır değişmez.
  - `migration_test.dart`: `migrateAndValidate` v1/v2/v3 → v4; `testWithDataIntegrity` v3 → v4, fikstürde iki sahip, fikir, kanıt, karar ve olaylar korunur; mevcut dosya davaları (yarım kalan geçiş, yeniden açılış, `events` yalnız ekleme); deney yazılmış bir dosyanın kapatılıp yeniden açılınca aynı satırı ve tetikleyicileri taşıması.
- [ ] **Görev 3: depo (sözleşme 5).** Bellek içi veritabanı ve `FixedClock`: geçerli eklemeler; `go` olmayan fikirde (`pool`, `researching`, `no_go`, `parked`) hipotez reddi; fikir yeniden açıldıktan sonra yeni deney ve sonuç reddi ve eski kayıtların okunması; üç yöntemde başka sahip ve yok kimlik için `NotFoundError` ile sıfır yazım ve sıfır olay; sonucun bir kez yazılması; olay tipi, aktör ve yük; olay yazımı reddedilince geri alma (A2'deki geçici tetikleyici yöntemi). Codex CTO'nun test matrisi bu listeye dahildir.
- [ ] **Görev 4: teslim.** `mobile` klasöründe `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test` (sayı önce ve sonra), `flutter build apk --debug`.

## Kurallar

- Kök `AGENTS.md`, `mobile/AGENTS.md` ve `docs/flutter/KURALLAR.md` geçerlidir.
- Cihaz ve köprü çalıştırılmaz.

## Kabul

- Mimar farkı okur ve testleri kendi kopyasında koşar.
- Codex CTO test matrisini karşı kontrol eder (Y-028 a).
- `risk:orta`: aynı SHA için denetçinin ACCEPT'i de gerekir.
