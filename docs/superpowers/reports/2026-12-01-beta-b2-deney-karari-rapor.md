# BETA-B2 deney kararı: rapor

Plan: `docs/superpowers/plans/2026-12-01-beta-b2-deney-karari.md` (blob `05f28bc`). Issue #190. Dal `is/190-beta-b2`, taban `0f3a657`.

## Durum

Sürüyor.

## Kaldığı yer

- Son biten: Görev 2 (şema, tetikleyici, geçiş).
- Sıradaki: Görev 3 (depo).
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
- `schema_test.dart` (+58 test): 25 ortak GO vakası aynı girdiyle şemada (alanla aynı sonuç); her CHECK ve FK; sahiplik zinciri; farklı kimlikle ikinci karar `INSERT`, `INSERT OR REPLACE`, `INSERT OR IGNORE` (üçü de `RAISE(ABORT)` ile reddediliyor, var olan karar ve olaylar aynı); aynı kimlik başka deneyde ve aynı deneyde; UPDATE, `UPDATE OR REPLACE`, DELETE; zaman sırası; `pivot` zinciri; dört meşru karar. Her redde altı tablonun anlık görüntüsü aynı.
- Kırmızı kanıtı: `setUp`'ta `DROP TRIGGER experiment_decisions_go_gate` ile koşu 17 test düşürdü (16 GO vakası ve olmayan kanıt); sonuçsuz ve sonuçtan önceki karar vakalarını öteki tetikleyiciler tutuyor. Geçici değişiklik geri alındı.
- `migration_test.dart`: `testWithDataIntegrity` v4 → v5 (B1 verisi: iki hipotez, sonuçlu ve sonuçsuz deney, kanıt, olaylar korunur); dosyada v4 → v5 (tetikleyici kümesi = eski ∪ B2, kapı geçişle kurulu); yarıda kalmış geçiş; karar yazılmış dosyanın yeniden açılışı.
- Denetim: `flutter test` **2225** yeşil (önce 2084), `flutter analyze` sıfır, biçim temiz.

## Plandan sapmalar

- Görev 1'de testler koddan önce yazıldı ama ilk koşu dosya kilidi (yarım kalan arka plan `flutter test` süreci) yüzünden kod yazıldıktan sonra yapılabildi; kırmızı aşaması görülmedi. Şema tarafındaki kırmızı Görev 2'de kapı tetikleyicisi düşürülerek görüldü.
- "Var olan testler değişmeden geçer": `migration_test.dart`'taki v1→v2, v2→v3, v3→v4 dosya testleri güncel sürümü sabit yazıyordu (`schemaVersion`, `user_version`, `migrateAndValidate(check, 4)`); B1'in yaptığı gibi yalnız bu 13 sayı `4` → `5` yapıldı ve bir yorum ("sıfırdan kurulan güncel sürümle aynı") düzeltildi. Başka var olan test değişmedi.
- Aynı kimlik ve aynı deneyle ikinci karar iki tetikleyiciye (`_no_reinsert`, `_one_per_experiment`) birden takılıyor ve SQLite'ta hangisinin önce koştuğu sabit değil; bu vaka mesaja bakmadan reddi ve durumun aynı kaldığını denetliyor. `_no_reinsert`'ün kendi mesajı aynı kimlik, başka deney vakasında denetleniyor.
- Pivot zinciri (yeni hipotez aynı sahibin, aynı fikrin, farklı) yalnız şemada denetleniyor; alan kuralında karşılığı yok çünkü depo yeni hipotezi aynı işlemde, deneyin fikrine kendisi açıyor. Ortak vakalar GO kapısını kapsıyor.

## Sorunlar

- Çözülen: durdurulan arka plan `flutter test` koşusu `build/native_assets/windows/sqlite3.dll` dosyasını kilitledi ("Flutter failed to delete file"); süreç kendiliğinden kapandı, yeniden koşu geçti.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
