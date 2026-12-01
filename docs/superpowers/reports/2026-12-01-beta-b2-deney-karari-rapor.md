# BETA-B2 deney kararı: rapor

Plan: `docs/superpowers/plans/2026-12-01-beta-b2-deney-karari.md` (blob `05f28bc`). Issue #190. Dal `is/190-beta-b2`, taban `0f3a657`.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (kritik iş: aynı SHA için denetçi ACCEPT'i gerekir).

## Kaldığı yer

- Son biten: Görev 4 (teslim). Bütün görevler bitti; taslak PR #198.
- Sıradaki: mimar incelemesi, Codex CTO karşı kontrolü, denetçi ACCEPT'i.
- Yarım iş: yok.

## Görevler

### Görev 1: alan

- `lib/domain/experiments/decision.dart`: `Decision`, `ResultOutcome`, `resultOutcome`, `DecisionEvidence`, `DecisionContext`, `ExperimentDecision`, `allowedDecisions`, `validDecisionRationale` (500 karakter).
- `idea_errors.dart`: yeni `DecisionGateError`; `ExperimentStateError`'a yeni alan `conflict` (`resultRecorded` varsayılan, `decided`). B1 çağrıları değişmedi.
- Ortak GO vakaları `test/support/decision_cases.dart` (25 vaka); alan testi `test/domain/experiments/decision_test.dart` (61 test). Aynı vakalar Görev 2'de şemada koşar.
- Denetim: `flutter test test/domain` 1118 yeşil; `flutter analyze` sıfır; biçim temiz; katman ve saat denetimleri boş.
- Taban `flutter test` (0f3a657, ayrı geçici worktree'de): **2084** yeşil.

### Görev 2: şema, tetikleyici ve geçiş

- `schema.drift`: `experiment_decisions` (`WITHOUT ROWID`, `UNIQUE (experiment_id)`, CHECK'ler), indeks `experiment_decisions_owner_experiment_idx`, dokuz tetikleyici: `_no_update`, `_no_delete`, `_no_reinsert`, `_one_per_experiment`, `_owner_chain`, `_time_order`, `_needs_result`, `_go_gate`, `_pivot_chain`. Var olan tablo ve tetikleyiciler değişmedi.
- `app_database.dart`: `schemaVersion => 5`, `from4To5` (yeniden koşulabilir, `IF NOT EXISTS`). `drift_schema_v5.json`, `app_database.steps.dart`, `app_database.g.dart`, `test/drift/.../schema_v5.dart` `make-migrations` ve `build_runner` ile üretildi; `schema_v1–v4.dart` içerikçe değişmedi.
- `schema_test.dart` (+72 test): 25 ortak GO vakası aynı girdiyle şemada (alanla aynı sonuç); her CHECK ve FK; sahiplik zinciri; farklı kimlikle ikinci karar `INSERT`, `INSERT OR REPLACE`, `INSERT OR IGNORE` (üçü de `RAISE(ABORT)` ile reddediliyor, var olan karar ve olaylar aynı); aynı kimlik başka deneyde ve aynı deneyde; UPDATE, `UPDATE OR REPLACE`, DELETE; zaman sırası; `pivot` zinciri; dört meşru karar. Her redde altı tablonun anlık görüntüsü aynı.
- Kırmızı kanıtı: `setUp`'ta `DROP TRIGGER experiment_decisions_go_gate` ile koşu 17 test düşürdü (16 GO vakası ve olmayan kanıt); sonuçsuz ve sonuçtan önceki karar vakalarını öteki tetikleyiciler tutuyor. Geçici değişiklik geri alındı.
- `migration_test.dart` (+8 test; dördü üretilen v1–v4 → v5 basit geçişleri): `testWithDataIntegrity` v4 → v5 (B1 verisi: iki hipotez, sonuçlu ve sonuçsuz deney, kanıt, olaylar korunur); dosyada v4 → v5 (tetikleyici kümesi = eski ∪ B2, kapı geçişle kurulu); yarıda kalmış geçiş; karar yazılmış dosyanın yeniden açılışı.
- Denetim: `flutter test` **2225** yeşil (önce 2084), `flutter analyze` sıfır, biçim temiz.

### Görev 3: depo

- `ExperimentRepository`'ye `decide` ve `watchDecision`; `DriftExperimentRepository` gerçeklemesi; `experimentDecisionProvider` (`experiment_providers.dart`).
- `decide`: girdi uyumu (`go` ↔ `evidenceId`, `pivot` ↔ `pivotKind` + `pivotStatement`; uyuşmazlık `ArgumentError`), gerekçe ve pivot cümlesi işlemden önce doğrulanır. İşlemde: sahibin deneyi → hipotezi → fikri (yoksa `NotFoundError`), fikir `go` değilse `HypothesisStateError`, karar varsa `ExperimentStateError(decided)`, kanıt kimliğe göre (sahibe bakmadan; kural başka sahibi reddeder, tetikleyiciyle aynı girdi) okunur; `DecisionContext` kurulur, `allowedDecisions` izin vermezse `DecisionGateError`. `pivot` yeni hipotezi ve `hypothesis.added` olayını, sonra kararı ve `experiment.decided` olayını aynı işlemde yazar. Fikrin durumu değişmez.
- `test/data/experiments/decision_repository_test.dart` (25 test): dört kararın meşru yolu (olay alanları, pivotta iki olay aynı anda, fikir `go` kalır); `watchDecision` (başka sahip görmez); her hata türünde altı tablonun anlık görüntüsü aynı (sıfır yazım, sıfır olay); 10 `DecisionGateError` vakası; olay yazımı reddedilince geri alma (go, risk_proceed, pivotta iki olayın her biri).
- Kırmızı kanıtı: depodaki `allowedDecisions` denetimi geçici kapatılınca 10 kapı testi düştü (go vakalarını tetikleyici başka hatayla durdurdu; sonuçsuz, süresi geçmemiş `stop` ise yazıldı: veritabanı saat bilmediği için o kural yalnız alandadır). Geri alındı.

### Görev 4: teslim

- `dart format --set-exit-if-changed lib test`: temiz (çıkış 0).
- `flutter analyze`: sıfır bulgu.
- `flutter test`: **2250** yeşil (önce 2084; +166: alan 61, şema 72, geçiş 8, depo 25).
- `flutter build apk --debug`: derlendi.
- Katman (`mobile/AGENTS.md` §3) ve saat denetimleri boş (`clock.dart` arayüz satırı dışında).

## Plandan sapmalar

- Görev 1'de testler koddan önce yazıldı ama ilk koşu dosya kilidi (yarım kalan arka plan `flutter test` süreci) yüzünden kod yazıldıktan sonra yapılabildi; kırmızı aşaması görülmedi. Şema tarafındaki kırmızı Görev 2'de kapı tetikleyicisi düşürülerek görüldü.
- "Var olan testler değişmeden geçer": `migration_test.dart`'taki v1→v2, v2→v3, v3→v4 dosya testleri güncel sürümü sabit yazıyordu (`schemaVersion`, `user_version`, `migrateAndValidate(check, 4)`); B1'in yaptığı gibi yalnız bu 13 sayı `4` → `5` yapıldı ve bir yorum ("sıfırdan kurulan güncel sürümle aynı") düzeltildi. Başka var olan test değişmedi.
- Aynı kimlik ve aynı deneyle ikinci karar iki tetikleyiciye (`_no_reinsert`, `_one_per_experiment`) birden takılıyor ve SQLite'ta hangisinin önce koştuğu sabit değil; bu vaka mesaja bakmadan reddi ve durumun aynı kaldığını denetliyor. `_no_reinsert`'ün kendi mesajı aynı kimlik, başka deney vakasında denetleniyor.
- Pivot zinciri (yeni hipotez aynı sahibin, aynı fikrin, farklı) yalnız şemada denetleniyor; alan kuralında karşılığı yok çünkü depo yeni hipotezi aynı işlemde, deneyin fikrine kendisi açıyor. Ortak vakalar GO kapısını kapsıyor.

## Sorunlar

- Çözülen: durdurulan arka plan `flutter test` koşusu `build/native_assets/windows/sqlite3.dll` dosyasını kilitledi ("Flutter failed to delete file"); süreç kendiliğinden kapandı, yeniden koşu geçti.

## Ertelenen bulgular

- Süresi geçmemiş, sonuçsuz deneyde `stop` yasağı yalnız alanda (veritabanı saat bilmez; plan §2 bunu kabul ediyor). Ham SQL ile böyle bir `stop` yazılabilir; B3'ün negatif matrisinde "yalnız alan" olarak işaretlenmeli.
- `DecisionContext` pivot hipotezini taşımıyor; pivot zinciri yalnız tetikleyicide (bkz. sapmalar).

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
