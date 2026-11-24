# Dilim 2 düzeltmeleri — rapor

Plan: `docs/superpowers/plans/2026-11-24-dilim-2-duzeltmeler.md`

## Durum

Bitti. A1 ve A2 kapatılabilir.

| Görev | Durum | Doğrulama |
|---|---|---|
| 1. Kaynak linki tam bir adres olmalı (A1) | Bitti (`fc6ef39`) | `npm run typecheck && npm test`: 102/102; `skill iskeleti şemayla uyumlu` geçti |
| 2. Kaynak linkinde alan adı görünsün (A2) | Bitti | `npm run typecheck && npm test && npm run build`: 103/103, derleme temiz. Tarayıcıda geçici veritabanıyla bakıldı: link metinleri `reddit.com` ve `news.ycombinator.com`, tam adres `title` içinde, `rel="noopener noreferrer"` değişmedi. Geçici veritabanı silindi |

## Plandan sapmalar

| Sapma | Neden |
|---|---|
| Görev 1, Step 2'de üç test satırı kaldı (plan ikisini bekliyordu): `yalnız şema`, `noktasız alan adı` ve `boşluklu adres` | Önceki kural yalnızca `^https?://` önekine bakıyordu, bu yüzden boşluklu adres de geçiyordu. Yeni kuralla üçü de reddediliyor; beklenen sonuçtan daha sıkı, sapma yok sayılabilir |
| `SourceUrl` ayrıca boşluk içeren her değeri reddediyor | `new URL()` baştaki ve sondaki boşluğu kırpıp adresi kabul ediyor; kaynak alanında boşluk hiçbir zaman geçerli değil |

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

`ACIK-KONULAR.md` A8 ve A9 hâlâ açık: Dilim 2'nin gerçek bir fikirle uçtan uca kullanımı ve ilk kullanım notları.

## Mimara sorular

Yok.
