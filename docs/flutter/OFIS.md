# Ofis görünümü: kararlar ve parçalar

Durum: tasarım aşaması (25 Kasım 2026). Kod K3'ten sonra, ayrı bir planla.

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

## Açık

- Parçaların repoya aktarımı: Figma'dan SVG olarak dışa aktarılmalı (mimarın ortamı Figma indirme adreslerine ulaşamıyor; İlyas elle dışa aktarır ya da başka yol bulunur).
- Masa yerleri: zemin ızgarasında kaç yer, hangi koordinatlar; telefonda oda mı kayar, sahne mi küçülür.
- Konuşma balonu (son `tool` olayı) ve durum geçişlerinin hareketi.
- Yeri: "Bugün" sekmesi (şu an boş).
- Köprü aynı anda tek ajan çalıştırıyor; ofisin canlı durması için projeler arası paralel koşu ayrıca konuşulacak.
- Figma çağrı sınırı (A17): 25 Kasım'da bu iş için 13 çağrı harcandı.
