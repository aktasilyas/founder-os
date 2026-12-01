# BETA-B2 deney kararı: rapor

Plan: `docs/superpowers/plans/2026-12-01-beta-b2-deney-karari.md` (blob `05f28bc`). Issue #190. Dal `is/190-beta-b2`, taban `0f3a657`.

## Durum

Sürüyor.

## Kaldığı yer

- Son biten: Görev 1 (alan).
- Sıradaki: Görev 2 (şema, tetikleyici, geçiş).
- Yarım iş: yok.

## Görevler

### Görev 1: alan

- `lib/domain/experiments/decision.dart`: `Decision`, `ResultOutcome`, `resultOutcome`, `DecisionEvidence`, `DecisionContext`, `ExperimentDecision`, `allowedDecisions`, `validDecisionRationale` (500 karakter).
- `idea_errors.dart`: yeni `DecisionGateError`; `ExperimentStateError`'a yeni alan `conflict` (`resultRecorded` varsayılan, `decided`). B1 çağrıları değişmedi.
- Ortak GO vakaları `test/support/decision_cases.dart` (25 vaka); alan testi `test/domain/experiments/decision_test.dart` (61 test). Aynı vakalar Görev 2'de şemada koşar.
- Denetim: `flutter test test/domain` 1118 yeşil; `flutter analyze` sıfır; biçim temiz; katman ve saat denetimleri boş.
- Taban `flutter test` (0f3a657, ayrı geçici worktree'de): **2084** yeşil.

## Plandan sapmalar

- Görev 1'de testler koddan önce yazıldı ama ilk koşu dosya kilidi (yarım kalan arka plan `flutter test` süreci) yüzünden kod yazıldıktan sonra yapılabildi; kırmızı aşaması görülmedi. Şema tarafındaki kırmızı Görev 2'de eski şemaya karşı görülecek.

## Sorunlar

- Çözülen: durdurulan arka plan `flutter test` koşusu `build/native_assets/windows/sqlite3.dll` dosyasını kilitledi ("Flutter failed to delete file"); süreç kendiliğinden kapandı, yeniden koşu geçti.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
