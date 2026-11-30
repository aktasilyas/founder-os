# Sprint programı: Alpha ve Beta, hazır kuyruk ve alt ajan pilotu

Yazan: Claude CTO (mimar), 30 Kasım 2026. Girdi: denetçinin DUAL-CTO-SPRINT-PILOT taslağı (#6 yorum 7278592232). Taban `main` `66d4031`. Bu belge yetki vermez: yetki kartı aynı PR'daki K-047 ve Y-028 taslaklarıdır ve kurucu birleştirince yürürlüğe girer. Her hazır iş, uygulanmadan önce kendi tek sayfalık planını ve issue'sunu alır (Y-017, Y-027).

## 1. Güncel kod (salt okunur tarama, 30 Kasım)

Taramayı bir alt ajan yaptı. Planlara girecek her satır, plan yazılırken koddan yeniden doğrulanır.

- **Fikir, araştırma dosyası ve karar yalnız telefonda.** Drift şeması v2 (`mobile/lib/data/db/schema.drift`, `app_database.dart:18`).
  - `ideas` tablosu: `pool`, `researching`, `go`, `no_go`, `parked`.
  - `suggestions` tablosu: araştırma dosyası (`research_brief`; bekliyor, kabul, ret, süresi doldu).
  - `decisions` tablosu: kategori, gerekçe, seçenekler.
  - `events` tablosu: değiştirilemez.
  - K1–K5 kuralları, gerekçeyle aşma.
- **Araştırma dosyası kanıtı zaten kaynaklı taşıyor** (`domain/brief/research_brief.dart`).
  - `demandSignals[]`: sourceUrl, accessedAt, claim, strength.
  - Ayrıca `competitors[]`, `complaints[]`, `trends[]`, `searchLog[]`.
- **Eksik olanlar:**
  - kanıt türü alanı;
  - fikirle çelişen kanıt;
  - tekrar eleme;
  - kanıta dayalı sıralama;
  - elle kanıt girişi;
  - hipotez ve deney kaydı;
  - başarı ve durdurma eşikleri;
  - PIVOT ya da STOP kararı.
- **Köprüde fikir tablosu da fikir uç noktası da yok.**
  - Fikirle projeyi yalnız `projects.source_idea_id` bağlıyor (v6).
  - Araştırmacı rolünün "talep sinyali" bölümü serbest metin; telefondaki dosyaya bağlı değil.
- **Codex Cloud ortamı yalnız .NET ve NuGet alıyor** (Y-027 şart 4). Telefon (Dart, Flutter) işi bu ortamda derlenip test edilemez.

## 2. Denetçinin taslağına yanıtım (itiraza açık)

| Konu | Taslak | Önerim ve gerekçe |
|---|---|---|
| Kanıt verisi nerede | belirtilmemiş | Telefonda, Drift v3. Fikir ve araştırma dosyası orada; köprüye taşımak ana akışı yeniden yazmak olur (K-028). |
| A2 ve B1 (veri modeli) kimde | Codex | **Claude Code.** Codex ortamında Flutter yok. Ortama Flutter alan adları eklemek ortam değişikliğidir; Y-027 şart 4 gereği yetki durur ve kurucu kararı ister (aşağıda K3). Codex köprü hattında kalır. |
| Codex CTO, eş düzey koordinatör | Codex App ya da Cloud | **Pilotta ayrı bir Codex koordinatörü yok.** Codex GitHub'a yazamıyor; yalnız kurucu tetikleyince PR açıyor. Koordinatör olursa kurucu ajanlar arasında ileti taşır, bu da kurucu yükü hedefine (≤15 dk/gün) aykırı. Codex'in "teslim matrisi ve itiraz" rolü, PR ile teslim edilen bir Codex görevi olur: test paketi önerisi ya da bu belgeye itiraz notu. Tek koordinatör ve tek kayıt bu belgedir. |
| CTO başına 3–4 alt ajan | evet | Okuyan alt ajan (tarama, test inceleme) bugün de serbest. Yeni olan tek şey: **uygulayıcının kendi worktree'sinde yazan alt ajan kullanması.** Bir anda tek yazan kalır, iş başına tek dal ve tek PR. Y-028 taslağı bunu açar. Repo yazanı en çok 2 (Claude Code ve Codex) olarak kalır. |
| Toplam etkin bağlam | 6 | Sayım: CTO + iki uygulayıcı + bunların o an açık alt ajanları ≤ 6. Bir CTO alt ajanı tek başına sayılır. 4 teslimden sonra ölçüme göre 8 önerilebilir (13 Aralık). |
| Hazır kuyruk | 4 hazır + 2 yedek | Kabul. Planlar toplu PR ile birleşir; Y-017 buna zaten izin veriyor. Başlatma Y-011 ve Y-020'yle olur, Codex'i kurucu başlatır. Yeni yetki gerekmez. |

## 3. Görev ağı

```
Alpha (P1): A1 ✔ (bu belge, §1) → A2 kanıt modeli → A3 kanıt ekranı ve kısa liste → A4 doğrulamaya geçiş kapısı
Beta  (P1): A4 → B1 hipotez ve deney modeli → B2 GO/PIVOT/STOP akışı → B3 bağımsız negatif test paketi
Köprü (Codex, ayrık): TESLİM-1 (#150) → YEDEK-1 tutarlı SQLite yedek → DURAN-1a duran projeyi sürdürme (köprü)
Gamma, Delta, Epsilon: yalnız doğrulanmış GO'dan sonra; bu programın dışında
```

### Alpha işleri

**A2: kanıt modeli.** Claude Code, `risk:orta` (Drift v2 → v3 geçişi).
- Yeni `evidence` tablosu: `idea_id`, `kind`, `polarity` (`supports` ya da `contradicts`), `claim`, `source_ref`, `observed_at`, `dedupe_key`.
  - `kind` iki değer alır: `manual` (kurucunun elle girdiği gözlem) ve `brief` (kabul edilmiş araştırma dosyasının talep sinyalleri ve şikâyetleri).
  - `source_ref` bir adres ya da etiket olur.
- Saf alan kuralları:
  - Tekrar eleme: adres düzgünleştirilir ve iddia metniyle birlikte anahtarlanır.
  - Puan: destekleyen eksi çelişen, güçlü kanıt ağırlıklı, belirlenimci.
- Deterministik testler. Kapsam: `mobile/lib/domain/evidence/**`, `mobile/lib/data/db/**`, `mobile/lib/data/evidence/**` ve bunların testleri.

**A3: kanıt ekranı ve kısa liste.** Claude Code, `risk:orta`. A2'den sonra.
- Fikir ayrıntısında kanıt listesi.
- Elle kanıt girişi; çelişen kanıt da girilir.
- Kabul edilen dosyadan kanıt aktarımı, tekrarlar elenir.
- Havuzda puana göre kısa liste.
- Metinler `messages`'ta; ekran görüntüsü 390 px.

**A4: doğrulamaya geçiş kapısı.** Claude Code, `risk:orta`.
- `go` kararı için en az bir destekleyen kanıt gerekir.
- Çelişen kanıt karar ekranında görünür ve gerekçede anılır.
- Yoksa K-kuralları gibi yazılı gerekçeyle aşılır ve olaya geçer.
- Sentetik uçtan uca kabul: iki kanıt türü, tekrar eleme, olumlu ve olumsuz kanıt, bir adayın gerekçeli geçişi. Widget ya da entegrasyon testiyle.

### Beta işleri (sonraki sprint; epik düzeyinde hazır)

- **B1: hipotez ve deney modeli.**
  - Hipotez türleri: ICP, sorun, kanal, fiyat, ödeme isteği.
  - Deney alanları: yöntem, ölçüt, önceden yazılmış başarı ve durdurma eşiği, son tarih, sonuç.
  - Drift v4.
- **B2: karar akışı.** GO, PIVOT ve STOP kararı mevcut `decisions` tablosuna bağlanır.
  - Kritik hipotezlerin sonucu yoksa ya da eşiği tutmuyorsa GO yazılmaz; yazılı gerekçeyle aşılır.
  - Sentetik veri ticari kanıt sayılmaz; ekran bunu söyler.
- **B3: bağımsız negatif test paketi.** Uygulayıcı, B2'nin uygulayıcısından ayrıdır.
  - Kanıt olmadan GO denenir, eşik sonradan değiştirilmeye çalışılır.
- Gerçek müşteri teması, açılış sayfası, reklam ve ödeme ayrı kurucu kararıdır.

### Köprü işleri (Codex; Alpha ve Beta ile dosya çakışması yok)

- **TESLİM-1** (#150, plan PR #151): Alpha'dan bağımsız teslim kanıtı. Sıra değişmez.
- **YEDEK-1, tutarlı yedek.** `risk:orta`.
  - Köprü kapalıyken SQLite'ın kendi yedekleme yolu kullanılır.
  - Kopyada `integrity_check` koşar ve kopya geri yüklenerek denenir. Testler geçici veritabanıyla yapılır; canlı veritabanına dokunulmaz.
  - `Schema.sql` v6'ya getirilir.
  - Kaynak: denetçinin PR #142 şartı.
- **DURAN-1a, duran projeyi sürdürme (köprü).** `risk:orta`. Durdurulmuş proje için sürdürme uç noktası açılır. Telefon tarafı DURAN-1b'dir.

## 4. Hazır kuyruk (ilk 4 + 2 yedek)

Seçim sırası: bağımlılık birleşmiş, risk izinli, yazan yeri ve dosya kilidi boş, öncelik, en eski hazır. Yazan yerleri: Claude Code 1, Codex 1.

| # | İş | Yazan | Bağımlılık | Dosya kilidi |
|---|---|---|---|---|
| 1 | TESLİM-1 (#150) | Codex | plan PR #151 | `bridge/.../Application/Verifier.cs`, `bridge/README.md`, köprü testleri |
| 2 | A2 kanıt modeli | Claude Code | bu program | `mobile/lib/domain/evidence`, `data/db`, `data/evidence` |
| 3 | A3 kanıt ekranı ve kısa liste | Claude Code | A2 birleşti | `mobile/lib/presentation/ideas/**`, `ui` metinleri |
| 4 | YEDEK-1 | Codex | TESLİM-1 birleşti (tek Codex yeri) | `bridge/src/**/Infrastructure`, yeni araç dosyası |
| Y1 | A4 doğrulamaya geçiş kapısı | Claude Code | A3 | `domain/ideas`, `presentation/ideas/decision*` |
| Y2 | DURAN-1a | Codex | YEDEK-1 | `bridge/src/**/Api/ProjectEndpoints.cs`, `Application` |

Hazır kuyruk planları (2, 3, 4, Y1, Y2) bu program kabul edilince tek PR'da yazılır. Kurucu o PR'ı bir kez birleştirir. Sonrasında iş başına kurucu kararı aranmaz.

## 5. Dur koşulları ve ölçüm

**Dur koşulları:** izin ihlali, yazan çatışması, test zayıflatma, ikinci düzeltme turu, kota bitmesi ya da ortam arızası. Bunlardan biri olursa iş durur ve iki yazanlı bugünkü modele dönülür; Codex işi Claude Code'a geçer (Y-027 şart 7).

**Ölçüm:** CTO, issue kayıtlarından şunları çıkarır:
- ilk teslim kabul oranı (hedef ≥ %80);
- düzeltme turu;
- yazan çatışması (hedef 0);
- kurucu dakikası (hedef ≤ 15 dk/gün; ölçülemezse "ölçülmedi" yazılır);
- kabul edilmiş iş/saat ve yeniden iş oranı (bugünkü iki yazanlı tabanla karşılaştırılır; o gün bugüne düzeltme turu 0);
- ek ücret (hedef 0).

Değerlendirme 13 Aralık'ta Y-017 ve Y-027 ile birlikte yapılır. Sprint çıkışı işlevsel kanıttır, ajan sayısı değildir.

## 6. Kurucuya kararlar

- **K1:** programı ve hazır kuyruğu kabul (bu PR'ı birleştirmek).
- **K2:** Y-028 alt ajan pilotu (aynı PR).
- **K3 (isteğe bağlı, ayrı):** Codex ortamına Flutter eklemek. Eklenirse telefonun saf alan işleri de Codex'e verilebilir. Bu bir ortam değişikliğidir ve Y-027'nin yeniden kaydını ister.
