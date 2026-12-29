# Founder OS yol haritası

Kurucu görünümü. Bakımı Lider'dedir; her paket kabulünde bir belge PR'ıyla güncellenir. Bu dosya yetki, kapsam ya da kapı geçme onayı değildir: yetki `docs/yonetim/ISLETIM.md`'de, kararlar `docs/yonetim/KARARLAR.md`'de, açık güvenlik maddeleri `docs/yonetim/P0.md`'dedir. Güncel iş durumu dosyada değil, GitHub issue ve PR'larındadır. Yüzde ilerleme uydurulmaz.

Son güncelleme: 29 Aralık 2026 (F4 satırı ve 4. bölüm); öteki satırlar 26 Aralık durumundadır. Önceki sürüm ve ayrıntılı geçmiş arşivdedir.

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
| 7 | GP-09a bulut ortamı ve iki görev | ✅ | #319 |
| 8 | GP-06 Bulut Kapısı | 🟡 | Denetçi kısmi kabul; ölçülmeyen maddeler kurucunun risk kabulüyle açık kaldı (#322) |
| 9 | GP-09b görevler gerçek iş alır; R0 ve R1'de otomatik birleştirme | 🟡 | 20 Aralık'ta açıldı (KR-033, #327). İlk gerçek R0 otomatik birleşmesi: PR #361 (`2597b64`, 21 Aralık; birleştirme commit'i, kurucu onayı olmadan) |
| — | CI maliyeti: aynı ağaç kanıtı (#312, #314, #313, #318) | 🟡 | `main`'de ama atlama kapalı (`.github/kapi/ayar.json` `on_kontrol_atlama: false`, #340); maliyet yolu etki matrisidir (#367) |
| — | Onaydan sonra `kapi`'nin kendiliğinden koşması (#321) | 🟡 | `main`'de; canlı kanıt PR #394 (R2): 23 Aralık onayı `onay` koşusunu (51426547748), o da `kapi` koşusunu (51426596900, `workflow_run`) başlattı; elle tetikleme yok |
| — | GP-10 kuyruk ve etiket dönüşümü, GP-07 arşiv, GP-11 bekleyen teslimler | ⚪ | Kritik yolda değil |
| — | Sprint B: GP-12b–GP-15 yerel P0'lar, GP-16 ölçüm, GP-17–GP-19 provalar, GP-20 denetim | ⚪ | |

## 2. Kapılar

| Kapı | Durum | Açan |
|---|---|---|
| Bulut Kapısı (gözetimsiz bulut geliştirme) | 🟡 | Kurucunun risk kabulüyle açık (KR-033); risk kabulü test geçişi değildir |
| Yerel Kapı (köprünün gözetimsiz yerel yürütmesi) | ⛔ | `P0.md`'deki koşul ve ayrı kurucu kararı; takvimde değil |
| AUTONOMY-READY | ⛔ | KR-014'teki sıra; nihai kabul kurucunun R3 PR'ı |
| Ürün GO (satış amaçlı geliştirme) | ⛔ | Kurucunun tek ürün için GO kararı (KR-034); hedef en geç 6 Ocak 2027 |
| Yayın ve ilk satış | ⛔ | Ayrı kurucu kararları: ticari, güvenlik, production, harcama (KR-034) |

## 3. Ürün hattı

Ana akış önce gelir: fikir → ajan takımı → ürün. Yan özellikler ikinci plandadır.

| Faz | Durum | Hedef |
|---|---|---|
| F0 güvenlik temeli | 🟡 | Köprü sertleştirme kabul edildi; düşük yetkili yerel yürütme ertelendi (Yerel Kapı); kalanlar `P0.md` |
| F1 şirket çekirdeği | 🟡 | Şirket süreci telefondan uçtan uca; hedefler ve günlük özet birleşti. Karar kuyruğu (PR #389, #390) ve günlük plan (PR #392, #394) mobil uygulamada, `main`'de; uçtan uca boşluk kaydı bitti (#397, PR #401, `f1-uctan-uca.md`) ve üç dilimi birleşti: takılan maddeyi atlama (PR #405), düşen geliştirmeye not (PR #406), arşivdeki projeyi salt okunur açma (PR #407). Kayıttaki B3 ve B4 açık; dilimler gerçek telefon ve gerçek köprüyle denenmedi |
| F2 fırsat radarı | ⚪ | İzinli kaynaklardan kanıtlı fırsat kartları |
| F3 şirket hafızası | ⚪ | Sürümlü dersler, karar ve kanıtlar |
| F4 doğrulama | 🟡 | Küçük deney, ödeme isteği, devam/pivot/bırak kararı. Deney ekranı ve karar kuralı mobil uygulamada, `main`'de; uçtan uca testi PR #484, PR listesi [`v1-uctan-uca.md`](v1-uctan-uca.md) "Durum" bölümünde. Gerçek deney yapılmadı; gerçek telefonda denenmedi (#422) |
| F5 ilk ürün ve yayın, ilk gelir | ⛔ | Ürün GO kararına dek askıda; hedef aşağıda |
| F6 büyüme ve medya, F7 yarı otonom portföy | ⚪ | Satışa ve yayına dönük kısımları askıda |

Sentetik ve deneysel ürünler yalnız sistemi kanıtlamak için yapılır; sentetik sonuç ticari karar girdisi olamaz (KR-013).

## 4. Hedef: 10 Ocak 2027 uçtan uca V1

27 Aralık tarihli kurucu kararı kaydı: 10 Ocak 2027'de Founder OS uçtan uca kullanılabilir V1 ([#400](https://github.com/aktasilyas/founder-os/issues/400#issuecomment-8121529216), ayrıntı [#386](https://github.com/aktasilyas/founder-os/issues/386#issuecomment-8121528477)). Hedeftir, taahhüt değildir.

**KR-034 ile fark:** `docs/yonetim/KARARLAR.md` KR-034 hâlâ 24 Ocak 2027 ilk ticari MVP hedefini yazar; 10 Ocak hedefi orada kayıtlı değildir. 27 Aralık kaydı önceki tarih hedeflerinin yerine geçtiğini söyler, ama KR-034'ü adıyla anmaz. İki hedefin konusu da ayrıdır: 10 Ocak Founder OS'un kendisi, 24 Ocak satılacak ilk ürün içindir. Ürün GO, yayın ve satış kapıları (2. bölüm) değişmedi.

### KR-034'teki önceki takvim: 24 Ocak 2027 ilk ticari MVP

Hedeftir, taahhüt değildir. Tarih riske girerse kapsam küçülür, kapı değil. Ürün seçimi varsayılmaz.

| Dönem | İş | Kurucudan |
|---|---|---|
| 21–23 Aralık | Tek yürütücü hattını oturt: ilk gerçek R0/R1 otomatik birleşme, kilit, maliyet gözlemi | Görev saatinin düzeltilmesi |
| 24–30 Aralık | F1 şirket çekirdeğinin eksikleri (karar kuyruğu, günlük plan); ürün keşfi salt okunur olarak koşut ilerler | R2 ve R3 onayları |
| En geç 6 Ocak | 10 kaynaklı fırsat; en güçlü 3 için talep, rekabet, fiyat, dağıtım, maliyet, risk kanıtı | Tek ürün için GO kartı |
| 7–17 Ocak | Seçilen ürünün en küçük satılabilir MVP'si ve testleri | Ürün deposu ve onaylar |
| 18–24 Ocak | Yayın ve ilk satış denemesi | Ticari, güvenlik, production ve harcama kararları |

Ölçülen: haftalık kullanılabilir teslim, ilk kabul oranı, bekleme, kurucu dakikası, maliyet. Ölçülmeyen değer "ölçülmedi" yazılır.

## 5. Bakım

- ✅ yalnız kabul ölçütü, kanıt ve gereken onay varsa konur.
- Denetçi durumları kanıtla karşılaştırır.
- Ajan mimarisi için bekleyen araştırma listesi: #287 (tetiği oradadır; yol haritasını değiştirmez).
