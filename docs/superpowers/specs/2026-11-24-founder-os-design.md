# Founder OS v1 — Tasarım

24 Kasım 2026 · Durum: v1 onaylandı. v1.1 ekleri (hedef 7, veri katmanı değişikliği, 14. bölüm) onay bekliyor

İşaretler: **[İ]** İlyas'ın söylediği, onayladığı ya da klasöre koyduğu incelemeden gelen. **[Ö]** Claude'un önerisi; itiraz edilmezse geçerli sayılır. Önerilerin tam listesi 13. bölümde.

## 1. Niyet

Sorun fikirden fikre atlamak: yeni fikir gelince eldeki iş bırakılıyor ve odak dağılıyor. **[İ]**

Founder OS tek kullanıcılı, yerel çalışan bir araçtır. Her fikri aynı kapıdan geçirir (havuz → araştırma → karar), kabul edilen fikri şablondan bir plana çevirir, her an tek bir sıradaki işi gösterir ve işi kodlama ajanına devredilebilir halde tutar. **[İ]** Kurallar serttir: kodda zorlanır, aşmak gerekçe ister ve kayda geçer. **[İ]**

Araç önce İlyas'ın kendi iş akışı içindir. İleride ürüne dönüşebilir; tasarım bu yolu kapatmaz ama bugünden ürün altyapısı da kurmaz (14. bölüm). **[İ]**

Dört ölçüt: disiplin, hız, profesyonellik ve yormadan eyleme geçmek. **[İ]**

## 2. Akış

```
Fikir havuzu → Araştırma dosyası → Karar (go / no-go / park)
     → Proje (şablondan plan) → Sıradaki iş → Kanıtla kapat → yeni sıradaki iş
                                    ↘ Ajana devir (Claude Code / Codex)
```

| Aşama | Kim yapar | Sistem ne tutar |
|---|---|---|
| Fikir yakalama | İlyas | Başlık, tek cümle, önem (1-3) |
| Araştırma | Ajan, güncel web kaynaklarıyla | Kaynak linkli, şemaya uygun araştırma dosyası; "öneri" olarak gelir |
| Karar | Yalnızca İlyas | go / no-go / park, gerekçe, reddedilen alternatif |
| Proje açma | Sistem | Şablondan adımlar, bağımlılıklar, bitiş kriterleri |
| Platform, teknoloji, KVKK | İlyas karar verir, ajan taslak önerir | Karar günlüğü (gerekçe ve alternatifler) |
| Yürütme | İlyas ya da kodlama ajanı, ürün dışında | Devir paketi |
| Kapanış | Yalnızca İlyas | Kanıt, olay kaydı, yeni sıradaki iş |

"Go" kararı "kodla" demek değildir. Proje doğrulama fazından başlar; masa başı araştırma talebi kanıtlamaz. **[Ö]**

## 3. Hedefler, kapsam dışı, olmaması gerekenler

**Hedefler**

1. Fikir yakalamak 10 saniyeden kısa sürer. Hiçbir kural yakalamayı engellemez. **[İ]**
2. Araştırma güncel kaynaklara dayanır: trend, rakip analizi, forumlardaki şikâyetler, KVKK ve benzeri riskler. Her iddia kaynak linki ve erişim tarihi taşır. **[İ]**
3. "Yapılmalı mı" kararı açık bir adımdır ve kayıtlıdır. **[İ]**
4. Go kararından sonra süreç başlar: platform, teknoloji ve KVKK kararları planın içinde, karar günlüğüne bağlı adımlardır. **[İ]**
5. İncelemedeki navigatör çekirdeği aynen gelir: deterministik sıradaki iş, kanıtla kapatma, karar günlüğü, "gözden geçir" yayılımı, dönüş özeti, Markdown dışa aktarım. **[İ]**
6. Her adım Claude Code ya da Codex'e tek hamlede devredilebilir. **[İ]**
7. Eyleme geçmek seri ve yormayan bir iştir. **[İ]** Bütçeler **[Ö]**: fikir yakalama 10 saniye, araştırmayı ajana verme en fazla iki hamle, karar tek ekran, adım kapatma turu iki dakika. Her ekranda tek birincil eylem vardır. Kural engeli çıkmaz sokak değildir: neden ve çıkış yolu aynı satırda yazar.

**Kapsam dışı (v1)**

Giriş ve hesaplar, ekip, ödeme, bulut barındırma, uygulama içinden LLM API çağrısı, araç kataloğu, serbest sohbet, görev yönetimi (sprint, etiket, atama), şablon editörü, mobil uygulama, MCP sunucusu, ajanı uygulamanın kendisinin başlatması.

**Olmaması gerekenler**

- Fikir biriktirmeyi ödüllendiren bir araç: havuz büyür, hiçbir şey bitmez.
- Ajanın karar vermesi, adım kapatması ya da kural aşması.
- Kaynaksız araştırma iddiasının kanıt gibi görünmesi.
- Kuralların sessizce aşılabilmesi.

## 4. Sert kurallar

| # | Kural | Neden | |
|---|---|---|---|
| K1 | Aynı anda en fazla 1 fikir araştırmada olur | Araştırma da bir kaçış yolu olabilir | **[İ]** |
| K2 | En fazla 2 aktif proje olur. Go kararında yer yoksa proje açılmaz; fikir sırada bekler ya da bir proje gerekçeyle duraklatılır | Odak | **[İ]** |
| K3 | Kabul edilmiş araştırma dosyası olmadan go kararı verilemez. No-go ve park her zaman serbesttir | Karar kanıta dayansın | **[Ö]** |
| K4 | Fikir havuza girdikten 24 saat sonra araştırmaya alınabilir | Anlık hevesi süzer; yakalama yine anında | **[Ö]** |
| K5 | 7 günden eski aktif projelerden birinde son 7 günde kanıtla kapanan adım yoksa yeni araştırma başlatılamaz | Tıkanan işten yeni fikre kaçışı keser: ya ilerlet ya dürüstçe duraklat | **[Ö]** |
| K6 | Adım yalnızca kanıtla kapanır (mevcut `canComplete`) | İncelemedeki kural | **[İ]** |
| K7 | Ajan yalnızca öneri ve kanıt yazar | AI kalıcı durumu tek başına değiştiremez | **[İ]** |

K1-K6 gerekçe yazılarak aşılabilir. İstisna `limit.overridden` olayı olarak kaydedilir ve Bugün ekranı son 30 günün istisna sayısını gösterir. K7 aşılamaz.

Kurallar `domain.ts` içinde saf fonksiyon olur (`canStartResearch`, `canDecideGo`, `canActivateProject`), mevcut `nextAction` ve `canComplete` ile aynı kalıpta ve tablo güdümlü testlerle.

## 5. Yaklaşımlar

| Yaklaşım | Artı | Eksi | Sonuç |
|---|---|---|---|
| A. Dosya tabanlı: durum Markdown/JSON, her şeyi skill yürütür, arayüz yok | En ucuz; incelemedeki "Hafta 0" ile aynı | Dosya serbestçe değişir, sert sınır zorlanamaz; Bugün ekranı yok | Elendi |
| B. Yerel web uygulaması durumun sahibi, ajan skill'leri el | Kurallar tek yerde zorlanır; ücretli API yok; ajan yalnızca öneri yazar | Araştırma için ayrıca bir ajan oturumu açmak gerekir | **Seçildi** |
| C. Uygulama LLM API'sini kendisi çağırır | Tek tıkla araştırma; SaaS için gerekli | API maliyeti, hata yolları, kalite ölçümü | v2 |

Seçimi İlyas Claude'a bıraktı. B'deki öneri tablosu C'de de aynı kaldığı için geçiş yeniden yazım gerektirmez.

## 6. Veri modeli

Temel `schema.sql`'dir. Değişiklikler:

| Tablo | Değişiklik |
|---|---|
| Hepsi | `owner_id` kalır ve tek bir yerel kullanıcıya (`local`) bağlanır; RLS ve `auth` şeması kalkar. uuid → metin id, jsonb → JSON metni, timestamptz → UTC zaman damgası. CHECK kısıtları ve bileşik yabancı anahtarlar korunur |
| `ideas` (yeni) | `id`, `title`, `pitch`, `importance` (1-3), `status` (`pool`, `researching`, `go`, `no_go`, `parked`), `revisit_at`, `project_id`, `created_at`, `research_started_at`, `decided_at` |
| `suggestions` (eski `ai_suggestions`) | `project_id` ya da `idea_id`, tam biri dolu. `kind`: `research_brief`, `decision_draft`, `plan_patch`. `source` eklenir (ör. `agent:claude-code`) |
| `decisions` | `idea_id` eklenir (fikir kararı projeden önce doğar), kategoriye `idea` eklenir. Proje açılınca go kararı projenin ilk kararı olur |
| `projects` | `idea_id` (köken; içeri alınan mevcut projede boş) ve `template_key` eklenir. Durumlar aynı: `active`, `paused`, `archived` |
| `events` (eski `project_events`) | `project_id` ya da `idea_id`. Yeni tipler: `idea.captured`, `research.started`, `brief.accepted`, `idea.decided`, `limit.overridden`, `handoff.exported` |
| Diğerleri | `project_steps`, `step_dependencies`, `evidence`, `decision_steps`, `tasks`, `workflow_templates` aynen taşınır |

Fikir durum geçişleri: `pool → researching` (K1, K4, K5), `researching → go` (K3, K2), `researching → no_go / parked`, `pool → no_go / parked`, `no_go / parked → pool` (gerekçeyle; K4 süresi yeniden başlar). `go` durumunda `project_id` boşsa fikir "sırada" demektir.

Şablonlar: incelemedeki `web-saas.v1.json` (6 faz, 14 adım) ve ek olarak `mobile-app.v1.json`. **[Ö]** Go kararında şablonu İlyas seçer; platform kararının ilk adımı budur, teknoloji ve KVKK kararları mimari fazındaki adımlarda verilir. Mobil şablonu taslak olarak Claude yazar; inceleme şablon içeriğinin AI'ye bırakılmamasını söylediği için İlyas kendi deneyimiyle düzeltir.

Mevcut projeler kapıdan geçmeden içeri alınır: şablon ve bulunduğu faz seçilir, önceki adımlar "mevcut proje" gerekçesiyle atlanır. **[Ö]** K2 burada da geçerlidir: yalnızca ikisi aktif kalır, diğerleri duraklatılır.

## 7. Araştırma dosyası

```ts
const Sourced = z.object({ sourceUrl: z.string().url(), accessedAt: z.string() });

export const ResearchBrief = z.object({
  ideaId: z.string(),
  summary: z.string(),
  problem: z.object({ who: z.string(), pain: z.string(), currentAlternatives: z.array(z.string()) }),
  demandSignals: z.array(Sourced.extend({ claim: z.string(), strength: z.enum(['weak', 'medium', 'strong']) })),
  trends: z.array(Sourced.extend({ term: z.string(), direction: z.enum(['up', 'flat', 'down', 'unknown']) })),
  competitors: z.array(Sourced.extend({ name: z.string(), pricing: z.string().optional(), gaps: z.array(z.string()) })),
  complaints: z.array(Sourced.extend({ theme: z.string(), paraphrase: z.string() })),
  regulatory: z.array(Sourced.extend({ topic: z.string(), risk: z.string(), mitigation: z.string() })), // KVKK dahil
  platformOptions: z.array(z.object({ platform: z.string(), why: z.string(), tradeoff: z.string() })),
  risks: z.array(z.string()),
  openQuestions: z.array(z.string()),
  recommendation: z.object({
    verdict: z.enum(['go', 'no_go', 'park']),
    rationale: z.string(),
    confidence: z.enum(['low', 'medium', 'high']),
  }),
  searchLog: z.array(z.string()), // yapılan sorgular; "bulunamadı" iddiasının dayanağı
});
```

Şemadan sonra `validateBrief` çalışır: en az iki rakip kaydı ya da rakip aramasını gösteren en az üç sorgu, her kaynak http(s), `ideaId` araştırmadaki fikre ait. Geçmeyen dosya kaydedilmez, hata listesi ajana döner.

Dosya "öneri" olarak gelir. İlyas okur, kabul ya da reddeder. Karar formunda gerekçe alanı boş başlar; ajanın önerisi kopyalanmaz. **[Ö]** Reddedilen dosyada fikir araştırmada kalır ve yeni dosya gönderilebilir.

Sınır: Google Trends'in resmi API'si başvuruyla girilen bir alfadır. Trend verisi web aramasından gelir ve dosyada zayıf sinyal olarak işaretlenir. `regulatory` bölümü hukuki görüş değildir.

## 8. Ajan arayüzü

Komut satırı aracı domain katmanını doğrudan kullanır; sunucunun açık olması gerekmez. Çıktılar kısa Markdown ya da JSON'dur.

```bash
npm run fos -- idea list                      # havuz, kısa tablo
npm run fos -- idea show <id> --md            # ajan için fikir bağlamı
npm run fos -- research submit brief.json     # doğrular, "öneri" olarak kaydeder
npm run fos -- context <projectId>            # proje bağlamı (Markdown)
npm run fos -- handoff <projectId>            # mevcut adım için devir paketi
npm run fos -- evidence add <stepId> --url <link> --criterion c1
npm run fos -- export --all                   # yedek: JSON, STATUS.md, DECISIONS.md
```

Karar verme, adım kapatma ve kural aşma komutu yoktur (K7).

Yazılacak iki skill (repo içinde, Claude Code ve Codex için):

- `idea-research`: fikri okur, araştırma protokolünü yürütür (sorgu planı, rakipler, şikâyetler, trend, KVKK), dosyayı şemaya göre yazar ve gönderir.
- `founder-os-handoff`: hedef projede devir paketini okur, adımı uygular, kanıtı geri yazar.

Devir paketi `buildContext()` çıktısıdır: proje özeti, geçerli kararlar, plan, mevcut adım, bitiş kriterleri ve kanıtın nasıl geri yazılacağı. Arayüzde "Ajana ver" düğmesi panoya kopyalar ya da `HANDOFF.md` indirir. Founder OS başka repolara dosya yazmaz. **[Ö]**

## 9. Ekranlar

Gezinme: Bugün, Fikirler, Projeler; proje içinde Plan ve Kararlar.

```
Fikirler                                   [+ fikir: ______________  önem ●●○ ]
----------------------------------------------------------------------------
ARAŞTIRMADA (1/1)
  Fatura hatırlatıcı                ●●●   dosya geldi, karar bekliyor [İncele]
HAVUZ
  Tarif planlayıcı                  ●●●   2 gün     [Araştırmaya al]  K1: dolu
  PDF'den soru kartı                ●●○   3 saat    bekleme: 21 sa kaldı (K4)
KARARA BAĞLANAN
  Vardiya takvimi                   park · 12 Oca'da yeniden bak
```

```
Bugün                                              İstisna (30 gün): 1
----------------------------------------------------------------------------
DÖNÜŞ ÖZETİ · 9 gün ara
  Son kapanan: Bekleme listesi sayfası yayında · Son karar: v1'de ödeme yok
AKTİF PROJELER (2/2)
  Tahsilat Takip · Doğrulama
    Sıradaki iş : 5 hedef kullanıcıyla görüş
    Neden şimdi : "Problem tanımı" kapandı; 2 adımın önünü açıyor
    [Kanıt ekle ve kapat] [Ajana ver] [Atla…]
  Not Defteri · Geliştirme                      ⚠ 8 gündür kanıt yok (K5)
    Sıradaki iş : Temel akışın ilk dilimi
FİKİR KAPISI
  Fatura hatırlatıcı: dosya geldi, karar bekliyor                [İncele]
```

Plan ve Kararlar ekranları incelemedeki gibidir. Kural engeli olan her düğme nedenini yanında yazar ve "gerekçeyle aş" seçeneği sunar. Arayüz dili Türkçedir. **[Ö]**

## 10. Yığın ve kısıtlar

Next.js 16 (App Router), TypeScript strict, Tailwind ve shadcn/ui, SQLite (better-sqlite3) ve Drizzle ORM, Zod, Vitest. Yalnızca localhost, giriş yok. Windows ve Node 22'de çalışır. Veritabanı dosyası repoya girmez. Ücretli API çağrısı yoktur.

Prompt'taki Prisma yerine Drizzle seçildi. **[Ö]** Üç neden: Prisma'nın migration motoru ayrı bir ikili dosya indirir ve bu indirme Claude'un derleme ve test ortamlarından yapılamıyor, yani hiçbir migration doğrulanamazdı; Drizzle CHECK kısıtlarını şemada ifade eder, Prisma edemez; Drizzle'ın sorgu arayüzü Postgres'te de aynıdır. 24 Kasım 2026'da denendi: Drizzle 0.45 ve better-sqlite3 13 ile migration üretildi, uygulandı, CHECK kısıtı testte yakalandı.

`domain.ts` ve 18 testi korunur; yeni kurallar aynı dosya düzeninde eklenir. İncelemenin istediği iki eksik saf fonksiyon da yazılır: `instantiate` (şablondan proje) ve `transition` (incelemenin 4. bölümündeki geçiş tablosu, satır başına bir test). Olay tablosunun yalnız-ekleme kuralı SQLite'ta tetikleyiciyle korunur.

## 11. Test

| Katman | Ne |
|---|---|
| Birim | Mevcut 18 test, K1-K5 için tablo güdümlü testler, fikir durum geçişleri, `validateBrief` |
| Veritabanı | SQLite'ta kısıtlar: bileşik anahtarlar, CHECK'ler, "tam biri dolu" kuralları |
| Komut satırı | Geçersiz dosya reddi; karar ve kapatma komutlarının olmadığı |
| Uçtan uca | Tek mutlu yol: fikir → dosya → go → proje → kanıtla kapat → sıradaki iş değişti |

## 12. Yapım sırası

1. İskelet, şema, domain kuralları, Fikirler ekranı (havuz, sınırlar, elle karar).
2. Komut satırı aracı, `idea-research` skill'i, araştırma dosyası kabul akışı.
3. Go → proje (iki şablon), Bugün, kanıtla kapatma, Plan.
4. Kararlar, "gözden geçir" yayılımı, dönüş özeti, dışa aktarım ve devir.

İkinci dilimin sonunda İlyas'ın gerçek bir fikri kapıdan geçmiş ve karara bağlanmış olmalıdır. Olmadıysa plan başarısızdır, kod bitmiş olsa bile.

Yapana bırakılanlar: id türü, route düzeni (server action ya da route handler), bileşen bölünmesi, dönüş özetinin portföy düzeyindeki sorgusu.

## 13. Onayına açık öneriler

1. Araştırma uygulamada değil ajan tarafında yapılır (yaklaşım B).
2. K3: araştırma dosyası olmadan go yok.
3. K4: 24 saat bekleme.
4. K5: 7 gündür kanıtsız aktif proje varken yeni araştırma yok.
5. İki şablon: web ve mobil; mobil taslağı Claude yazar, İlyas düzeltir.
6. Mevcut projeler kapıdan geçmeden içeri alınır; yalnızca ikisi aktif kalır.
7. Karar formunda gerekçe boş başlar.
8. Ajan kanıt ekleyebilir ama adım kapatamaz.
9. Founder OS başka repolara dosya yazmaz; devir pano ya da indirme ile olur.
10. Go kararı projeyi doğrulama fazından başlatır.
11. Arayüz Türkçedir.
12. Veri katmanı Prisma değil Drizzle'dır (10. bölüm).
13. `owner_id` kalır, arayüz metinleri tek dosyada durur (14. bölüm).
14. Hedef 7'deki bütçe rakamları.

## 14. Ürünleşme yolu

İlke: bugün ucuz, sonra pahalı olan şimdi yapılır; gerisi ilk dış kullanıcıya kadar yapılmaz. İnceleme "erken SaaS'laşma"yı ana risklerden sayıyor.

**Şimdi yapılanlar**

| Karar | Ürüne dönüşürken ne kazandırır |
|---|---|
| `owner_id` her kök tabloda durur; bütün veri erişimi kullanıcı kimliği alan tek katmandan geçer | Hesap eklemek şema değişikliği değil, kimlik doğrulama eklemek olur |
| Domain saf kalır: veritabanı, çerçeve ve AI bilmez | Kurallar başka yüzeye (API, MCP, masaüstü) aynen taşınır |
| Veri katmanı tek klasördedir, SQLite'a özgü sorgu yazılmaz. Postgres hedef şeması (`schema.sql`, RLS dahil) repoda referans olarak durur | Postgres'e geçiş şema dosyasının yeniden yazımıdır, uygulamanın değil |
| Ajan ve AI çıktısı tek `suggestions` tablosundan geçer | Uygulama içi AI (yaklaşım C) aynı kabul akışını kullanır |
| Arayüz metinleri tek dosyadadır (`messages.tr.ts`); çeviri kütüphanesi yoktur | İkinci dil dosya eklemektir |
| Olay kaydı her geçişi tutar | İncelemedeki aktivasyon ve elde tutma metrikleri olaylardan hesaplanır |
| Rakip ve ayrışma takibi ayrı dokümanda tutulur, her dilim planından önce güncellenir | Konumlandırma kararı veriyle verilir |

**Şimdi yapılmayanlar**

Giriş ve hesaplar, ödeme, çok kiracılı barındırma, tanıtım sayfası, onboarding, bulut dağıtımı.

**Ürün sınaması**

İncelemedeki test geçerlidir: beş geliştirici, dört hafta, her biri kendi projesiyle; eşikler incelemenin 10. bölümündedir. Bu testten önce ürün altyapısına yatırım yapılmaz.

**Açık stratejik sorular** (takip dokümanında izlenir)

Ad ("Founder OS" adını kullanan birden çok ürün var), yüzey (web uygulaması mı, ajan içi paket mi), veri konumu (yerel öncelikli mi, barındırılan mı) ve dil.
