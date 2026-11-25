# Ofis görünümü: kararlar ve parçalar

Durum: tasarım onaylandı, kod K4 planında (25 Kasım 2026). Yerleşim ve durum kuralları: `docs/flutter/D-EKRANLAR.md` "D1 Bugün (ofis)".

## İlyas'ın kararları

- Amaç: ekrana bakınca gerçek bir ofis ortamı görmek ve ekibin çalıştığını anlamak; motive edici olmalı, görseller iyi olmalı.
- Yol: çizilmiş izometrik ofis sahnesi, karakterler masalarında durum değiştirir (yürüme yok). Oyun motoru yok.
- Tarz: A (yumuşak izometrik vektör illüstrasyon, uygulamanın renkleriyle). Piksel-art elendi.
- Sahne tek resim değil, parçalardan kurulur: boş oda + masa yerleri + rol başına karakter. Yeni masa ya da rol yeniden çizim gerektirmez.

## Parçalar (Figma "Founder OS — Mobil", fileKey `mKBkVjVj1L3Snc8WACw0YW`)

Her karakter çizimi tek satırda dört poz içerir, soldan sağa: çalışıyor, bitirdi, takıldı, seni bekliyor. Dört poz tek üretimde çizildiği için aynı kişi; pozlar ayrı ayrı üretilmez.

| Parça | Düğüm | Not |
|---|---|---|
| Geliştirici | `29:559` | "seni bekliyor" pozunda yüz endişeli; düzeltilecek |
| Araştırmacı | `29:868` | |
| Şef | `29:1189` | |
| İnceleyici | `29:1534` | |
| Boş oda | `29:1819` | 1170 × 1400; zemin boş, karo ızgarası var |
| Tarz örnekleri (kullanılmayacak) | `28:509` (izometrik), `28:510` (piksel-art) | |

Kaba birleştirme denemesi: `docs/flutter/ofis/taslak.png` (ekran görüntülerinden, arka plan kabaca silinerek; son görsel değil).

## Dışa aktarılan parçalar (`docs/flutter/ofis/parcalar/`)

Figma'dan saydam zeminli PNG olarak alındı (25 Kasım). Kaynak her zaman Figma'dır; parça değişirse yeniden dışa aktarılır.

- `<rol>_<poz>.png` (512 × 640): rol `arastirmaci`, `sef`, `gelistirici`, `inceleyici`; poz `calisiyor`, `bitti`, `takildi`, `bekliyor`. Dört poz aynı çizimden kesildi; masa ve sandalye her pozda aynı yerde.
- `avatar_<rol>.png` (192 × 192): `calisiyor` pozunun baş bölgesi.
- `oda.png` (1170 × 1400): boş oda.

Figma'da saydam zeminli kopyalar: çerçeve `Ofis parçaları (dışa aktarım)` (`parça/arastirmaci` `39:5238`, `parça/sef` `39:5507`, `parça/gelistirici` `39:5803`, `parça/inceleyici` `39:6065`, `parça/oda` `39:6350`).

## Açık

- `gelistirici_bekliyor.png` pozunda yüz endişeli; İlyas isterse yeniden çizilir (tek karakterin dört pozu yeniden üretilir).
- Köprü aynı anda tek ajan çalıştırıyor; ofiste aynı anda en çok bir karakter çalışır. Projeler arası paralel koşu ayrıca konuşulacak.
- Yeni rol (tasarımcı ajan) gelince: dört pozluk tek çizim + `OfficeLayout.slots` içine bir satır.
