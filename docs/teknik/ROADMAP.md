# Founder OS yol haritası

Kurucu görünümü. Bakımı Lider'dedir; her paket kabulünde bir belge PR'ıyla güncellenir. Bu dosya yetki, kapsam ya da kapı geçme onayı değildir: yetki `docs/yonetim/ISLETIM.md`'de, kararlar `docs/yonetim/KARARLAR.md`'de, açık güvenlik maddeleri `docs/yonetim/P0.md`'dedir. Güncel iş durumu dosyada değil, GitHub issue ve PR'larındadır. Yüzde ilerleme uydurulmaz.

Son güncelleme: 12 Aralık 2026. Önceki sürüm ve ayrıntılı geçmiş arşivdedir.

**Hedef:** güvenli, düşük maliyetli, sürdürülebilir gelir üreten yarı otonom ürün stüdyosu. Kurucu operasyonu değil önemli kararları yönetir.

**Durum anahtarı:** ✅ kabul edildi · 🟡 sürüyor · ⚪ başlanmadı · ⛔ kapı kapalı.

## 1. Şimdi: Kapılı Hat geçişi

Paket tanımları nihai işletim modeli raporundadır (`docs/reference/2026-12-02-nihai-isletim-modeli-arastirma-raporu.md`, H bölümü). Negatif testi geçmeyen paket kabul edilmez; tarih geldi diye açılmaz.

| Sıra | Paket | Durum | Not |
|---|---|---|---|
| 1 | GP-00 geçiş kaydı | ✅ | |
| 2 | GP-02 köprü CI, GP-03 mobil CI | ✅ | Derleme ve test GitHub koşucusunda bağımsız koşar |
| 3 | GP-04 kapı (`kapi`), nöbet | ✅ | |
| 4 | GP-01 hesap hazırlığı, GP-12a sır temizliği | 🟡 | Kurucu adımları; kayıt #267 ve #270 |
| 5 | GP-05 kural kümeleri, zorunlu tek denetim | 🟡 | Uygulandı; Denetçi'nin son teyidi bekleniyor (#278) |
| 6 | **GP-08 kesim:** `ISLETIM.md`, iki skill, eski girişlerin kalkması | 🟡 | #286 |
| 7 | GP-09a bulut ortamı ve iki görev (yalnız test istemiyle) | 🟡 | #319. Ortam kuruldu; iki test görevi kurucuda |
| 8 | GP-06 Bulut Kapısı | ⚪ | Test matrisi #322. Bütün gruplar geçmeden gözetimsiz bulut açılmaz |
| 9 | GP-09b görevler gerçek iş alır; R0 ve R1'de otomatik birleştirme | ⛔ | GP-06 ve kurucunun "gözetimsiz bulut açık" kararı. Yön, sıra ve uyandırma biçimi #320 |
| — | CI maliyeti: aynı ağaç kanıtı (#312, #314, #313, #318) | 🟡 | `main`'de; ilk atlanan `main` koşusunun canlı kanıtı bekleniyor (#313) |
| — | Onaydan sonra `kapi`'nin kendiliğinden koşması (#321) | 🟡 | `main`'de; canlı kanıt ilk R2 ya da R3 onayında |
| — | GP-10 kuyruk ve etiket dönüşümü, GP-07 arşiv, GP-11 bekleyen teslimler | ⚪ | Kritik yolda değil |
| — | Sprint B: GP-12b–GP-15 yerel P0'lar, GP-16 ölçüm, GP-17–GP-19 provalar, GP-20 denetim | ⚪ | |

## 2. Kapılar

| Kapı | Durum | Açan |
|---|---|---|
| Bulut Kapısı (gözetimsiz bulut geliştirme) | ⛔ | GP-06'nın bütün grupları ve kurucu kararı |
| Yerel Kapı (köprünün gözetimsiz yerel yürütmesi) | ⛔ | `P0.md`'deki koşul ve ayrı kurucu kararı; takvimde değil |
| AUTONOMY-READY | ⛔ | KR-014'teki sıra; nihai kabul kurucunun R3 PR'ı |
| Ticari başlatma | ⛔ | AUTONOMY-READY ve ayrı ticari karar |

## 3. Ürün hattı

Ana akış önce gelir: fikir → ajan takımı → ürün. Yan özellikler ikinci plandadır.

| Faz | Durum | Hedef |
|---|---|---|
| F0 güvenlik temeli | 🟡 | Köprü sertleştirme kabul edildi; düşük yetkili yerel yürütme ertelendi (Yerel Kapı); kalanlar `P0.md` |
| F1 şirket çekirdeği | 🟡 | Şirket süreci telefondan uçtan uca; hedefler ve günlük özet birleşti. Karar kuyruğu ve günlük plan başlamadı |
| F2 fırsat radarı | ⚪ | İzinli kaynaklardan kanıtlı fırsat kartları |
| F3 şirket hafızası | ⚪ | Sürümlü dersler, karar ve kanıtlar |
| F4 doğrulama | ⚪ | Küçük deney, ödeme isteği, devam/pivot/bırak kararı |
| F5 ilk ürün ve yayın, ilk gelir | ⛔ | Ticari başlatma kararına dek askıda |
| F6 büyüme ve medya, F7 yarı otonom portföy | ⚪ | Satışa ve yayına dönük kısımları askıda |

Sentetik ve deneysel ürünler yalnız sistemi kanıtlamak için yapılır; sentetik sonuç ticari karar girdisi olamaz (KR-013).

## 4. Bakım

- ✅ yalnız kabul ölçütü, kanıt ve gereken onay varsa konur.
- Denetçi durumları kanıtla karşılaştırır.
- Ajan mimarisi için bekleyen araştırma listesi: #287 (tetiği oradadır; yol haritasını değiştirmez).
