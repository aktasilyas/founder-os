# Sprint programı: Alpha ve Beta, hazır kuyruk ve iki CTO pilotu

> **Yetki kaynağı değildir; `docs/yonetim/ISLETIM.md` geçerlidir.** Bu dosya GP-08 kesiminden (#286) önceki kayıttır ve tarih olarak durur; değiştirilmez.

- **Yazan:** Claude CTO (mimar), 30 Kasım 2026. R2, denetçinin `SPRINT-PILOT/PLAN` T1 CHALLENGE'ına (PR #153 yorum 7279590545) göre.
- **Girdiler:**
  - denetçinin DUAL-CTO-SPRINT-PILOT taslağı (#6 yorum 7278592232);
  - Codex CTO'nun CODEX-T1 değerlendirmesi (#6 yorum 7278890868);
  - denetçinin CODEX-T1 ADAPT kararı (#6 yorum 7279589561).
- **Taban:** `main` `b78c75c`.
- **Yetki:** Bu belge yetki vermez. Yetki kartı aynı PR'daki K-047 ve Y-028'dir; kurucu birleştirince yürürlüğe girer. Kurucu onaylamadan genişletilmiş yetki işlemez.

## 1. Güncel kod (salt okunur tarama, 30 Kasım)

Taramayı bir alt ajan yaptı, denetçi doğruladı. Plana giren her satır plan yazılırken koddan yeniden doğrulanır.

- **Fikir, araştırma dosyası ve karar yalnız telefonda.** Drift v2.
  - `ideas`: `pool`, `researching`, `go`, `no_go`, `parked`.
  - `suggestions`: `research_brief`.
  - `decisions`, `events` (değiştirilemez).
  - K1–K5 kuralları, gerekçeyle aşılabilir.
- **Araştırma dosyası kanıtı kaynaklı taşıyor.** Örnek: `demandSignals[]`, alanları sourceUrl, accessedAt, claim, strength.
- **Eksik olanlar:**
  - kanıt türü ve çelişen kanıt;
  - tekrar eleme ve sıralama;
  - elle kanıt girişi;
  - hipotez, deney ve eşik kaydı;
  - PIVOT ve STOP kararı.
- **Köprüde fikir tablosu da fikir uç noktası da yok.** Yalnız `projects.source_idea_id` alanı var.
- **Codex Cloud ortamı yalnız .NET ve NuGet alıyor** (Y-027 şart 4). Bu yüzden A2 ve B1 (Flutter) şimdilik Claude Code'da; Codex .NET teslim ve test hattında.

## 2. Roller (eş düzey iki CTO)

| | Claude CTO | Codex CTO |
|---|---|---|
| Alan | mimari, ortak sözleşmeler, görev ağı, entegrasyon | iş paketleme, test matrisi, teslim hazırlığı, bağımsız karşı inceleme |
| Kayıt | ürün ve telefon kuyruğunun atama kaydı (#6'da kendi kuyruk yorumu ve issue Sahiplik tabloları; K-048) | platform kuyruğunun atama kaydı (Y-029; K-048) |
| Yorum | Y-005 | Y-028: yalnız kayıtlı sprintin ya da atanmış görevin issue ve PR'larında, teknik durum ve inceleme yorumu |
| Yapamaz | öteki CTO'nun planını veto etmek ya da ön onaya bağlamak, kendi teslimini kabul etmek | Y-029 dışında etiket ve atama; birleştirme, yönetim dosyası değişikliği, yeni görev tetiklemek, kendi teslimini kabul etmek |

**Ortak kurallar:**
- Tek kayıt sahibi olmak tek CTO olmak demek değildir.
- **İhtilaf:** önce alanın sahibi karar verir. Çözülmezse denetçiye gider; stratejik ya da yüksek riskliyse kurucuya.
- **Codex CTO oturumu Codex Cloud görevinden ayrıdır.** Uygulama görevlerini kurucu başlatmaya devam eder (Y-027). Codex CTO'nun yorumu kurucunun tetiklediği oturumda yazılır. Otomatik tetik ya da yerleşik ajan yeteneği doğrulanmadıysa elle tetiklendiği kayda açıkça yazılır.

## 3. Görev ağı

```
Alpha (P1): A1 ✔ (§1) → A2 kanıt modeli → A3 kanıt ekranı ve kısa liste → A4 doğrulama adaylığı kapısı
Beta  (P1): A4 → B1 hipotez ve deney modeli → B2 GO/PIVOT/STOP deney kararı → B3 bağımsız negatif test paketi
Köprü (Codex, ayrık): TESLİM-1 (#150) → YEDEK-1 sentetik yedek ve geri yükleme
Gamma, Delta, Epsilon: yalnız gerçek kanıtla doğrulanmış GO ve kurucu kararından sonra; bu programın dışında. K-048: Gamma ve Delta ayrıca AUTONOMY-READY'ye ve ayrı ticari başlatma kararına dek askıda
```

### Alpha işleri

**A2: kanıt modeli.** Claude Code, `risk:orta`, Drift v2 → v3.
- Tablo: `evidence`, alanları `idea_id`, `kind`, `polarity`, `claim`, `source_ref`, `observed_at`, `dedupe_key`.
  - `kind`: `manual` ya da `brief`.
  - `polarity`: `supports` ya da `contradicts`.
- Saf kurallar:
  - Tekrar eleme: adres düzgünleştirilir, iddia metniyle birlikte anahtarlanır.
  - Puan belirlenimcidir; giriş sırası sonucu değiştirmez.
- Geçiş testi geçici bir v2 veritabanıyla yapılır. Var olan fikir, dosya, karar ve olay kayıtları ile sahiplik aynen kalır.
- Plan, telefondaki canlı veri için geçiş öncesi yedeği ve geri dönüş yolunu yazar. Ajan canlı veriye dokunmaz.
- **Test matrisi (Codex CTO'nun önerisi):**
  - iki kaynak türü;
  - aynı girdinin ikinci kez içe alınması;
  - farklı giriş sıralarında aynı sonuç;
  - eksik kaynak;
  - aynı fikirde hem olumlu hem olumsuz kanıt.

**A3: kanıt ekranı ve kısa liste.** Claude Code, `risk:orta`, A2'den sonra.
- Fikir ayrıntısında kanıt listesi.
- Elle kanıt girişi; çelişen kanıt da girilir.
- Kabul edilen araştırma dosyasından aktarım; tekrarlar elenir.
- Havuzda puana göre kısa liste.

**A4: doğrulama adaylığı kapısı.** Claude Code, `risk:orta`.
- Var olan `go` kararı yalnız "doğrulamaya aday" anlamına gelir; ticari GO değildir ve ekran bunu söyler.
- `go` için en az bir destekleyen kanıt gerekir. Çelişen kanıt karar ekranında görünür.
- Kanıt yoksa yazılı gerekçeyle aşılabilir ve olaya geçer. Bu aşma yalnız keşif ve doğrulama adaylığı içindir.
- **Sprint çıkışı:** bir aday, gerekçesi ve kaynaklarıyla sentetik uçtan uca testte doğrulamaya geçer.

### Beta işleri (sonraki sprint; epik düzeyinde, henüz hazır değil)

**B1: hipotez ve deney modeli.** Drift v4; A2 gibi geçici veritabanıyla geçiş testi ve yedek yolu.
- Hipotez türleri: ICP, sorun, kanal, fiyat, ödeme isteği.
- Deney alanları: yöntem, ölçüt, deneyden **önce** yazılmış başarı ve durdurma eşiği, son tarih, sonuç.

**B2: deney kararı.** GO, PIVOT ya da STOP deney kaydında tutulur.
- PIVOT yeni bir hipotez açar.
- Sentetik, eksik ya da eşik altı sonuç ticari GO olamaz; gerekçeyle de aşılamaz.
- Elle alınan risk kararı ayrı bir kayıttır ve GO sayılmaz.
- Gamma'ya geçiş: gerçek kanıt ve kurucu kararı, mevcut kapıdan.

**B3: bağımsız negatif test paketi.** Uygulayıcı B2'yi yazandan ayrıdır; test matrisi Codex CTO'dan gelir. Denenecek yollar:
- kanıt olmadan GO;
- eşiği deneyden sonra değiştirme;
- sentetik veriyle GO;
- eşik altı sonuçla GO.

**Ayrı kurucu kararı gerektirenler:** gerçek müşteri teması, açılış sayfası, reklam, ödeme.

### Köprü işleri (Codex)

**TESLİM-1** (#150). Plan birleşti, onay bağı dolu, `durum:onayli`. Kurucu başlatır.

**YEDEK-1.** `risk:orta`.
- Yalnız sentetik geçici veritabanı: SQLite yedeği alınır, `integrity_check` koşar, geri yükleme denenir.
- `Schema.sql` v6'ya getirilir.
- Canlı veritabanı, sır ve işletim sistemi işlemi kapsam dışı.

**DURAN-1a (duran projeyi sürdürme).** Hazır kuyrukta değil, aday olarak kalır. Yeniden başlatma karar kapısını atlayabilir; önce ayrı risk değerlendirmesi gerekir, kabul ölçütü de "yeni kurucu kararını atlamaz" olur.

## 4. Seri atama kaydı ve hazır kuyruk

> **K-048 ile güncellendi (30 Kasım):** tek seri kayıt yerine iki kuyruk var. Her CTO kendi kuyruğunu #6'da ayrı bir yorumla tutar. Aşağıdaki tablo Alpha'nın ilk kuyruğunun tarihçesidir. Sonraki ilk işler: `docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md` §5.

**Hazır sayılmak için:**
- bağımlılık birleşmiş;
- plan `main`'de;
- issue açık ve onay bağı dolu;
- yetki satırı var;
- taban SHA, ayrık yazma kapsamı, test komutu ve tek yazan kayıtlı.

Bloklu bir epik hazır sayılmaz.

**Seçim sırası:** bağımlılık, risk izni, yazan yeri ve dosya kilidi, öncelik, en eski hazır.

**Yazan yerleri:** Claude Code 1, Codex 1.

| # | İş | Yazan | Durum | Dosya kilidi |
|---|---|---|---|---|
| 1 | TESLİM-1 (#150) | Codex | **hazır** (`durum:onayli`) | `bridge/.../Application/Verifier.cs`, `bridge/README.md`, köprü testleri |
| 2 | A2 kanıt modeli | Claude Code | aday: plan PR'ı bekliyor | `mobile/lib/domain/evidence`, `data/db`, `data/evidence` |
| 3 | A3 kanıt ekranı | Claude Code | aday: A2 | `mobile/lib/presentation/ideas/**`, `ui` metinleri |
| 4 | YEDEK-1 | Codex | aday: plan PR'ı ve TESLİM-1 | `bridge/.../Infrastructure`, `Schema.sql`, yeni araç dosyası |
| Y1 | A4 doğrulama adaylığı | Claude Code | aday: A3 | `domain/ideas`, `presentation/ideas/decision*` |
| Y2 | ARŞİV-1 telefonda arşivlenmiş projeler (`?archived=true` var, telefon çağırmıyor) | Claude Code | aday: plan PR'ı | `mobile/lib/presentation/team/**`, `data/team` |

- Adayların planları (2, 3, 4, Y1, Y2) bu program birleşince **tek plan PR'ında** yazılır. Denetçi inceler, Y-008 ile birleştirilir. Ondan sonra her iş onay bağı dolunca hazır olur.
- Devirde eski oturumun durduğu doğrulanır.
- Bir inceleme talebine, talep kimliği ve PR SHA'sı başına tek işlem yapılır.
- Teslim kaydında test komutu, ortam ve atlanan test sayısı yazılır.

## 5. Kapasite, dur koşulları ve ölçüm

**Kapasite:**
- Etkin bağlam en çok 6: iki CTO ve en çok dört uygulayıcı ya da alt ajan bağlamı.
- Repo yazanı aynı anda en çok 2.
- Bir uygulayıcı ve alt ajanı aynı anda aynı dosyaya yazmaz. Bir etkin issue tek dal ve tek PR'dır.
- Alt ajan yalnız gerçek iş varsa açılır.
- Yerleşik alt ajan desteği doğrulanmadıysa bugünkü ayrı oturum ve PR yolu kullanılır; yapay özerklik yok.
- Y-028, Y-011 şart 6'daki oturum sayısına bu sınırla açık bir pilot istisnası getirir. Kurucu gözetimi, dur kuralı ve Y-027'nin ortam sınırı aynen sürer.

**Dur koşulları:**
- izin ihlali;
- yazan çatışması;
- test zayıflatma;
- ikinci düzeltme turu;
- kota ya da ortam arızası.

Biri olursa iş durur, bugünkü iki yazanlı modele dönülür ve olay issue'ya yazılır.

**Ölçüm:**
- 4 teslimden sonra ara kontrol.
- İlk teslimde kabul ≥ %80; en az 5 sonuçlanmış iş üzerinden.
- Sıfır olması gerekenler: ihlal, yazan çatışması, güvenlik gerilemesi, ek ücret.
- Kurucu yükü: dakika (hedef ortalama ≤ 15 dk/gün), başlatma ve hatırlatma sayısı.
- Ayrıca: inceleme beklemesi, yeniden iş, kabul edilen iş/saat. Bunlar iki yazanlı tabanla karşılaştırılır; ölçülemeyen değer "ölçülmedi" yazılır.
- 13 Aralık'ta kapasite artışı yalnız ölçülmüş teslim kazancıyla önerilir.

## 6. Kurucuya kararlar

- **K1:** programı, rolleri ve K-047, Y-028 ile `AGENTS.md`'deki uygulayıcı satırını kabul etmek (bu PR'ı birleştirmek).
- **K2 (isteğe bağlı, ayrı):** Codex ortamına Flutter eklemek. Eklenirse telefon işleri de Codex'e açılır; Y-027'nin yeniden kaydını ister.
