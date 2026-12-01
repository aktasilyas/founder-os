# BETA-B2: deney kararı (GO, PIVOT, STOP; telefon, veri ve alan)

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049 listesi: şema ve migration, ticari GO kapısı). Y-030 rutin değildir: plan ve teslimde denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017, Y-028 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/<no>-beta-b2` |
| Rapor | `docs/superpowers/reports/2026-12-01-beta-b2-deney-karari-rapor.md` |
| Program | `docs/superpowers/plans/2026-11-30-sprint-programi-alpha-beta.md` §3 (Beta) |
| Bağımlılık | B1 (#171, PR #186) `main`'de; aynı Claude yazan yeri |

## Beş satır

- **Sonuç:** Sonucu yazılmış (ya da süresi geçmiş) her deney için tek, değişmez bir karar kaydı: `go`, `pivot`, `stop` ya da `risk_proceed`. PIVOT aynı işlemde yeni bir hipotez açar.
- **Kural:** `go` yalnız **gerçek** sonuç, **başarı eşiğini karşılayan** değer ve aynı fikre ait, elle girilmiş, destekleyen, en az orta güçte bir kanıtla. Sentetik, belirsiz, eksik ya da eşik altı sonuç `go` olamaz; gerekçe bunu aşmaz. `risk_proceed` ayrı kayıttır ve hiçbir yerde GO sayılmaz.
- **Neden:** K-047 Beta. Kararın belirlenimci kuralı hem alanda hem veritabanında olmalı; B3 bu kapıyı bağımsız negatif testlerle sınar.
- **En küçük kanıt:** alan, şema, geçiş ve depo testleri yeşil; GO kapısı ham SQL ile de (INSERT, REPLACE, UPDATE) aşılamıyor; var olan testler değişmeden geçer.
- **Kapsam dışı:** ekran, fikrin durumunu değiştirmek, Gamma'ya geçiş, gerçek müşteri teması, telefona kurulum.

## Sözleşme

### 1. Tablo `experiment_decisions` (`schema.drift`, `WITHOUT ROWID`)

| Sütun | Tanım |
|---|---|
| `id` | TEXT PK (UUID) |
| `owner_id` | NOT NULL, FK `users` |
| `experiment_id` | NOT NULL, FK `experiments`, UNIQUE (deney başına tek karar) |
| `decision` | `go`, `pivot`, `stop`, `risk_proceed` |
| `rationale` | kırpılmış, 1–500 karakter, denetim karakteri yok |
| `evidence_id` | boş olabilir; FK `idea_evidence`; `go` için zorunlu, ötekilerde boş |
| `pivot_hypothesis_id` | boş olabilir; FK `hypotheses`; `pivot` için zorunlu, ötekilerde boş |
| `decided_at` | INTEGER, `UtcMillisConverter`; `typeof = 'integer'` (CHECK); deneyin `created_at`'ından, `go` ve `pivot`'ta `result_recorded_at`'ından eski olamaz (tablolar arası olduğu için tetikleyici `_time_order`, §2) |

CHECK: `(decision = 'go') = (evidence_id IS NOT NULL)`, `(decision = 'pivot') = (pivot_hypothesis_id IS NOT NULL)`, metin ve tip kuralları B1 biçiminde. İndeks `(owner_id, experiment_id)`.

### 2. Tetikleyiciler (`RAISE(ABORT, …)`, B1 biçimi)

- `experiment_decisions_no_update`, `_no_delete`, `_no_reinsert` (aynı `id`).
- `_one_per_experiment` (BEFORE INSERT): aynı `experiment_id` için karar varsa, yeni kimlik farklı olsa da red. UNIQUE kısıtı tek başına yetmez: `INSERT OR REPLACE` çakışan satırı silme tetikleyicisi koşmadan siler (B1 R1 dersi); BEFORE INSERT tetikleyicisi çakışma çözümünden önce koşar ve bu yolu kapatır.
- `_time_order` (BEFORE INSERT): `NEW.decided_at` deneyin `created_at`'ından, `go` ve `pivot`'ta ayrıca `result_recorded_at`'ından küçükse red.
- `_owner_chain` (BEFORE INSERT): `NEW.owner_id IS NULL` ya da aynı sahibin deneyi yoksa red (`EXISTS`, fail-closed).
- `_needs_result` (BEFORE INSERT): `go` ve `pivot` için deneyin `result_recorded_at`'ı NULL ise red. `stop` ve `risk_proceed` sonuçsuz yazılabilir (süre geçmişliği alanda denetlenir; veritabanı saat bilmez).
- `_go_gate` (BEFORE INSERT, `NEW.decision = 'go'`): aşağıdakilerin hepsi tek `EXISTS` sorgusunda tutmuyorsa red: deney aynı sahibin; `result_source = 'real'` ve `result_ref IS NOT NULL`; değer başarı eşiğini karşılıyor (`higher_is_better` için `result_value >= success_value`, `lower_is_better` için `<=`); deneyin fikri `status = 'go'`; `evidence_id` aynı sahibin ve **aynı fikrin** kanıtı, `kind = 'manual'`, `polarity = 'supports'`, `strength IN ('medium', 'strong')`, `observed_at <= NEW.decided_at`.
- `_pivot_chain` (BEFORE INSERT, `NEW.decision = 'pivot'`): yeni hipotez aynı sahibin, deneyin hipoteziyle **aynı fikrin** ve deneyin kendi hipotezinden farklı değilse red.
- Neden tetikleyici: Dart'taki kural tek savunma olursa ham SQL ve sonraki kod onu atlar (B1 R1 dersi). `WITHOUT ROWID` B1 R1'deki rowid yolunu baştan kapatır.

### 3. Geçiş v4 → v5

`schemaVersion => 5`; `from4To5` B1'deki `from3To4` gibi yeniden koşulabilir (`IF NOT EXISTS`). Üretilenler `make-migrations` ve `build_runner` ile yeniden üretilir. Var olan tablolar ve tetikleyiciler değişmez.

### 4. Alan (`mobile/lib/domain/experiments/decision.dart`)

Saf kod (B1 ile aynı içe aktarım ve saat kuralları).

- `Decision` (`go`, `pivot`, `stop`, `riskProceed`), `ExperimentDecision`, `ResultOutcome` (`pending`, `success`, `stopHit`, `inconclusive`).
- `resultOutcome(Experiment)`: sonuç yoksa `pending`; başarı eşiğini karşılıyorsa `success`; durdurma eşiğini karşılıyorsa (`higher_is_better` için `<= stop_value`) `stopHit`; arada `inconclusive`.
- `DecisionContext`: deneyin kendisi, hipotezinin `ideaId`'si, o fikrin **güncel** `status`'u ve (varsa) kanıtın `ideaId`, `ownerId`, `kind`, `polarity`, `strength`, `observedAt`'ı. Saf kural fikir bağlamını kendisi çözmez; depo sahibin deney → hipotez → fikir zincirini ve kanıtı karar işleminin içinde okuyup verir (tetikleyicinin okuduğu girdinin aynısı).
- `allowedDecisions(DecisionContext, {required DateTime now})`: tetikleyicilerle aynı kararı verir. `go` yalnız `success` + `real` + uygun kanıt; `pivot` sonuç varsa; `stop` sonuç varsa ya da `experimentState == overdue`; `risk_proceed` her zaman (gerekçeyle). Dart ile CHECK ve tetikleyici aynı kararı verir; tablo güdümlü testle eşlenir.

### 5. Depo (`ExperimentRepository`'ye ek; `DriftExperimentRepository`)

- `decide({experimentId, decision, rationale, evidenceId?, pivotKind?, pivotStatement?})`, `watchDecision(experimentId)`.
- Hepsi tek işlemde: önce `DecisionContext` aynı işlemde okunur, sonra saf kural, sonra yazım. Fikir `go` değilse `HypothesisStateError`; deney yok ya da başka sahibinse `NotFoundError`; karar zaten varsa `ExperimentStateError`; izinli değilse yeni `DecisionGateError` (`idea_errors.dart`). Hata durumunda sıfır yazım ve sıfır olay.
- `pivot`: yeni hipotezi (`addHypothesis` kurallarıyla) ve kararı aynı işlemde yazar; olaylar `hypothesis.added` ve `experiment.decided`.
- Olay `experiment.decided` {experimentId, decision}, aktör `user`. Fikrin durumu değişmez.

### 6. Belge

`docs/flutter/KAPSAM.md` §4.1 olay tiplerine `experiment.decided` bu planın PR'ında eklenmiştir.

## Kapsam

**Değişir:** `schema.drift`, `app_database.dart` ve üretilenleri; `mobile/drift_schemas/**`; `domain/experiments/**`; `data/experiments/**`; `domain/ideas/idea_errors.dart` (yalnız yeni hata ve alanlar); `presentation/experiments/experiment_providers.dart`; `mobile/test/**`; rapor.

**Dokunulmaz:** `bridge/**`, `src/**`, ekranlar, `app_tr.arb`, `pubspec.yaml` ve kilit dosyası, var olan tabloların ve tetikleyicilerin tanımı.

## Görevler

- [ ] **Görev 1: alan (sözleşme 4).** Önce testler: `resultOutcome` dört durumu iki yönde ve eşik eşitliğinde; `allowedDecisions` tablosu (kaynak × sonuç × kanıt türü, kutbu, gücü, fikri, tarihi × süre geçmişliği); fikir bağlamı için ortak vakalar: aynı fikir, başka fikrin kanıtı, artık `go` olmayan fikir (yeniden açılmış ya da kararı değişmiş). Bu ortak vakalar Görev 2'de aynı girdilerle şemada da koşar ve iki katman aynı sonucu verir; `rationale` sınırları (500/501) ve denetim karakteri.
- [ ] **Görev 2: şema, tetikleyici ve geçiş (sözleşme 1–3).** `schema_test.dart`, normal uygulama bağlantısında ve ham SQL ile: her CHECK ve FK; ikinci karar **farklı kimlikle** (`INSERT`, `INSERT OR REPLACE`, `INSERT OR IGNORE`) ve **aynı kimlikle** ayrı vakalar, her birinde var olan kararın kimliği ve değerleri ile olay anlık görüntüsü aynı; UPDATE, DELETE; `decided_at` deneyin `created_at`'ından ya da (`go`, `pivot`) `result_recorded_at`'ından eski; `go` için ayrı ayrı: `synthetic`, `unknown`, ref'siz, eşik altı, ara değer, sonuçsuz, fikri `go` olmayan, başka fikrin kanıtı, başka sahibin kanıtı, `brief` kanıt, `contradicts`, `weak`, karardan sonra gözlenmiş kanıt; `pivot` için aynı hipotez, başka fikrin ya da başka sahibin hipotezi. Her redde satır sayısı ve var olan satırlar aynı. Meşru `go`, `pivot`, `stop`, `risk_proceed` geçer. `migration_test.dart`: v1–v4 → v5, `testWithDataIntegrity` v4 → v5 (B1 verisi korunur), yeniden açılış.
- [ ] **Görev 3: depo (sözleşme 5).** Bellek içi veritabanı ve `FixedClock`: dört kararın meşru yolu; her hata türünde sıfır yazım ve sıfır olay; pivotta iki olay ve tek işlem; olay yazımı reddedilince geri alma.
- [ ] **Görev 4: teslim.** `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` (sayı önce ve sonra), `flutter build apk --debug`.

## Kabul

- Mimar farkı okur ve testleri kendi kopyasında koşar; GO kapısının kırmızı kanıtını düzeltme geri alınarak görür.
- Codex CTO test matrisini karşı kontrol eder (Y-028 a) ve B3'ün negatif matrisini bu sözleşmeden yazar.
- Kritik iş: aynı SHA için denetçinin ACCEPT'i gerekir (K-049).
- B3 (bağımsız negatif test paketi) ayrı issue'dur; uygulayıcısı B2'nin uygulayıcısından ayrıdır.
