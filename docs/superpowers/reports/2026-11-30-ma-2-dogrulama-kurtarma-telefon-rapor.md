# MA-2 raporu: doğrulamada takılan işi telefondan kurtarma, telefon

Plan: `docs/superpowers/plans/2026-11-30-ma-2-dogrulama-kurtarma-telefon.md`. Issue #120. Dal `is/120-ma-2-kurtarma-telefon`. Uygulayan: Claude Code (Sonnet 5.5).

## Durum

Sürüyor. Başlangıç: 30 Kasım 2026, 10:04.

## Kaldığı yer

- Son biten görev: Görev 1 (ağ geçidi).
- Sıradaki: Görev 2 (durum ve ekran).
- Yarım iş: yok.

## Test sayısı

- Önce: 1237 (`flutter test`, `main` `a594fd1`).

## Plandan sapmalar

1. **`retry` dönüş türü `Future<TeamJob?>`** (plan yalnız imzayı `retry(jobId, {String? note})` diye veriyordu). Denetçinin 6. sınırı ("başarı iletisi, dönen işin aşamasına göre seçilir") ve sözleşmenin "Telefon yeni işin `stage` alanından geliştiriciye gittiğini anlar" satırı dönen işi gerektiriyor. Bunun için `lib/domain/team/team_decoding.dart`'a tek satırlık `decodeJob` eklendi (kapsam listesinde yok; saf çözücü, mevcut `_job`'u açar). `201` ve çözülemeyen gövde `addRequest` gibi başarıdır (null).
2. **Not kırpılır; boş not gövdesiz gider.** Sözleşmede köprü de kırpıyor; telefon boş notu göndermez, böylece eski köprüyle de aynı istek gider.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
