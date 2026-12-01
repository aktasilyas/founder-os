# BETA-B3 negatif test paketi — rapor

Plan: `docs/superpowers/plans/2026-12-01-beta-b3-negatif-test.md` (blob `a3eabf8`). Issue #192. Dal `is/192-beta-b3`, taban `f0477ca`.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar incelemesi, Codex CTO matris teyidi, denetçi ACCEPT'i; K-049 kritik iş).

## Kaldığı yer

- Görev 1 (fikstür), Görev 2 (matris), Görev 3 (teslim denetimleri) bitti; ilk teslim ucu `8afa34f`.
- Düzeltme turu R1 (#192 yorum 7309011060; kaynak denetçi CHALLENGE 7308839456) uygulandı; yeni uç PR #200'de ve issue'da.
- Sıradaki: yok. Yarım iş yok. İkinci tur gerekirse uygulayıcı durur (Y-020).

## Sonuç

- Yeni dosyalar: `mobile/test/negative/go_gate_fixture.dart`, `mobile/test/negative/go_gate_negative_test.dart`. Ürün kodu, şema, var olan testler değişmedi.
- 90 yeni test (R1 sonrası; ilk teslim 87), **hepsi yeşil**; kırmızı vaka yok, ürün kodunda bulgu yok.
- `dart format --set-exit-if-changed lib test`: 0 değişiklik. `flutter analyze`: sorun yok.
- `flutter test`: önce **2250**, ilk teslim **2337**, R1 sonrası **2340** (2250 + 90); var olan testlerin hepsi aynı sayıda geçer.

## Düzeltme turu R1

1. **Yol kuralı, iki SQL fiili.** `goRejectedBoth` ham SQL yolunu aynı girdiyle hem `INSERT` hem `INSERT OR REPLACE` ile koşar (`_sqlVerbs`); her fiilden sonra 8 tablo anlık görüntüsü aynı. Elle yazılmış iki katmanlı SQL çağrıları da iki fiile genişledi: N2 (`evidence_id` boş), N3 (başka sahibin kararı), N5b (kanıtsız, boş kimlik), N9 (risk kaydından sonra `go`), N11 (501 karakter; kırpılmamış ve boş gerekçe). Bunlar `goRejectedBoth` üzerinden zaten iki fiille koşar: N1, N2 (var olmayan), N3, N4, N5a, N5b, N6, N8 son test, N12.
2. **Pozitif kontroller** her fiil için ayrı testte, ayrı temiz fikstürde: P1 SQL (`INSERT`, `INSERT OR REPLACE`), N7 SQL (iki yön × iki fiil). N8 (27 + 2) ve N10 (a, b) kapsamı aynı kaldı.
3. **N8 son test:** `throwsA(anything)` yerine `rejects` + `sqlError(sqlImmutable)`; 8 tablo anlık görüntüsü denetlenir.
4. Kırmızı vaka çıkmadı.
5. Denetimler: format 0 değişiklik, analyze temiz, `flutter test` 2340/2340 (+3: P1 SQL bir, N7 SQL iki yeni fiil testi).

R1 ucunda uygulayıcının yeniden koştuğu mutasyon minimumu (her biri geri alındı, commit'te yok):

| Gevşetilen şart | Kırmızıya dönen |
|---|---|
| N2 katmanlı: go kapısında `v.id = NEW.evidence_id` → `v.id IS NOT NULL` **ve** `experiment_decisions_evidence` CHECK'i **ve** `evidence_id` FK'sı birlikte kaldırıldı | N2 iki testi (boş ve var olmayan kimlik), N3 üçü, N4 dördü |
| SQL go kapısı: `result_source = 'real'` | N5a ikisi |
| SQL go kapısı: `result_value >= success_value` → `>= stop_value` | N6 `higher` 2 ve 1; N8 son test |
| SQL `result_once`: `success_value` eşitliği | N8 "sonuç yazarken eşik" |
| SQL `one_per_experiment` devre dışı | N10a altı SQL testi |

N2 savunma katmanları: boş kimliği CHECK, var olmayan kimliği FK, ikisini de go kapısının JOIN'i ayrı ayrı reddeder; tek katmanın gevşetilmesi N2'yi yeşil bırakır (öteki katman tutar), üçü birlikte gevşetilince N2 kırmızıya döner. Gerçek negatif kontrol budur.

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
