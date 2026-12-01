# BETA-B3 negatif test paketi — rapor

Plan: `docs/superpowers/plans/2026-12-01-beta-b3-negatif-test.md` (blob `a3eabf8`). Issue #192. Dal `is/192-beta-b3`, taban `f0477ca`.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar incelemesi, Codex CTO matris teyidi, denetçi ACCEPT'i; K-049 kritik iş).

## Kaldığı yer

- Görev 1 (fikstür), Görev 2 (matris), Görev 3 (teslim denetimleri) bitti. Commit'ler dalda; son uç PR'da.
- Sıradaki: yok. Yarım iş yok.

## Sonuç

- Yeni dosyalar: `mobile/test/negative/go_gate_fixture.dart`, `mobile/test/negative/go_gate_negative_test.dart`. Ürün kodu, şema, var olan testler değişmedi.
- 87 yeni test, **hepsi yeşil**; kırmızı vaka yok, ürün kodunda bulgu yok.
- `dart format --set-exit-if-changed lib test`: 0 değişiklik. `flutter analyze`: sorun yok.
- `flutter test`: önce **2250**, sonra **2337** (2250 + 87); var olan testlerin hepsi aynı sayıda geçer.

## Matris eşlemesi

Her red `rejects` ile ölçülür: `ideas`, `decisions`, `suggestions`, `idea_evidence`, `hypotheses`, `experiments`, `experiment_decisions` (kimliğe göre) ve `events` (rowid) anlık görüntüsü önce ve sonra aynı. "İki katman" vakaları aynı girdiyle önce depo (`decide`), sonra ham SQL (`customStatement`, normal uygulama bağlantısı, `foreign_keys = ON`) yolunda koşar.

| # | Testler | Depo reddi | SQL reddi |
|---|---|---|---|
| P1 | depo ve SQL ayrı fikstürde | `go` yazılır; tek yeni olay `experiment.decided` {experimentId, decision}; fikir, deney satırı aynı | `go` yazılır; fikir ve olaylar aynı |
| N1 | sonuçsuz deney | `DecisionGateError(go)` | `decision needs result` ya da `decision go gate` |
| N2 | `evidence_id` boş; var olmayan kimlik | boş: `ArgumentError` (depo ön şartı); yok: `DecisionGateError` | boş ve yok: `decision go gate` (BEFORE tetikleyici CHECK ve FK'dan önce koşar; ikisi de yedek savunma) |
| N3 | başka fikrin kanıtı; başka sahibin fikrinin kanıtı; aynı fikre başka sahibin yazdığı kanıt; başka sahibin local deneye kararı | `DecisionGateError`; başka sahip: `NotFoundError` | `decision go gate`; başka sahip: `decision owner chain` |
| N4 | `brief`, `contradicts`, `weak`, karardan sonra gözlenmiş (her biri ayrı) | `DecisionGateError` | `decision go gate` |
| N5a | `synthetic`, `unknown` (ref ve nitelikli kanıt var, değer 5 ≥ 3) | `DecisionGateError` | `decision go gate` |
| N5b | ref'siz `real`: ham SQL UPDATE `experiments_result_real_ref` CHECK'iyle, depo `ValidationError(resultRef)` ile düşer; deney sonuçsuz kalır, ardından `go` iki katmanda red. Kanıtsız `real`: fikrin hiç kanıtı yok | `DecisionGateError`; kanıt kimliği verilmezse `ArgumentError` | `decision go gate` |
| N6 | `higher_is_better` 2, 1, 0; `lower_is_better` 2, 3, 4 (ara değer, durdurma eşiği, ötesi) | `DecisionGateError` | `decision go gate` |
| N7 | eşiğe tam eşit (`higher` 3, `lower` 1), iki yolda ayrı | `go` kabul | `go` kabul — sözleşmeyle (`>=` / `<=`) aynı, sapma yok |
| N8 | üç durum (oluşturulmuş, sonuçlanmış ara değerli, kararlı) × üç değişiklik (`success_value`, `stop_value`, `direction` eşiklerle birlikte çevrilerek, CHECK geçerli kalsın) × üç fiil (`UPDATE`, `UPDATE OR REPLACE`, `INSERT OR REPLACE`) = 27 test; ayrıca sonuç yazan UPDATE'te eşiği birlikte değiştirmek; deneme sonrası ara değerle `go` yine red | — | `experiment result is written once` ya da `experiments are immutable` |
| N9 | `risk_proceed` depo ile yazılır; fikir ve `decisions` aynı; `go` sayısı 0; aynı deneye sonradan `go` iki katmanda red; `watchDecision` ve `experimentDecisionProvider` `riskProceed` döner, `go` değil. Sonuçsuz deneyde de fikir değişmez | `ExperimentStateError(decided)` | `one decision per experiment` |
| N10a | P1'den sonra farklı kimlikle ikinci karar: depo `go` ve `stop`; SQL `INSERT`, `INSERT OR REPLACE`, `INSERT OR IGNORE` × `go`, `stop` | `ExperimentStateError(decided)` | `one decision per experiment`; karar sayısı 1 |
| N10b | aynı kimlikle `INSERT` ve `INSERT OR REPLACE` (kararsız ikinci deneye: tek-karar tetikleyicisinden ayırmak için); `UPDATE` ve `UPDATE OR REPLACE` × gerekçe, karar, zaman, deney; `stop`'u `go`'ya çevirmek; `DELETE` | — | `experiment decisions are immutable` |
| N11 | 501 karakter (iki katman); kırpılmamış, boş, boşluk (SQL); denetim karakteri (depo) | `ValidationError(rationale)` | `experiment_decisions_rationale_len` |
| N12 | fikir `pool`, `no_go`, `parked` | `HypothesisStateError(status)` | `decision go gate` |
| N13 | `go` ve `stop` için `decided_at < created_at`; `go` için `created_at ≤ decided_at < result_recorded_at`; sınır `decided_at = result_recorded_at` kabul. Kanıt bir gün önce gözlenmiş: yalnız zaman sırası reddetsin | — | `decision time order` |

## Mutasyon örneklemi (uygulayıcının kendi kopyası; geri alındı)

Ürün kodu yalnız yerelde, test koşusu için geçici değiştirildi ve her koşudan sonra `git checkout` ile geri alındı; commit'e girmedi. SQL tetikleyicileri `app_database.g.dart` içindeki metinde gevşetildi (bellek içi veritabanı oradan kurulur).

| Gevşetilen şart | Kırmızıya dönen |
|---|---|
| Alan: `allowedDecisions`'ta `resultSource == real` | N5a `synthetic`, `unknown` (depo yolu) |
| SQL go kapısı: `result_source = 'real'` | N5a ikisi (SQL yolu) |
| SQL go kapısı: `result_value >= success_value` → `>= stop_value` | N6 `higher` 2 ve 1; N8 son test |
| SQL go kapısı: `v.id = NEW.evidence_id` → `v.id IS NOT NULL` | N3 üçü, N4 dördü |
| SQL go kapısı: `v.kind = 'manual'` | N4 `brief` |
| SQL go kapısı: `i.status = 'go'` | N12 üçü |
| SQL `one_per_experiment` devre dışı | N10a altı SQL testi |
| SQL `result_once`: `success_value` eşitliği | N8 "sonuç yazarken eşik" |
| SQL `no_update` devre dışı | N10b dokuz UPDATE testi |
| SQL `time_order`: sonuç kaydı şartı | N13 ikinci test |

Not: N2'nin kendi testleri kanıt kimliği mutasyonunda yeşil kalır, çünkü boş kimliği CHECK (`experiment_decisions_evidence`), var olmayanı FK yedekte reddeder. Plan bu vakada "CHECK ya da FK" bekler; yani sınama savunmanın katmanlı olduğunu gösterir, boşluk değildir.

## Plandan sapmalar

- N5b "kanıtsız" alt vakası, N2 ile örtüşmesin diye "fikrin hiç kanıtı yok" olarak kuruldu; N2 "fikrin nitelikli kanıtı var ama karar ona bağlanmıyor".
- N8'de `direction` değişikliği eşikleri de çevirerek yazıldı; yalnız yönü değiştirmek `experiments_threshold_order` CHECK'ine takılır ve değişmezlik tetikleyicisini sınamazdı.
- N9'daki "hiçbir sorgu ya da sağlayıcı" ölçümü: `go` sayan SQL sorgusu, `watchDecision` ve `experimentDecisionProvider`. Kodda GO kararını okuyan başka bir sorgu ya da sağlayıcı yok (`lib/` taraması).
- Matrise birkaç ek sınır testi eklendi (P1 ve N13 sınır kabulleri, N11 kırpma ve boşluk, N3 başka sahibin kararı); hepsi aynı kapıyı sınar.

## Sorunlar

- Çözülen: ilk koşuda N2 ve N5b'deki `evidence_id = NULL` SQL testi beklenen hata adını `experiment_decisions_evidence` (CHECK) olarak arıyordu; gelen `decision go gate` idi (BEFORE INSERT tetikleyicisi kısıt denetiminden önce koşar). Eşleyici ikisini de kabul edecek biçimde genişletildi; red ve anlık görüntü değişmezliği aynen sınanıyor.
- Açık: yok.

## Ertelenen bulgular

- Mimar notları doğrultusunda: gerekçede denetim karakteri yasağı ve sonuçsuz `stop`'un süre şartı yalnız alandadır; ham SQL'de bunların yazılabilmesi sözleşmedir, bulgu değildir. Testler SQL'de bunları red olarak beklemez.

## İlyas'tan beklenen

- Yok (kabul zinciri: mimar, Codex CTO, denetçi).

## Mimara sorular

- Yok.
