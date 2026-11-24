# Mobil ve web farkları

Mobilde webden farklı olan her şey buraya bir satır olarak yazılır (Konu · Web · Mobil · Neden). Web kodu yalnızca okunur; fark mobil tarafta kalır.

| Konu | Web | Mobil | Neden |
|---|---|---|---|
| Kural sayfası metinleri (K1-K5) | Engel tek cümledir (`violationText`), ör. "Araştırmada zaten bir fikir var. Önce onu karara bağla." | Başlık durumu söyler ("Araştırmada zaten bir fikir var", "İki aktif proje var", "Kabul edilmiş araştırma dosyası yok", "Bu fikir havuzda yeni", "Bir projede {n} gündür kanıt yok" / "Bir projede hiç kanıt yok"); gövde tek paragraftır, kuralın neden var olduğunu da söyler. K kod etiketi gösterilmez, ayrı neden satırı yoktur; K1'de ilgili fikir kutuda (başlık, chevron) ve eylem "Fikre git"; gerekçe alanı açık gelir. Web'le birebir engel metni (`violationMessage`) tek satırlık bildirimlerde ve testte kalır | Figma `Mobil v1` (A4, C2) metinleri; mimar kararı (M2 planı Görev 2) |
| A10 Park kartı | Park etiketi ve yeniden bakma tarihi tek etikette | Etiket yalnız "Park"; altında ayrı satır "Yeniden bak: 12 Ocak 2027" (`utcDate`) | Birleşik etiket 390 birim ekranda iki satıra kırılıyor; Figma kısa biçim kullanıyor, ek kısaltma üretilmedi (M2 planı Görev 2) |
