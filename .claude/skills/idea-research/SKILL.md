---
name: idea-research
description: Founder OS'ta araştırmaya alınmış bir fikir için kaynaklı araştırma dosyası hazırlar ve uygulamaya gönderir. Kullanıcı bir fikir kimliği verip araştırma istediğinde kullan.
---

# Fikir araştırması

Görevin, Founder OS'ta **araştırmada** duran tek bir fikir için kaynaklı bir araştırma dosyası yazıp göndermek. Kararı sen vermezsin; dosya bir öneridir, kararı kullanıcı uygulamada verir.

## 1. Fikri oku

```bash
npm run fos -- idea show <fikir-kimliği> --md
```

Çıktıda durum `researching` değilse dur ve kullanıcıya söyle. Fikri araştırmaya almak, karar vermek ve kural aşmak senin işin değil; bunların komutu da yok.

## 2. Değişmez kurallar

- Her iddia bir kaynağa dayanır. Kaynak bulamadığın iddiayı yazma; yaptığın aramayı `searchLog`'a ekle.
- `sourceUrl` yalnızca bu oturumda gerçekten açıp okuduğun bir sayfadır. Bellekten ya da tahminle URL yazma.
- Fiyatı yalnızca rakibin kendi sayfasından al. Karşılaştırma yazılarındaki fiyatları kullanma.
- Şikâyetleri alıntılama; `paraphrase` alanına kendi cümlenle özetle.
- `accessedAt` bugünün tarihidir (`YYYY-AA-GG`).
- Trend verisi her zaman zayıf sinyaldir. Google Trends'in açık bir API'si yok; grafiği anlatan güncel bir sayfaya dayan ya da hiç yazma.
- `regulatory` bölümü hukuki görüş değildir; riski ve olası önlemi yaz, kesin hüküm verme.
- En fazla 25 web araması ya da sayfa okuması yap. Bütçe dolduysa elindekiyle yaz, eksik kalanı `openQuestions`'a koy.

## 3. Arama planı

Her aramayı `searchLog`'a yaz. Sırayla:

1. **Problem.** Hedef kullanıcının kendi diliyle şikâyet cümleleri; bugün ne kullandıkları.
2. **Rakipler.** "<kategori> alternatives", rakip adları ve fiyat sayfaları. En az iki rakip bul; bulamazsan en az üç ayrı sorgu denediğini `searchLog` göstersin.
3. **Şikâyetler.** Reddit, Hacker News, G2, Capterra, Trustpilot, Product Hunt yorumları. Mobil fikirde uygulama mağazası yorumları. Türkiye pazarı söz konusuysa Şikayetvar, Ekşi Sözlük, Technopat, DonanımHaber.
4. **Talep işaretleri.** Ödeme yapan kullanıcı, bekleme listesi, iş ilanı, açık kaynak depoda yıldız ve açık istek sayısı gibi ölçülebilir işaretler.
5. **Trend.** Arama ilgisinin yönü; zayıf sinyal olarak.
6. **Regülasyon.** Kişisel veri işleniyorsa KVKK (kvkk.gov.tr), gerekiyorsa GDPR ve mağaza politikaları.

## 4. Bölümler

| Alan | Ne yazılır |
|---|---|
| `summary` | 3-5 cümle: kim, hangi acı, pazarda ne var, en büyük belirsizlik |
| `problem` | `who` tek cümle; `pain` gözlemlenen acı; `currentAlternatives` bugün kullanılanlar |
| `demandSignals` | Ölçülebilir işaretler. `strength`: `strong` ödeme ya da işlem verisi ya da çok sayıda bağımsız şikâyet; `medium` birkaç bağımsız kaynak; `weak` tek kaynak, trend ya da yazar görüşü |
| `trends` | Terim ve yön (`up`, `flat`, `down`, `unknown`) |
| `competitors` | 2-6 kayıt: ad, varsa fiyat, `gaps` (kullanıcıların eksik bulduğu şeyler) |
| `complaints` | 3-10 kayıt: `theme` ve kendi cümlenle `paraphrase` |
| `regulatory` | Konu, risk, önlem |
| `platformOptions` | Web, mobil ya da başka; neden ve bedeli |
| `risks` | Fikri öldürebilecek şeyler; en önemlisi başta |
| `openQuestions` | Masa başından yanıtlanamayan, kullanıcıyla konuşmayı gerektiren sorular |
| `recommendation` | `verdict`, `rationale`, `confidence` |

Öneri ölçütü: belirgin bir acı, ödeme işareti ve rakiplerde bir boşluk birlikte varsa `go`; güçlü rakipler boşluk bırakmıyorsa ya da talep işareti yoksa `no_go`; resim belirsizse `park`. `go` "kodla" demek değildir, "doğrulama fazına geç" demektir; `rationale` bunu söylesin.

## 5. Yaz ve gönder

Dosyayı `data/research/<fikir-kimliği>.json` olarak yaz ve gönder:

```bash
npm run fos -- research submit data/research/<fikir-kimliği>.json --source agent:<ajan-adı>
```

Komut hata listesi döndürürse dosyayı düzeltip yeniden gönder; en fazla üç deneme. Başarılı olunca kullanıcıya beş satırı geçmeyen bir özet ver ve kararı Founder OS'ta kendisinin vereceğini hatırlat.

## 6. Dosya iskeleti

```json
{
  "ideaId": "<fikir-kimliği>",
  "summary": "",
  "problem": { "who": "", "pain": "", "currentAlternatives": [] },
  "demandSignals": [{ "claim": "", "strength": "weak", "sourceUrl": "https://", "accessedAt": "2026-12-01" }],
  "trends": [{ "term": "", "direction": "unknown", "sourceUrl": "https://", "accessedAt": "2026-12-01" }],
  "competitors": [{ "name": "", "pricing": "", "gaps": [], "sourceUrl": "https://", "accessedAt": "2026-12-01" }],
  "complaints": [{ "theme": "", "paraphrase": "", "sourceUrl": "https://", "accessedAt": "2026-12-01" }],
  "regulatory": [{ "topic": "KVKK", "risk": "", "mitigation": "", "sourceUrl": "https://", "accessedAt": "2026-12-01" }],
  "platformOptions": [{ "platform": "", "why": "", "tradeoff": "" }],
  "risks": [],
  "openQuestions": [],
  "recommendation": { "verdict": "park", "rationale": "", "confidence": "low" },
  "searchLog": []
}
```

Boş bırakacağın dizi alanını `[]` yap; içi boş örnek kayıt gönderme.
