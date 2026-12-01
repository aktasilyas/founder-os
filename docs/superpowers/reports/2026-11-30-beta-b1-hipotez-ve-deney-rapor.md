# BETA-B1 rapor: hipotez ve deney modeli (telefon)

- **Plan:** `docs/superpowers/plans/2026-11-30-beta-b1-hipotez-ve-deney.md` (blob `d4dfb8b`)
- **Issue:** #171 · **Dal:** `is/171-beta-b1` · **Taban:** `e4131b3`
- **Uygulayan:** Claude Code, tek oturum (Y-011 ile CTO başlattı; yetki Y-017, Y-028). Alt ajan kullanılmadı.

## Durum

Sürüyor.

## Kaldığı yer

- Son biten: Görev 1 (alan).
- Sıradaki: Görev 2 (şema, tetikleyici, geçiş).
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

## Plandan sapmalar

- Yok (şimdilik).

## Sorunlar

- Yok.

## Ertelenen bulgular

- Yok.

## İlyas'tan beklenen

- Yok (kabul, mimar ve denetçi incelemesinden sonra).

## Mimara sorular

- Yok.
