# Founder OS mobil (Flutter) — v1 kapsamı

24 Kasım 2026 · Durum: **onaylandı (İlyas, 24 Kasım)** · Yazan: kapsam ajanı (Claude Code) · Girdi: `docs/flutter/mimar-notu.md`

İşaretler: **[M]** mimar notundaki sabit çerçeve. **[T]** tasarım dokümanı (`docs/superpowers/specs/2026-11-24-founder-os-design.md`). **[F]** Figma dosyası (`mKBkVjVj1L3Snc8WACw0YW`, "Mobil yön" sayfası, 24 Kasım 2026 durumu). **[Ö]** bu dokümanın önerisi; onaylanmadıkça bağlayıcı değil. Açık sorular rapordadır: `docs/superpowers/reports/2026-11-24-flutter-kapsam-rapor.md`.

## 0. Mimar kararları (24 Kasım)

Bu bölüm rapordaki sorulara (S1-S12) verilen yanıtlardır. Aşağıdaki metinle çelişirse bu bölüm geçerlidir.

| # | Karar |
|---|---|
| S1 | Bütün ekranlar Figma'da çizildi (sayfa `Mobil v1`). Ad ve değerler `docs/flutter/TASARIM.md` içinde. "Çizilmemiş ekrana kod yazılmaz" kuralı kalır; TASARIM'daki "kalıptan türetilir" listesi çizilmiş sayılır |
| S2 | Etiket her yerde "Ajan önerisi" |
| S3 | Web'deki üç fikir için taşıma kodu yazılmaz. M1 telefonda çalışınca elle yeniden yakalanır; metinleri `docs/fikir-adaylari/2026-11-24-ilk-uc-fikir.json` içinde. Bekleme süresinin yeniden başlaması kabul |
| S4 | Geri yükleme yalnızca boş veritabanına yapılır; açık onay ekranı ister; veritabanı dosyası baştan oluşturulur |
| S5 | Ad, Ayarlar'da isteğe bağlı bir alandır; ilk açılışta sorulmaz. Boşsa selam "Merhaba". `app_settings` `owner_id` taşımaz |
| S6 | Kaynak linki dış tarayıcıda açılır: `url_launcher` onaylandı. Uygulamanın kendisi ağ isteği yapmaz, `INTERNET` izni eklenmez. Uzun basınca adres kopyalanır |
| S7 | İki şablonu (`web-saas.v1`, `mobile-app.v1`) mimar M3 planından önce JSON olarak yazar; mobil şablonu İlyas düzeltir |
| S8 | Koyu tema v1 dışında |
| S9 | Kanal değiştirilmez. `pubspec.yaml` alt sınırı makinedeki sürüme göre yazılır (Flutter 3.47, Dart 3.13) |
| S10 | Paket listesi onaylandı, `url_launcher` eklendi. Riverpod için kod üretimi yok. `*.g.dart` commit edilir. Paylaşım hedefi paketi M2 planında seçilir |
| S11 | Kabul. Ajanın önerisi A7 ve A8'de nötr renkte ve dosyanın sonunda gösterilir; Figma güncellendi |
| S12 | Kabul. Ayarlar'daki not: "Veriler yalnızca bu cihazda durur. Yedeği nereye gönderdiğin senin seçimin." |

Onaylanan öneriler **[Ö]**: şablonların gömülü varlık olması (`template_key`, `template_version`), `evidence.actor` ve `evidence.source`, `app_settings`, kendi başına yeterli istem metni, panodaki ilk `json` kod bloğunun alınması, `source` değerinin içe aktarma yoluyla yazılması, bekleyen dosya için kısmi tekil indeks, kanıt linkine kaynak linki kuralı, web referansının donması ve farkların ayrı listede tutulması.

Ekran listesindeki değişiklik: B bölümüne Projeler listesi eklendi. Güncel numaralar: B5 Projeler, B6 Plan, B7 Kararlar, B8 Ajana devir.

§8: İlyas web uygulamasına şimdilik ara verdi (24 Kasım). Bu kapsamın **[Ö]** maddeleri §0'daki kararlarla birlikte onaylıdır.

## 1. Amaç ve kullanıcı

Founder OS'un mobil sürümü, İlyas'ın kendi Android telefonunda çalışan, verisi yalnızca o cihazda duran bir odak aracıdır **[M]**. Web sürümündeki akış aynen geçerlidir: her fikir aynı kapıdan geçer (havuz → araştırma → karar), kabul edilen fikir şablondan plana döner, her an tek bir sıradaki iş görünür, iş kodlama ajanına devredilebilir **[T §1-2]**. Kurallar kodda zorlanır; aşmak gerekçe ister ve olay kaydına geçer.

Kullanıcı tek kişidir: İlyas, kendi telefonu. Hesap, giriş, senkron yoktur **[M]**.

**Ürünleşme yolu.** Tasarımın 14. bölümü geçerlidir: bugün ucuz olan şimdi yapılır (`owner_id` her kök tabloda, saf domain, tek öneri tablosu, metinler tek l10n dosyasında, her geçiş olay kaydında), gerisi ilk dış kullanıcıya kadar yapılmaz. Mobil sürüm bu yola bir şey ekler: veri cihazda durduğu için ürünleşme "hesap + senkron" eklemek demektir; domain ve olay kaydı buna hazır tutulur, ama bu sürümde ağ kodu yazılmaz.

## 2. v1 kapsamı: ekranlar

Ekran adları Figma ve mimar notundaki listeyle aynıdır. "Figma'da" sütunu, ekranın 24 Kasım itibarıyla çizilip çizilmediğini gösterir; çizilmemiş ekranların açıklaması tasarım dokümanından türetilmiştir ve Figma geldiğinde ona uydurulur.

Alt gezinme **[M][F]**: Bugün · Fikirler · yakalama düğmesi (+) · Projeler · Ayarlar. Yakalama düğmesi her sekmeden "Fikir yakala" sayfasını açar (hedef 1: 10 saniyeden kısa).

Kural kodları: K1 bir araştırma · K2 iki aktif proje · K3 kabul edilmiş dosya olmadan go yok · K4 24 saat bekleme · K5 7 gündür kanıtsız aktif proje varken yeni araştırma yok · K6 adım yalnızca kanıtla kapanır · K7 ajan yalnızca öneri ve kanıt yazar **[T §4]**. K1-K6 gerekçeyle aşılır ve `limit.overridden` olayı olarak kaydedilir; K7 aşılamaz.

### A · Fikir kapısı (M1, M2)

| # | Ekran | Figma'da | Ne gösterir | Eylemler | Kural |
|---|---|---|---|---|---|
| A1 | Fikirler | Var (`A1 · Fikirler`) | Tarih ve selam; üç sayaç (Araştırmada `n/1`, Havuzda, Karar); "Şu an araştırmada" odak kartı (durum etiketi, önem, başlık, dosya durumu satırı); havuz kartları (önem, başlık, açıklamanın ilk satırı, bekleme çipi "23 sa sonra") | Odak kartında birincil eylem dosya durumuna göre değişir (A5, A7); ikincil "Karar ver". Havuz kartı → A3 | K1 sayacı; K4 çipi |
| A2 | Fikir yakala | Var (`A2 · Fikir yakala`) | Alt sayfa: başlık alanı (odakta), önem seçimi (Düşük/Orta/Yüksek, varsayılan Orta), "Açıklama ekle", "Havuzda 24 saat bekler" bilgisi | "Havuza at" (birincil), "Vazgeç" | Hiçbir kural yakalamayı engellemez **[T hedef 1]**. Başlık kırpılmış 1-120 karakter |
| A3 | Fikir detayı (havuzda) | Var (`A3 · Fikir detayı (havuzda)`) | Durum etiketi, önem, başlık, açıklama; bekleme kutusu ("23 saat sonra araştırmaya alınabilir", "Havuza bugün 20:05'te girdi"); önem seçimi; Geçmiş (bu fikrin olayları, zaman sırasıyla) | "Araştırmaya al" (birincil), "Karar ver" (ikincil: yalnızca no-go ve park), üst menü (⋯) | K1, K4, K5 → A4 |
| A4 | Kural anı (24 saat) | Var (`A4 · Kural anı (24 saat)`) | Alt sayfa: kuralın adı, kalan süre, kuralın nedeni (tek cümle), "İstisna gerekçesi" alanı, "İstisna olay kaydına yazılır" notu | "Bekle", "Gerekçeyle aş" (gerekçe kırpıldıktan sonra boşsa pasif) | K4. Aynı anda birden çok kural ihlal edilirse hepsi aynı sayfada listelenir (K1, K4, K5 sırasıyla) |
| A5 | Fikir detayı (araştırmada, dosya bekleniyor) | Var (`A5 · Fikir detayı (araştırmada)`) | "Bekleniyor" etiketli araştırma dosyası kartı, üç numaralı adım: 1 İstemi ajana ver, 2 Ajan araştırsın, 3 Dosyayı içe aktar; "Ajan yalnızca öneri yazar; karar sende" notu | "Ajana ver" (birincil; §5.1 metnini paylaşım sayfasına verir), "İçe aktar" → A6, alt çubukta "Karar ver" | K3 (go yalnızca kabul edilmiş dosyayla; no-go ve park serbest). Önceki dosya reddedildiyse ret gerekçesi kartta görünür |
| A6 | Araştırma dosyasını içe aktar | Var (`A6 · Araştırma dosyasını içe aktar`) | Alt sayfa: "Panodan yapıştır" ve "Dosya seç" kaynakları; doğrulama başarısızsa hata kutusu ("Dosya N yerde şemaya uymuyor", her satırda alan yolu ve mesaj) | "Yeniden dene" (birincil), "Hataları kopyala" (§5.3 metni), kapat | Şema + `validateBrief` (§5.3). Paylaşım hedefinden gelen dosya bu sayfayı doğrudan açar |
| A7 | Fikir detayı (dosya geldi) | Var (`A7 · Fikir detayı (dosya geldi)`) | "Ajan önerisi" etiketli dosya kartı: özet, rakipler (ad, fiyat, kaynak alan adı çipi), "Şikâyetler · n" ve "Arama kaydı · n" satırları; kartın sonunda nötr renkte ajanın önerisi ("Ajanın önerisi: Go", "3 rakip · 5 şikâyet · 14 kaynak"; §0, S11) | "Kabul et" (birincil), "Reddet" (gerekçe ister), satırlar → A8 | K7: kabul ve ret yalnızca kullanıcı eylemi |
| A8 | Araştırma dosyası (tam görünüm) | Var | Dosyanın bütün bölümleri, web inceleme sayfasıyla aynı sırada **[T §7]**: özet, problem, talep işaretleri, rakipler, şikâyetler, regülasyon ("hukuki görüş değildir"), trendler ("zayıf sinyal"), platform seçenekleri, riskler, açık sorular, ajanın önerisi (nötr renkte; §0, S11), arama kaydı; her kaynaklı satırda alan adı ve erişim tarihi | Kaynak satırına dokunmak tam adresi gösterir ve tarayıcıda açar **[Ö]** (bkz. rapor, soru S6) | Kaynak linki kuralı (§7, `isFullHttpUrl`) |
| A9 | Karar ver | Var | Tek ekran **[T hedef 7]**: karar (Go / No-go / Park), gerekçe (boş başlar, ajanın gerekçesi kopyalanmaz **[T §7]**), go için reddedilen alternatif, park için yeniden bakma tarihi | "Kararı kaydet"; K3 engelinde kural sayfası (C2) | K3; go yalnızca araştırmadaki fikre; K2 Dilim M3'te go anında devreye girer |
| A10 | Fikirler (karara bağlanan) | Var | Karara bağlanan fikirler: karar etiketi, karar tarihi, park için yeniden bakma tarihi, go için "sırada" ya da proje adı | Kart → fikir detayı (salt okunur + "Havuza geri al", gerekçe ister) | Geri alınan fikirde K4 süresi yeniden başlar |

### B · Proje ve Bugün (M3, M4)

Figma'da bu bölümün ekranları çizildi (B1-B8; bkz. §0 ve `TASARIM.md`). Açıklamalar tasarım dokümanının 2, 4, 6, 8 ve 9. bölümlerinden ve web planındaki `nextAction`/`canComplete` kurallarından türetildi.

| # | Ekran | Ne gösterir | Eylemler | Kural |
|---|---|---|---|---|
| B1 | Proje başlat (şablon seçimi) | Go kararı verilmiş ve sıradaki fikir; şablon seçenekleri (`web-saas.v1`, `mobile-app.v1`) **[T §6]** ve her şablonun fazları; aktif proje sayısı `n/2` | "Projeyi başlat"; yer yoksa "Sırada beklet" ya da bir projeyi gerekçeyle duraklat | K2. Proje doğrulama fazından başlar **[T §2]** |
| B2 | Bugün | Dönüş özeti (son açılıştan bu yana süre, son kapanan adım, son karar); aktif projeler (`n/2`), her biri için sıradaki iş, "neden şimdi" gerekçesi; fikir kapısı özeti; son 30 günün istisna sayısı **[T §9]** | Projede "Kanıt ekle ve kapat", "Ajana ver", "Atla…" (gerekçe) | `nextAction`; K5 uyarısı ("8 gündür kanıt yok") |
| B3 | Adım detayı | Faz, hedef, çıktı, bitiş kriterleri (her biri kanıtlı/kanıtsız), bağımlılıklar, görevler (kontrol listesi), adımın olayları | "Kanıt ekle", "Kapat" (kanıt tamamsa birincil), "Başla", "Blokla…", "Atla…", "Ajana ver" | K6 (`canComplete`): kanıtsız kapatma gerekçeyle aşılır ve kayda geçer |
| B4 | Kanıt ekle | Kriter seçimi, kanıt türü (link, commit, metrik, not), adres ya da metin | "Kanıtı kaydet" | Kanıt linki de §7'deki link kuralına uyar **[Ö]** |
| B5 | Projeler | Aktif projeler (`n/2`), her biri için faz, ilerleme ve son kanıt zamanı; duraklatılan projeler | Proje → B6; "Mevcut projeyi içeri al"; duraklat ve devam ettir (gerekçe ister) | K2; K5 uyarısı |
| B6 | Plan | Fazlara göre adımlar, durumları, "hazır" ve "gözden geçir" işaretleri | Adım → B3; "Bu adımı sabitle" (odak) | `nextAction` sıralaması; "gözden geçir" yayılımı **[T hedef 5]** |
| B7 | Kararlar | Projenin karar günlüğü: soru, seçim, gerekçe, alternatifler, geçerli/yerini aldı; kararın bağlı adımları | "Kararı değiştir" (yeni karar eskisinin yerini alır; bağlı adımlar "gözden geçir" olur) | Karar günlüğü yalnızca eklenir; eski karar silinmez |
| B8 | Ajana devir | Devir paketi önizlemesi (§5.4): proje özeti, geçerli kararlar, mevcut adım, bitiş kriterleri, kanıtın nasıl geri yazılacağı | "Paylaş", "Kopyala" | K7: devirden dönen kanıt öneri olarak gelir; adımı kullanıcı kapatır |

### C · Diğer

| # | Ekran | Figma'da | Ne gösterir | Eylemler | Kural |
|---|---|---|---|---|---|
| C1 | İlk açılış (boş durum) | Var | Tek cümlelik açıklama ve tek eylem: ilk fikri yakala; yedekten geri yükleme bağlantısı | "İlk fikrini yaz" → A2; "Yedekten yükle" → C3 | Veritabanı ve yerel kullanıcı ilk açılışta oluşturulur; ikinci açılışta kopya oluşmaz |
| C2 | Kural sayfaları (K1, K2, K3, K5) | Var | A4 ile aynı kalıp: kural adı, durumu anlatan sayılar (ör. "Araştırmada zaten bir fikir var: <başlık>"), kuralın nedeni, istisna gerekçesi | "Bekle" / ilgili ekrana git (ör. K1'de araştırmadaki fikre), "Gerekçeyle aş" | K1, K2, K3, K5; K7 için sayfa yok, aşılamaz |
| C3 | Ayarlar | Var | Yedek (dışa aktar, içe aktar), son yedek tarihi, uygulama sürümü, veri konumu açıklaması ("veriler yalnızca bu telefonda") | "Yedeği dışa aktar" (paylaşım sayfası), "Yedekten geri yükle" (bkz. §4.4) | Geri yükleme onay ister |

## 3. Kapsam dışı (v1)

Tasarımın 3. bölümündeki liste geçerlidir **[T]**: giriş ve hesaplar, ekip, ödeme, bulut barındırma, uygulama içinden LLM API çağrısı, araç kataloğu, serbest sohbet, görev yönetimi (sprint, etiket, atama), şablon editörü, MCP sunucusu, ajanı uygulamanın kendisinin başlatması.

Mobil için ek olarak **[M]**:

- iOS derlemesi ve tablet düzeni.
- Sunucu, senkron, bulut yedeği, analitik ya da hata raporlama SDK'sı, reklam, bildirim servisi.
- Ajanla doğrudan köprü (yerel ağ sunucusu, ADB, MCP, ortak klasör izleme). Uygulama ajana yalnızca metin verir, ajandan yalnızca dosya alır.
- Koyu tema **[Ö]**: Figma yalnızca açık temayı tanımlıyor; koyu tema ayrı bir tasarım işidir (rapor, soru S8).
- İngilizce arayüz (l10n altyapısı kurulur, ikinci dil eklenmez).

## 4. Veri modeli

Temel: web şeması (`src/db/schema.ts`, Drizzle) ve tasarımın 6. bölümü. Proje tarafı (M3, M4) için kaynak `docs/reference/schema.postgres.sql`'dir, çünkü web uygulaması proje tablolarını henüz yazmadı.

Genel kurallar **[M][T]**:

- Kimlikler UUID v4 metni. Zamanlar UTC milisaniye tamsayı: sütun `INTEGER`, Dart'ta UTC `DateTime`, dönüşüm `UtcMillisConverter` ile. Drift'in kendi `DateTime` sütun tipi kullanılmaz: varsayılanı saniye hassasiyetinde saklar ve değeri yerel saatle döndürür (mimar düzeltmesi, M1 planı).
- JSON alanları metin olarak saklanır.
- `owner_id` her kök tabloda durur ve tek yerel kullanıcıya (`local`) bağlanır.
- CHECK kısıtları ve yabancı anahtarlar veritabanında tanımlıdır; `PRAGMA foreign_keys = ON` her bağlantıda açılır.
- `events` tablosu tetikleyiciyle korunur: UPDATE ve DELETE `RAISE(ABORT, 'events are append-only')`.
- Her durum değişikliği ile olayı aynı transaction'dadır.

### 4.1 Fikir kapısı tabloları (M1, M2) — web şemasıyla aynı

| Tablo | Sütunlar ve kısıtlar | Web'den farkı |
|---|---|---|
| `users` | `id` PK, `name`, `created_at` | Yok. `name` Fikirler ekranındaki selamda kullanılır ("Merhaba İlyas"); ilk açılışta nasıl girileceği açık (rapor, S5) |
| `ideas` | `id`, `owner_id`, `title` (kırpılmış 1-120), `pitch` (varsayılan `''`), `importance` 1-3, `status` (`pool`, `researching`, `go`, `no_go`, `parked`), `revisit_at`, `project_id`, `created_at`, `pooled_at`, `research_started_at`, `decided_at`. CHECK: karar durumları ⇔ `decided_at` dolu; `researching` ⇒ `research_started_at` dolu. İndeks `(owner_id, status)` | Yok |
| `decisions` | `id`, `owner_id`, `idea_id`, `project_id`, `category` (`idea`, `product`, `scope`, `tech`, `tool`, `pricing`, `other`), `question`, `choice`, `rationale` (kırpılmış boş olamaz), `alternatives` JSON, `status` (`accepted`, `superseded`), `superseded_by`, `decided_at`. CHECK: `superseded` ⇔ `superseded_by` dolu; `idea_id` ya da `project_id` dolu | M3'te `projects` yabancı anahtarı eklenir; `source_suggestion_id` (Postgres referansındaki) eklenir **[Ö]** |
| `suggestions` | `id`, `owner_id`, `idea_id`, `project_id`, `kind` (`research_brief`, `decision_draft`, `plan_patch`), `payload` JSON, `status` (`pending`, `accepted`, `rejected`, `expired`), `source`, `created_at`, `resolved_at`. CHECK: `pending` ⇔ `resolved_at` boş; `idea_id` ve `project_id`'den tam biri dolu | `source` değerleri değişir: `agent:<ad>` yerine içe aktarma yolu da yazılır, ör. `agent:claude via clipboard` **[Ö]** (bkz. §5.2). Bekleyen araştırma dosyası için kısmi tekil indeks önerilir: `(idea_id) WHERE kind = 'research_brief' AND status = 'pending'` **[Ö]** |
| `events` | `id` otomatik artan, `owner_id`, `idea_id`, `project_id`, `actor` (`user`, `system`, `agent`), `type`, `payload` JSON, `created_at`. Yalnız ekleme tetikleyicileri | Yok. Olay tipleri web ile aynıdır: `idea.captured`, `idea.importance_set`, `research.started`, `limit.overridden`, `idea.decided`, `idea.reopened`, `brief.submitted`, `brief.accepted`, `brief.rejected`, `idea_evidence.added`, `idea_evidence.imported` (Alpha A2; tablo `idea_evidence`, §4.2'deki proje `evidence` tablosundan ayrı), `hypothesis.added`, `experiment.added`, `experiment.result_recorded` (Beta B1; tablolar `hypotheses`, `experiments`), `experiment.decided` (Beta B2; tablo `experiment_decisions`); M3-M4 ile `project.*`, `step.*`, `evidence.added`, `decision.superseded`, `handoff.exported`, `backup.exported`, `backup.imported` |

### 4.2 Proje tabloları (M3, M4) — web'de henüz yok

| Tablo | Sütunlar ve kısıtlar | Postgres referansından farkı |
|---|---|---|
| `projects` | `id`, `owner_id`, `idea_id` (köken; içeri alınan projede boş), `name` (1-120), `brief` JSON, `template_key`, `template_version`, `focus_step_id`, `status` (`active`, `paused`, `archived`), `activated_at`, `last_seen_at`, `created_at` | `template_id` yerine `template_key` + `template_version` (şablonlar uygulamaya gömülü varlık; ayrıca `workflow_templates` tablosu tutulmaz) **[Ö]**. `idea_id` ve `activated_at` eklendi (K2, K5 için) **[T §6]** |
| `project_steps` | `id`, `project_id`, `template_step_key`, `phase` (`validate`, `scope`, `architect`, `build`, `launch`, `measure`), `title` (1-160), `goal`, `deliverable`, `done_criteria` JSON `[{id, text, required}]`, `position`, `status` (`todo`, `in_progress`, `blocked`, `done`, `skipped`), `status_reason`, `needs_review`, `origin` (`template`, `user`, `ai`), `started_at`, `completed_at`, `updated_at`. CHECK: `blocked`/`skipped` ⇒ `status_reason` dolu; `done` ⇔ `completed_at` dolu | Aynı. Bileşik yabancı anahtarlar (`project_id`, `id`) korunur |
| `step_dependencies` | `project_id`, `step_id`, `depends_on_step_id`; PK üçlü; CHECK `step_id <> depends_on_step_id` | Aynı |
| `evidence` | `id`, `project_id`, `step_id`, `criterion_id`, `kind` (`link`, `commit`, `metric`, `note`), `url`, `body`, `actor` (`user`, `agent`), `source`, `created_at`. CHECK: `url` ya da `body` dolu | `url` kuralı §7'deki tam adres kuralıdır; `actor` ve `source` eklendi (ajandan gelen kanıt K7 gereği ayırt edilir) **[Ö]** |
| `decision_steps` | `project_id`, `decision_id`, `step_id` | Aynı |
| `tasks` | `id`, `project_id`, `step_id`, `title` (1-200), `done`, `position`, `origin` | Aynı |
| `app_settings` | `key` PK, `value` JSON | Yeni **[Ö]**: son yedek zamanı, son açılış zamanı (dönüş özeti için). `owner_id` taşımaz, cihaz ayarıdır (rapor, S5) |

### 4.3 Şablonlar

`web-saas.v1` (6 faz, 14 adım; incelemedeki tanım) ve `mobile-app.v1` (taslağı Claude yazar, İlyas düzeltir) **[T §6]**. Uygulamaya `assets/templates/*.json` olarak gömülür. `web-saas.v1` içeriği repoda henüz dosya olarak yok; yalnızca inceleme PDF'inde tarif ediliyor (rapor, S7).

### 4.4 Yedek

**[M]** bütün veriyi tek JSON dosyası olarak dışa ve içe aktarma. Biçim **[Ö]**:

```json
{
  "format": "founder-os-backup",
  "version": 1,
  "exportedAt": "2026-12-01T12:00:00.000Z",
  "schemaVersion": 1,
  "tables": { "users": [ ... ], "ideas": [ ... ], "decisions": [ ... ], "suggestions": [ ... ], "events": [ ... ] }
}
```

Satırlar veritabanı sütun adlarıyla, zamanlar ISO 8601 UTC metniyle yazılır. İçe aktarma **[Ö]**: yalnızca boş veritabanına (ilk açılış ya da onaylı "her şeyi sil ve yükle"); birleştirme yok. Neden: olay kaydı yalnızca eklenir; iki geçmişi birleştirmek olayların sırasını ve anlamını bozar. Bu kural `events` tablosunun silinmesini gerektirir; tetikleyici bunu engellediği için geri yükleme veritabanı dosyasını baştan oluşturur (rapor, S4).

## 5. Ajan arayüzü

**[M]**: uygulama ajana metin verir, ajandan dosya alır; başka köprü yok. Kabul, ret, karar, adım kapatma ve kural aşma yalnızca kullanıcı eylemidir (K7).

### 5.1 Dışarı giden metin: araştırma istemi

"Ajana ver" Android paylaşım sayfasını açar; metin aynı anda panoya da kopyalanır **[Ö]**. Metin kendi başına yeterlidir: ajanın `idea-research` skill'ine ya da Founder OS deposuna erişimi olmayabilir (ör. telefondaki Claude uygulaması). Biçim **[Ö]**:

````text
Founder OS araştırma istemi (biçim 1)

Aşağıdaki fikri araştır ve sonucu tek bir JSON bloğu olarak ver. Karar verme; dosya bir öneridir, kararı kullanıcı verir.

Fikir kimliği: 1016d8d4-087a-4db1-a632-6121311939d0
Başlık: Flutter için kalem ve PDF işaretleme SDK'sı (ücretli paket)
Önem: 3/3
Açıklama: <pitch, olduğu gibi>
Araştırma başladı: 2026-11-25
Önceki dosya: reddedildi, gerekçe: "<ret gerekçesi>"   ← yalnızca bu turda reddedilen dosya varsa

Kurallar
- Her iddia, bu oturumda açıp okuduğun bir sayfaya dayanır. Kaynak bulamadığın iddiayı yazma; aramayı searchLog'a ekle.
- sourceUrl tam adrestir (https://alan.adi/yol). Yalnızca "https://" ya da örnek adres geçersizdir.
- accessedAt bugünün tarihidir (YYYY-AA-GG).
- Şikâyetleri alıntılama, kendi cümlenle özetle. Fiyatı yalnızca rakibin kendi sayfasından al.
- Trend her zaman zayıf sinyaldir. regulatory hukuki görüş değildir.
- En az 2 rakip yaz; bulamazsan en az 3 ayrı arama sorgusunu searchLog'a yaz.
- En fazla 25 arama ya da sayfa okuması.

Bölümler ve ölçütler: <idea-research skill'inin 3. ve 4. bölümü, kısaltılmadan>

Yanıtın son bölümü şu iskeletle başlayan tek bir ```json bloğu olsun; ideaId'yi değiştirme:
```json
{ "ideaId": "1016d8d4-...", "summary": "", ... }
```
````

Metnin şablonu uygulamaya gömülü bir varlıktır (`assets/agent/research_prompt_tr.txt`); yer tutucular doldurulur. "Bölümler ve ölçütler" kısmı skill dosyasından kopyalanır ve ikisinin aynı kaldığını bir test denetler (§8'deki skill testi kalıbıyla) **[Ö]**.

### 5.2 İçeri alma yolları

| Yol | Nasıl | Not |
|---|---|---|
| Panodan yapıştır | A6'da "Panodan yapıştır"; Flutter'ın yerleşik `Clipboard` API'si | Ajan yanıtının tamamı yapıştırılabilir: metin JSON değilse içindeki ilk ```json bloğu alınır **[Ö]** |
| Dosya seç | A6'da "Dosya seç"; sistem dosya seçicisi, `.json` | Masaüstündeki ajanın yazdığı dosya telefona Drive, e-posta ya da USB ile gelir |
| Paylaşım hedefi | Başka uygulamada "Paylaş → Founder OS"; metin ya da `application/json` dosyası | Uygulama A6'yı doğrudan açar, araştırmadaki fikre göre doldurur |

Ortak işlem sırası: baştaki UTF-8 BOM atılır → boyut en fazla 1 MB → JSON ayrıştırılır → şema → `validateBrief` (fikir araştırmada olmalı; en az 2 rakip ya da 3 sorgu) → `suggestions` tablosuna `pending` olarak yazılır, aynı fikrin bekleyen dosyası `expired` olur, olay `brief.submitted` (`actor = agent`). `source` değeri ajanın adı bilinmediği için içe aktarma yoluyla yazılır: `agent:unknown via clipboard|file|share` **[Ö]**.

### 5.3 Doğrulama hatalarının gösterimi

A6'daki hata kutusu **[F]**: başlık "Dosya N yerde şemaya uymuyor"; her hata için alan yolu (ör. `competitors.0.sourceUrl`) ve Türkçe mesaj. Alan yolları ve mesajlar web uygulamasındakiyle birebir aynıdır (`src/domain/brief.ts`), böylece aynı ajan iki yüzeyde aynı geri bildirimi alır. JSON hatası, boyut hatası ve boş pano tek satırlık hata olarak gösterilir.

"Hataları kopyala" ajana geri verilecek metni panoya koyar **[Ö]**:

```text
Founder OS araştırma dosyası doğrulamadan geçmedi (2 hata). Düzeltip JSON bloğunu yeniden ver:
- competitors.0.sourceUrl: Kaynak linki http(s) ile başlayan tam bir adres olmalı
- recommendation.rationale: Öneri gerekçesi boş olamaz
```

### 5.4 Devir paketi (M4)

Tasarımın 8. bölümündeki `buildContext()` çıktısı, Markdown: proje özeti, geçerli kararlar, plan, mevcut adım, bitiş kriterleri, kanıtın nasıl geri yazılacağı. Kanıtın dönüş yolu araştırma dosyasıyla aynıdır: ajan kanıtı JSON olarak verir, kullanıcı A6 kalıbıyla içe aktarır, kanıt `evidence` tablosuna `actor = agent` ile yazılır, adımı kullanıcı kapatır. Kanıt dosyasının şeması M4 planında yazılır.

### 5.5 `idea-research` skill'inde gereken değişiklik

Skill bugün `npm run fos -- idea show` ile fikri okuyor ve `npm run fos -- research submit` ile gönderiyor. Mobilde `fos` yoktur. Gereken değişiklik **[Ö]** (skill'i bu görev değiştirmez; M2 planında yapılır):

1. **Girdi:** fikir bağlamı istem metninden okunur (§5.1). `fos idea show` yalnızca web sürümü için kalır ya da kaldırılır (web dondurulursa kaldırılır).
2. **Çıktı:** dosya `fos` ile gönderilmez. Ajan, sohbet arayüzündeyse yanıtın sonunda tek bir ```json bloğu verir; dosya sistemine erişimi varsa ek olarak `research/<fikir-kimliği>.json` yazar ve kullanıcıya dosyayı telefona taşıma yolunu söyler.
3. **Doğrulama:** ajan `fos`'un hata listesini artık görmez. Kullanıcı "Hataları kopyala" metnini yapıştırınca ajan dosyayı düzeltir; en fazla üç tur.
4. **Ortak kurallar:** skill'in 2-4. bölümleri (kurallar, arama planı, bölümler) istem şablonuyla aynı kalır; tek kaynak skill dosyasıdır.

## 6. Dilimler ve "bitti" ölçütleri

Her dilim ayrı bir plandır; her planın sonunda `flutter analyze` ve `flutter test` yeşil, debug APK derlenir ve İlyas'ın telefonunda kurulur.

| Dilim | İçerik | Bitti ölçütü |
|---|---|---|
| **M1 · Fikir kapısı** | Proje iskeleti (`mobile/`), tema ve yazı tipi, l10n, Drift şeması (§4.1, `suggestions` hariç), domain taşıması (`ideas.ts`), fikir servisi, A1, A2, A3, A4, A9 (go yalnızca K3 istisnasıyla), A10, C1, C2 (K1, K3) | İlyas telefonda fikir yakalar (10 saniyeden kısa); K1 ve K4 engeli kural sayfasıyla görünür ve gerekçeyle aşılır; karar verilir; uygulama kapatılıp açılınca durum korunur. Domain testleri web'deki `ideas.test.ts` durumlarının hepsini kapsar |
| **M2 · Araştırma dosyası** | `brief.ts` taşıması, `suggestions` tablosu, istem metni (§5.1), A5, A6, A7, A8, üç içe aktarma yolu, ret ve kabul, K3'ün gerçek olması, skill değişikliği (§5.5) | Gerçek bir fikir uçtan uca geçer: "Ajana ver" → ajan → içe aktar → kabul → kendi gerekçesiyle karar. Bu bir kez telefonda yapılmadıysa dilim bitmemiştir (web Dilim 2 ile aynı ölçüt) |
| **M3 · Proje ve Bugün** | §4.2 tabloları, şablonlar, `instantiate`, `transition`, `nextAction`, `canComplete`, B1, B2, B3, B4, B5, B6, C2 (K2, K5) | Go kararından proje açılır; Bugün ekranı sıradaki işi ve nedenini gösterir; adım kanıtla kapanınca sıradaki iş değişir; K2 ve K5 engelleri görünür |
| **M4 · Kararlar, devir, dönüş özeti, yedek** | B7, B8, "gözden geçir" yayılımı, dönüş özeti, C3, yedek dışa/içe aktarma | Karar değişince bağlı adımlar "gözden geçir" olur; devir paketi paylaşılır; yedek dışa aktarılıp temiz kurulumda geri yüklenince bütün fikirler, kararlar ve olaylar aynen gelir |

## 7. Taşıma eşlemesi

Dart adlandırması `snake_case` dosya, `lowerCamelCase` fonksiyon. Test adları Türkçe test adlarının aynısıdır; tablo güdümlü durumlar satır satır taşınır.

| TypeScript (web) | Dart (mobil) | Test (web → mobil) |
|---|---|---|
| `src/domain/ideas.ts`: `LIMITS`, `IdeaStatus`, `Verdict`, `IdeaAction`, `IdeaFact`, `ActiveProjectFact`, `Violation`, `Gate`, `canStartResearch`, `canDecideGo`, `canActivateProject`, `nextIdeaStatus` | `mobile/lib/domain/ideas/limits.dart`, `idea_status.dart`, `violation.dart` (`sealed class`), `gate.dart`, `idea_rules.dart` | `src/domain/ideas.test.ts` (25 durum: 10 adlı test, K5 için 4 satır, geçiş tablosu için 13 satır) → `mobile/test/domain/ideas/idea_rules_test.dart` |
| `src/domain/brief.ts`: `ResearchBrief`, `parseBrief`, `validateBrief`, `BriefIssue`, `isFullHttpUrl` | `mobile/lib/domain/brief/research_brief.dart` (değişmez sınıflar), `brief_parser.dart` (elle yazılmış ayrıştırıcı; alan yolları Zod'un `a.0.b` biçimiyle aynı), `brief_rules.dart`, `source_url.dart` | `src/domain/brief.test.ts` (16 durum, skill iskeleti testi dahil) → `mobile/test/domain/brief/brief_parser_test.dart`, `brief_rules_test.dart`. Dart'ın `Uri.parse` davranışı WHATWG `URL`'den farklıdır; kaynak linki testlerinin 6 durumu (4 ret, 2 kabul) birebir geçmelidir |
| `src/domain/plan.ts`: `PHASES`, `Step`, `Dep`, `isReady`, `NextAction`, `nextAction`, `canComplete`, `PlanPatch`, `validatePatch` | `mobile/lib/domain/plan/phase.dart`, `step.dart`, `next_action.dart`, `can_complete.dart`, `plan_patch.dart` | `src/domain/plan.test.ts` (18 durum) → `mobile/test/domain/plan/*_test.dart`. M3'te taşınır |
| (web'de yok) `instantiate`, `transition` **[T §10]** | `mobile/lib/domain/plan/instantiate.dart`, `transition.dart` | Yeni: geçiş tablosu satır başına bir test |
| `src/services/ideas.ts` (`ideaService`, hata sınıfları, `expectedStatus` ile bayat sekme tespiti) | `mobile/lib/domain/ideas/idea_repository.dart` (arayüz), `mobile/lib/data/ideas/drift_idea_repository.dart` | `src/services/ideas.test.ts` (9 durum) → `mobile/test/data/ideas/idea_repository_test.dart` (bellek içi Drift) |
| `src/services/briefs.ts` (`briefService`, `BriefStateError`, `rejectReason`, tur kapsamlı `latestForIdea`) | `mobile/lib/domain/brief/brief_repository.dart`, `mobile/lib/data/brief/drift_brief_repository.dart` | `src/services/briefs.test.ts` (9 durum) → `mobile/test/data/brief/brief_repository_test.dart` |
| `src/db/schema.ts`, `drizzle/*.sql` | `mobile/lib/data/db/tables.dart`, `app_database.dart`, Drift migration'ları | `src/db/schema.test.ts` (10 durum) → `mobile/test/data/db/schema_test.dart` |
| `src/cli/fos.ts` (BOM, 1 MB, geçersiz JSON, hata satırları) | Komut satırı taşınmaz. Okuma ve hata biçimi: `mobile/lib/domain/brief/brief_import.dart` | `src/cli/fos.test.ts`'deki dosya durumları (geçersiz JSON, 1 MB, BOM, tek rakip) → `mobile/test/domain/brief/brief_import_test.dart`; K7 komut testleri yerine: "ajandan gelen her öneri `actor = agent`" testi |
| `src/ui/messages.tr.ts` (`violationText`, `t`, `researchHandoffPrompt`, `sourceLabel`) | `mobile/lib/l10n/app_tr.arb`; istem şablonu `mobile/assets/agent/research_prompt_tr.txt`; `sourceLabel` → `mobile/lib/presentation/common/source_label.dart` | `src/ui/messages.test.ts` (3 durum) → `mobile/test/l10n/messages_test.dart` |

## 8. Web uygulamasının durumu

**Mimarın önerisi [M]:** Next.js uygulaması dondurulur. Kurallar ve testler için referans olarak repoda kalır; yeni özellik yazılmaz.

Bu öneri onaylanırsa sonuçları:

- `src/domain/**` ve testleri, Dart taşımasının referansıdır. Mobilde bir kural değişirse web'deki karşılığı da güncellenir mi, yoksa referans o tarihte mi donar? Önerim: donar; `docs/flutter/` altında "web referansından farklar" listesi tutulur **[Ö]**.
- `npm run fos` ve `idea-research` skill'inin `fos` adımları yalnızca web için çalışır; skill M2'de §5.5'e göre değişince web akışı kırılır. Dondurma kararı bu kırılmayı kabul etmek demektir.
- Web veritabanında bugün havuzda üç gerçek fikir var (24 Kasım'da eklendi). Bunların mobile taşınması için bir yol gerekir: yedek biçiminde (§4.4) tek seferlik bir dışa aktarma betiği ya da elle yeniden yakalama (rapor, S3).
- Web'in ertelenen açık konuları (A4, A5, A7) kapatılmadan arşive gider.

**Karar (İlyas, 24 Kasım):** ☒ Ara ver (şimdilik dondur) ☐ Paralel sürdür. Web kodu yalnızca okunur; yeni özellik ve düzeltme yazılmaz. Mobilde değişen kural `docs/flutter/web-farklari.md` listesine yazılır (ilk fark çıktığında oluşturulur).

## 9. Riskler ve açık sorular

### 9.1 En büyük risk: telefon ile ajan arasındaki köprü

Araştırma dosyası 10-60 KB JSON'dur. Telefonda uzun JSON'u seçip kopyalamak hataya açıktır; ajanın nerede çalıştığı da belli değildir. Üç somut akış ve bedelleri:

| Akış | Adımlar | Artı | Bedel |
|---|---|---|---|
| **1 · Telefonda sohbet ajanı (Claude ya da ChatGPT uygulaması)** | "Ajana ver" → paylaşım sayfası → Claude uygulaması; ajan web aramasıyla araştırır, yanıtın sonunda JSON bloğu verir → yanıtı uzun basıp "Kopyala" → Founder OS'ta "Panodan yapıştır" | Masaüstü gerekmez; en az hamle (hedef 7: iki hamle) | Ajanın repo skill'ine erişimi yoktur, istem kendi başına yeterli olmalıdır (§5.1). Sohbet uygulamasının web araması ve kaynak açma yeteneği Claude Code kadar güçlü olmayabilir; "kaynağı gerçekten açtım" kuralı denetlenemez. Bazı sohbet uygulamaları kod bloğunu tek dokunuşla kopyalamaz; tüm yanıtı kopyalamak gerekir (bu yüzden içe aktarma ilk ```json bloğunu ayıklar) |
| **2 · Masaüstünde Claude Code ya da Codex, dosya ile dönüş** | "Ajana ver" → paylaşım sayfası → kendine e-posta ya da Drive'a not → masaüstünde ajan oturumuna yapıştır → ajan `idea-research` skill'iyle `research/<id>.json` yazar → dosya Drive'a, telefonda Drive'dan "Paylaş → Founder OS" ya da "Dosya seç" | En güçlü araştırma (Claude Code araçları, skill, uzun bağlam); dosya bozulmadan gelir | Hamle sayısı fazla (iki yönde cihaz değiştirme); Drive ya da e-posta ara adımı veriyi bir bulut hizmetinden geçirir (veri cihazda durur kuralının dışında, kullanıcının bilinçli eylemi) |
| **3 · Masaüstü ajan, pano senkronu ile dönüş** | Akış 2 gibi, ama dönüşte ajan JSON'u sohbete basar; Windows ile Android arasında pano senkronu (ör. Microsoft Phone Link ya da Gboard bulut panosu) ile telefona geçer → "Panodan yapıştır" | Dosya taşımadan, tek yapıştırma | Pano senkronunun boyut sınırı ve güvenilirliği bilinmiyor; üçüncü taraf hizmet; kurulumu İlyas'ın cihazına bağlı |

**Önerim [Ö]:** M2'de 1 ve 2 birlikte desteklenir (ikisi de aynı üç içe aktarma yolunu kullanır, ek kod gerektirmez); M2'nin "bitti" ölçütü hangisiyle yapıldıysa rapora yazılır, ilk gerçek kullanımdan sonra varsayılan seçilir. 3 yalnızca belgelenir.

### 9.2 Diğer riskler

| Risk | Etki | Azaltma |
|---|---|---|
| Domain taşımasında anlam kayması (ör. URL ayrıştırma, saat yuvarlama, sıralama kararlılığı) | Web ve mobil aynı dosyayı farklı değerlendirir | Web testlerinin her durumu Dart'a satır satır taşınır (§7); fark çıkarsa "web referansından farklar" listesine yazılır |
| Drift'te CHECK, tetikleyici ve kısmi indeks | Kısıtlar sessizce kaybolur | Şema testleri (§7) her kısıtı veritabanında dener; migration'lar testte uygulanır |
| Async Dart'ta okuma ile yazma arasında araya girme (çift dokunma) | Bayat durumun üzerine yazma | Yazma, okunan durumu transaction içinde yeniden denetler (`WHERE status = beklenen`); etkilenen satır 0 ise "bayat" hatası. KURALLAR'da kural |
| Figma'nın yarısı çizilmemiş (A8-A10, B, C) | Ajan ekranları kendisi tasarlar, tutarsızlık | Çizilmemiş ekrana kod yazılmaz; ilgili dilim Figma gelince başlar (rapor, S1) |
| Etiket adı: Figma "Ajan önerisi", web "AI önerisi" | Tutarsız dil | Rapor, S2 |

### 9.3 Açık sorular

Bu dokümanda **[Ö]** ile işaretli her madde ve rapordaki "Mimara sorular" (S1-S10) onay bekler.
