# K3 ekranları

Figma yerine geçen tarif (İlyas'ın kararı, 25 Kasım: önce kodda; profesyonel durmazsa Figma). Ölçü 390 × 844. Yalnız mevcut tema ve `presentation/common/` bileşenleri. Metinler `app_tr.arb`'ye girer; aşağıdakiler kesin metinlerdir.

Ajan adlarının görünen karşılığı: `arastirmaci` Araştırmacı, `sef` Şef, `gelistirici` Geliştirici, `inceleyici` İnceleyici, `kopru` Köprü, `kullanici` Sen; bilinmeyen ad olduğu gibi. Aşamalar: `research` Araştırma, `scope` Kapsam, `develop` Geliştirme, `verify` Doğrulama, `review` İnceleme, `merge` Birleştirme.

Evre etiketi (`StatusTag`): `working` → "<Aşama> sürüyor" (ton `research`); `awaitingDecision` → "Kararını bekliyor" (ton `hold`); `failed` → "Takıldı" (ton `noGo`); `stopped` → "Durduruldu" (ton `neutral`); `merged` → "Birleştirildi" (ton `go`).

## P1 Projeler (alt gezinme: Projeler)

```
Projeler                                  [+]
┌──────────────────────────────────────────┐
│ Not Defteri            [Kararını bekliyor]│
│ Tek ekranlı basit bir not defteri: not…   │  ← fikir, en çok 2 satır
│ Kapsam · 3 dk önce                        │  ← son aşama · son olayın zamanı
└──────────────────────────────────────────┘
┌──────────────────────────────────────────┐
│ Sayaç                  [Geliştirme sürüyor]│
│ …                                         │
└──────────────────────────────────────────┘
```

- Başlık `ScreenHeader("Projeler")`; sağda 48×48 artı düğmesi (tooltip "Yeni proje") → P2.
- Sıra: önce "Kararını bekliyor", sonra "Takıldı", sonra sürenler, en sonda durdurulan ve birleştirilenler; grup içinde yeni → eski.
- Kart dokunuşu → P3. Aşağı çekince yenile.
- Boş: ortada "Henüz proje yok." ve altında birincil düğme "Yeni proje".
- Köprü ayarlı değil: "Köprü bağlantısı kurulmadı." + birincil "Ayarlara git".
- Köprüye ulaşılamıyor: `LoadFailure` + "Köprüye ulaşılamadı. Bilgisayar açık ve Tailscale bağlı mı?" + "Yeniden dene".

## P2 Yeni proje (alt sayfa)

```
Yeni proje
Ad            [ Not Defteri            ]
Fikir         [ çok satırlı alan       ]
              0 / 8000
[ Ekibe ver ]
```

- Ad en çok 80 karakter; kimlik addan türetilir (küçük harf, Türkçe harfler ASCII karşılığına, harf-rakam dışı her şey tire, baş ve sondaki tireler atılır, en çok 40; boş kalırsa `proje`). Kimlik çakışırsa (`409` "Bu kimlikle…") sonuna `-2`, `-3` eklenerek en çok 5 kez denenir.
- İki alan da doluysa düğme etkin. Hata alanın altında, köprünün Türkçe iletisiyle.
- Sınır (`409`, `rule: activeProjects`): `showRuleSheet` kalıbıyla "En çok 2 aktif proje olabilir." + aktif projelerin adları + "Vazgeç" / "Gerekçeyle aş" (gerekçe boşken pasif). Gerekçe `overrideReason` olarak yeniden gönderilir.
- Başarı: sayfa kapanır, P3 açılır.

## P3 Proje detayı

```
←  Not Defteri                     [⋯]
[Kararını bekliyor]
┌─ Takım ──────────────────────────────────┐
│ ● Araştırmacı  ✓   ● Şef  ✓              │
│ ◐ Geliştirici  çalışıyor   ○ İnceleyici  │
└──────────────────────────────────────────┘
┌─ Karar: Kapsam ──────────────────────────┐   ← yalnız karar beklenirken
│ Şefin önerisi: go                         │   ← belgedeki "Öneri:" / "Hüküm:" satırı
│ [ Belgeyi oku ]                           │
│ [ Reddet ]            [ Onayla ]          │
└──────────────────────────────────────────┘
Akış
  Araştırma
   14:58  Araştırmacı  WebSearch: serbest çalışan fatura…
   14:59  Araştırmacı  WebFetch: parasut.com/…
   15:00  Köprü        Araştırma bitti
  Kapsam
   15:00  Şef          Read: cikti/arastirma.md
   …
```

- **Takım kartı:** dört rol sabit sırayla. Durum akıştan türetilir: o rolün aşaması `done`/`approved` → onay işareti; koşuyor → dönen işaret + "çalışıyor" + son `tool` olayının metni (tek satır, kesilir); henüz başlamadı → boş daire; işi `failed` → uyarı işareti. Doğrulama ve birleştirme Köprü'nün işidir, akışta görünür, kartta yer almaz.
- **Karar kartı:** `gate: kapsam` → başlık "Karar: Kapsam", `gate: birlestirme` → "Karar: Birleştirme". "Belgeyi oku" → P4 (o işin `result` alanı). "Onayla" doğrudan gönderir ve bildirim gösterir ("Onaylandı"). "Reddet" → `showReasonSheet` ("Projeyi durdur" / "Reddedersen proje durur." / "Neden reddediyorsun?" / "Reddet"); gerekçe zorunlu. Birleştirme kapısında kartta ek satır: "Doğrulama: geçti" ya da "Doğrulama: koşulmadı" (`verify` işinin sonucundan) ve "Değişikliği gör" → P4 (inceleme belgesi).
- **Takıldı kartı** (evre `failed`): hata metni (ilk satır kalın, kalanı en çok 6 satır, "Tümünü gör" → P4) + birincil "Yeniden dene". Giriş düşmüşse metin köprüden hazır gelir.
- **Akış:** aşama başlıkları altında olaylar eski → yeni; yeni olay gelince liste en alttaysa alta kayar, kullanıcı yukarı kaydırmışsa kaymaz ve "Yeni olaylar ↓" çipi çıkar. Satır: saat (`HH:mm`), ajan adı, metin (en çok 2 satır). `message` ve `result` olaylarına dokununca tam metin P4'te açılır. `error` ret tonunda, `gate` bekleme tonunda. "Reddedildi: …" olayları soluk.
- **Menü [⋯]:** "İşi iptal et" (yalnız koşan ya da sıradaki iş varken; onay ister) ve "Projeyi kaldır" (yalnız süren iş yokken; onay ister: "Proje listeden kalkar; bilgisayardaki klasör silinmez.").
- Bağlantı koparsa üstte ince şerit "Bağlantı koptu, yeniden deneniyor…"; akış kaldığı yerden sürer.

## P4 Belge

Tam ekran, başlıkta belgenin adı ("Araştırma", "Kapsam", "Geliştirme", "Doğrulama", "İnceleme", "İleti", "Hata"). Gövde Markdown olarak gösterilir, seçilebilir; bağlantılar dış tarayıcıda açılır (`url_launcher`). Sağ üstte kopyala düğmesi ("Kopyalandı").

## P5 Ayarlar (alt gezinme: Ayarlar)

```
Ayarlar
Köprü
  Adres    [ http://100.x.y.z:5080     ]
  Durum    Bağlı · az önce denendi
  [ Eşleştir ]          [ Bağlantıyı dene ]
```

- "Eşleştir" → alt sayfa: "Bilgisayarda köprü penceresinde yazan 6 haneli kodu gir." + kod alanı + "Eşleştir". Başarı: belirteç güvenli depoya yazılır, "Eşleştirildi". Yanlış kod: "Kod yanlış ya da süresi dolmuş. Köprüyü yeniden başlatıp yeni kodu gir."
- "Bağlantıyı dene": `/api/health` ve belirteçli bir istek; sonuç "Bağlı" / "Köprüye ulaşılamadı" / "Belirteç geçersiz, yeniden eşleştir".
- Adres `http://` ya da `https://` ile başlamalı; sondaki `/` atılır. Belirteç hiçbir yerde gösterilmez; "Eşleşmeyi kaldır" belirteci siler.
