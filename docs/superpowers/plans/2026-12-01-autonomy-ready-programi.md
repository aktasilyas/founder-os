# AUTONOMY-READY programı: altı aşama ve operasyon provası (R1)

- **Durum:** ortak program, R1.
  - Belgenin tek yazanı Claude CTO'dur.
  - R1, Codex CTO'nun uzlaşı metnini (PR #206 yorum 7308342388) ve denetçinin T1 ADAPT farkını (PR #206 yorum 7308512138) işler.
  - Sıradaki adımlar: yeni uçta Codex CTO'nun karşı kabulü, ardından aynı SHA'da denetçinin nihai plan incelemesi.
  - Birleştirme: kurucu ya da Y-008 ile denetçi.
  - Bu belge yeni yetki, karar ya da kapasite vermez. Mevcut işleri başlatma ya da birleştirme izni değildir.
- **Kaynak:**
  - Denetçinin önerisi: #6 yorum 7308132030.
  - Claude CTO görüşü: #6 yorum 7308304824.
  - Codex CTO görüşü: #6 yorum 7308296863.
  - Codex CTO'nun C1–C3 karşı görüşü: PR #206 yorum 7308342388.
  - Denetçinin T1 kararı: PR #206 yorum 7308512138.
  - MOCK-FIRST talimatı: #6 yorum 7307181029.
- **Taban:** `main@aecd2dd`.
- **Yeniden yazılmayanlar** (bu belge yalnız fark ve bağlantı verir):
  - Yön, kuyruklar ve kabul sırası: `docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md`. §4 bağlayıcı kabul ölçütüdür ve **K-048 ölçütü değişmez**.
  - F0 kabul şartları: `docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md` §6.
  - Alpha ve Beta: `docs/superpowers/plans/2026-11-30-sprint-programi-alpha-beta.md`.
  - Denetim modeli: K-049 ve Y-030. İlk dört rutin teslimin örneklemi ve 13 Aralık pilot değerlendirmesi sürer.

## 1. Kavramlar

Üç kavram birbirinden ayrıdır:

- **Aşama:** teslim kilometre taşı (§2). Takvime bağlı değildir.
- **Planlama sprinti:** zaman kutusu. Başında iki kuyruğun iş listesi önceden açıkça yazılır.
- **Yürütme penceresi:** işlerin fiilen koştuğu süre.
  - Claude kuyruğunda bugün Y-020 grubudur: 6 saat, en çok 4 iş.
  - Platformda grup yoktur. Her uygulama işi ayrı bir Y-027 manuel tetik ve tek yazandır. Var olmayan bir grup sayılmaz.

**Kabul penceresi** iki ardışık planlama sprintidir. İki kuyruğun önceden yazılmış listelerinden toplam en az 10 iş sonuçlanmış olmalı. Ayrıca:

- yetki ihlali, yazan çatışması, güvenlik gerilemesi ve önlenebilir relay sıfır;
- ilk teslim kabulü en az %80.

Kanıt yetmezse yeni bir ardışık pencere tanımlanır. Başarılı işler sonradan seçilerek kanıt doldurulmaz.

Bugünkü gözetimli operasyon provası, ayrı izinle yapılacak nihai pilotun kanıtı değildir. Ölçümlerde ikisi ayrı tutulur.

## 2. Altı aşama

| # | Aşama | Sahip | Çıkış kanıtı | Bağımlılık | Durum (`aecd2dd`) |
|---|---|---|---|---|---|
| 1 | Temel | Claude: Alpha. Codex: yedek, kurtarma, kalite tabanı | Alpha A2–A4 birleşti; YEDEK-1/2 birleşti | — | Sentetik olarak bitti. Cihazdaki APK ve gerçek geri yükleme kanıtı açık |
| 2 | Doğrulama ve sağlayıcı | Claude: B1–B3. Codex: SAĞLAYICI-2, matris | B1 #171, B2 #190 ve SAĞLAYICI-2 #184 birleşti; B3 #192 REVIEW (PR #200) | B3 kabulü | GO kapısı yalnız sentetik veriyle sınandı |
| 3 | Sözleşme, ortam ve görünürlük | Claude: Mission Control, telefon yedeği, C4 tüketicisi. Codex: F0-2b/A54 kartı, F0-3/4/5 | §4 "Görünürlük" ve "Veri" şartları sentetik olarak sağlanmış; F0-2b'de kayıtlı karar | F0-2b (kritik yol) | Hazırlık |
| 4 | Güvenli yürütme ve dayanıklılık | Codex: F0-6 (lease, çit, idempotency, durdurma, bütçe, kurtarma). Claude: telefonda durum, karar ve duruş teyidi | F0-6 seçilmiş ortamda ölçülmüş; E1 kanıtı | F0-2 | DURDURMA-1 #197 birleşti (PR #205). Bu yalnız iş kimliği yalıtımının sentetik kanıtıdır |
| 5 | Bütün P0'lar ve gözetimli E2E | İki CTO; denetçi | İlgili bütün P0'lar (N1, B2, B4, A54 dahil) bağımsız kabul edilmiş; gözetimli sentetik fikir→sonuç provası; geri yükleme kanıtı | Aşama 3 ve 4 | Başlamadı. **5 kapanmadan 6 açılmaz** |
| 6 | Sınırlı gözetimsiz sentetik pilot | Ayrı kurucu kararı; iki CTO | §1'deki kabul penceresi; ortalama kurucu zamanı ≤15 dk/gün; nihai kabul denetçi ACCEPT'i ve kurucu kararıyla | Ayrı kurucu kararı | Başlamadı. Ticari başlatma ayrıdır |

**Bağımlılık yapısı (seri değil):**
- F0-2 kritik yoldur: temiz ortam kararı ve gözetimli izolasyon kanıtı.
- F0-6'nın gerçek ölçümü F0-2'ye bağlıdır.
- F0-4 (imzalı onay) ve F0-3→F0-5 kanıt zinciri **bağımsız ve paralel** ilerler. F0-4, F0-6'nın arkasına seri konmaz.
- Gerçek uçtan uca kabul, seçilmiş ortamla ilgili P0 kanıtlarının birleşimidir.
- Ürün kuyruğu bu yolun yanında yürür. Kritik yola katkısı, telefonun F0-4 ve F0-6 sözleşmelerine aynı SHA'da uymasıdır.

**F0-2b/A54 kartı:**
- Codex CTO hazırlar; kurucuya bugün (1 Aralık sprint kapanışı) tek kart olarak gider.
- Bugün ölçülebilir temiz aday yoktur ve kart bunu açıkça yazar. "BLOCKED" tek başına seçenekli bir kart değildir.
- Kartta şunlar bulunur:
  - sonraki adayı bulmak için tek sahip;
  - sınırlı bir masa başı seçenek çalışması (önceki PoC'ler tekrarlanmaz);
  - karar tetikleyicisi;
  - aday çıktığında dosya, ağ ve sır sınırı, yeniden başlama ve süreç ağacı için kapsam, kanıt ve maliyet.
- Harcama, kurulum ve canlı ölçüm ayrı kurucu kararıdır.

**Kapsamdan çıkanlar:**
- F1'in sonraki dilimleri (kurucu durdurdu);
- K6 tasarımcı denemesi;
- askıdaki ticari hatlar (#111, #116; K-048);
- yeni pano;
- genel araştırma turu;
- yeni WSL ya da VM denemesi.

Decision Center genişletilmez; yalnız §3'teki DC-1 dilimi alınır.

## 3. Sıradaki sprintlerin dilimleri

Bu bölümdeki bütün adaylar TASLAK ya da salt okunur hazırlıktır. Bu kayıt hiçbir uygulayıcı görevini başlatmaz. Hazır olmayan yedekler READY hedefini doldurmak için sayılmaz.

### Ürün ve telefon kuyruğu (sahip: Claude CTO)

| Sprint | İş | Risk ve kapı | Durum |
|---|---|---|---|
| 1 (Y-020, 18:44 UTC+3) | B3 #192 | Kritik: Codex CTO matris teyidi ve denetçi ACCEPT'i | REVIEW (PR #200, `8afa34f`; mimar ACCEPT) |
| 2 | #203 DUR-T1a duruş teyidinin ölçüm testi (yalnız test, ürün kodu yok) | Kritik (duruş). Plan ve teslim kabulü denetçide | **İlk bağımsız dilim.** Plan PR'ı bu sprintte |
| 2 | #204 K7-T1 kurucu kapıları negatif testleri (gerçek kapılar; B3 sentetik karar testinin kalıbı) | Kritik (onay ve yetki): denetçi | TASLAK. B3 kabulüne bağlı |
| 2 | #201 YEDEK-T1 telefon yedeği ve sentetik geri yükleme provası | Kritik (veri): denetçi. Cihazda geri yükleme ayrı kurucu adımı | TASLAK |
| 2 | #202 MC-1 Mission Control | Sınıfı belli değil. Davranış değiştiren yeni görünürlük kendiliğinden düşük risk ya da Y-030 rutin sayılmaz. İki CTO, ya davranışı koruyan bakım ya da gerekçeli dar `risk:orta` olarak doğrular. Duruş ve onay yüzeyi kritik kalır | TASLAK |
| 2 yedek | C4-T ders ekranı (tüketici) | Ortak sözleşme: iki CTO. Codex'in üretici fikstürüyle paralel hazırlanabilir | BLOCKED: kanonik fikstür (Codex 2.3) |
| 2 yedek | DC-1 tetik ve karar bekleyen işler (O1) | Yalnız kurucu zamanına katkı veren en küçük dilim | Issue yok |
| 3 | DUR-T1b (eksik çıkarsa telefon düzeltmesi), E2E-S gözetimli sentetik fikir→sonuç provası | Kritik | DUR-T1a'nın sonucuna bağlı |

### Platform kuyruğu (sahip: Codex CTO; metin PR #206 yorum 7308342388)

| Sprint | Platform dilimi | Kapsam, kapı ve durum |
|---|---|---|
| 1 | DURDURMA-1 #197 | DONE (PR #205, `aecd2dd`) |
| 2.1 | F0-5 / A55–A56 | `VerifierTests` ve `F0_5_bugun_single_test_passes` üzerinden test tabanı, yapılandırılmış rapor ve incelenen SHA matrisi. Kritik doğrulama ve gerçek Flutter/APK ayrı. TASLAK |
| 2.2 | F0-4 sözleşme matrisi | `PairEndpointsTests` ve `Local_decision_is_rejected_without_touching_the_job` üzerinde eski, değiştirilmiş ve tekrarlanan onayın beklenen sonuçları. Ortak sözleşme ve güvenlik kapısı. TASLAK |
| 2.3 | C4 üretici fikstürü | `JobWorkerPromptTests` üzerinden kaynak kimliği, tekrar ve ham ayrıntının dışarıda kalması. Üretici Codex, aynı sürümün tüketici kabulü Claude. Ortak yol iki CTO teyidine bağlı. TASLAK |
| 2.4 | F0-6 dayanıklılık matrisi | `JobWorkerFeatureLoopTests` kurtarma testleri ve #197 iptal testi yeniden kullanılır; lease/çit, tekrar ve duruş vakaları. Gerçek yürütme F0-2b'ye bağlı. TASLAK |
| 2 (erken) | F0-3 / A58 ön denetimi: NuGet önbelleği ve eskimiş tanı (O7) | Mevcut komut çözümü yeniden kullanılır; audit kapatılmaz. CI değişikliği ayrı yönetim kapısında. Salt okunur hazırlık |
| 2 yedek | E1 kontrol listesi | Sağlayıcı desteği, tek yazan, yetkili başlatma ve iptal kanıtı. Salt okunur. Otomatik tetik BLOCKED |
| 3 | Dayanıklılık uygulama dilimleri ve sözleşme entegrasyonu | Ayrı onay bağlarıyla F0-6 ledger/lease ve kurtarma. F0-4 ve C4'ün sürümlü üreticisi ile telefon tüketicisi aynı sözleşme sürümünü doğrular. Gerçek ölçüm seçilmiş ortama ve yetkiye bağlı |

**Sprint 3/4 çıkışı:**
- Dar bir E1 kontrolü;
- preflight ve iş geçişi gereksinimi.

Bunlar yalnız kanıt ve ayrı yetki önerisidir. Dış CTO oturumlarının ve Cloud yürütmenin otomatik tetiklenmesi doğrulanmış sayılmaz.

**Sprint kapanış koşulu:** Bu sprint bitmeden en az ilk bağımsız uygulanabilir dilim için şunlardan biri oluşur:
- plan, issue, bağımsız plan kabulü ve READY;
- ya da adı konmuş bir engel.

Ürün tarafında bu dilim DUR-T1a'dır.

## 4. Deterministik durum kuralı

| Durum | Koşul |
|---|---|
| TASLAK | Issue, risk sınıfı ve plan PR'ı var |
| READY | Plan bağımsız yoldan `main`'de; onay bağı yazılı (plan blob, bağımsız birleşme, taban = güncel `origin/main`, kapsam); ortam ve yürütme yetkisi geçerli; kapasitede yer var; sahiplik ayrık; #6'da "Y-030 dur" kaydı yok |
| READY_NEEDS_TRIGGER | READY, ama yürütme insan tetiği istiyor. Codex Cloud her zaman bu durumdadır. Claude Code ise kurucunun o turdaki iletisi ya da geçerli bir Y-020 penceresi yoksa. Bu durumda "başladı" yazılmaz |
| ACTIVE | Yetkili tek yazan çalışıyor. Kayıt yeri: platformda #6 ve issue'daki Sahiplik tablosu; ürün tarafında dal ve oturum kaydı |
| REVIEW | Teslim PR'ı açık (taslak ya da değil), rapor "bitti", uç SHA sabit |
| DONE | Aynı SHA'da bağımsız kabul, yetkili birleşme ve işin kapanışı; yazanın boşaldığı fiilen teyit edilmiş |
| BLOCKED | Kapalı kapının adı, sahibi ve hangi koşulla açılacağı yazılı |

**Geçişler:**
- DONE olan iş, sıradaki işin hazırlanmasını tetikler. Bunun otomatik başlatma anlamı yoktur.
- **Taban tazeleme:**
  - Yeni tabanda şunlar yeniden doğrulanır: izinli yollar (`git diff --quiet <eski> <yeni> -- <kapsam>`), plan blob ve bağımsız birleşmesi, ilgili kod bağımlılıkları, ortak kilitler ve etkilenen sözleşmeler, yetki ve dur kayıtları, ortam ve kapasite.
  - Hepsi aynıysa yalnız taban satırı güncellenir.
  - Dayanaklardan biri değiştiyse yeni hazır denetimi yapılır.
  - Plan, kapsam ya da kabul ölçütü değiştiyse yeniden plan kabulü gerekir.
- **Worktree temizliği:** ayrı ve güvenli bir kapanış adımıdır. Önce yerel değişiklik ve çalışan süreç denetlenir. Kirli ya da aktif bir worktree silinmez. Temizlik DONE'ı yapay olarak bekletmez.
- **Kurucuya giden:** yalnız tetik, gözetim penceresi ve kritik karar.
- **Mock:** üretim sözleşmesinin, gerçek kanıtın ya da P0 kabulünün yerine geçmez.

## 5. Operasyon olayları

Bir hatanın belgeye yazılması kapanış sayılmaz. Olay ancak tekrar testi kanıtlanınca kapanır.

| # | Olay ve kaynağı | Önleyici kontrol | Tekrar testi | Mevcut backlog bağı | Sahip |
|---|---|---|---|---|---|
| O1 | B3 oturumu otomatik devir turunda başlamadı; kurucu kartla başlattı (1 Aralık, bu oturum). Zorunlu tetik (Y-011) ile önlenebilir gecikme ayrı sayılır | Devir brief'i hazır işi READY_NEEDS_TRIGGER diye işaretler; tetik kartı kurucunun turunda hazırlanır | Sonraki devirde kartın kurucunun ilk turunda hazır olması | DC-1; E1 | Claude CTO |
| O2 | Bağlam dolması, devir derinliği 5 (1 Aralık) | Tek anlık görüntü (#196) ve brief doğrulama listesi | Devirden sonraki ilk turda olguların komutla doğrulanması | C4 şirket hafızası; F0-6 kurtarma | Claude CTO |
| O3 | Çift oturum (#155 yorum 7289902346) | Başlatmadan önce bağlı oturum ve yazan kaydına bakılır | Her başlatmada kayıt | F0-6 lease/fencing. Bu köprünün içindeki bir gelecek kontroldür; bugünkü dış CTO oturumlarının otomatik çitlendiğinin kanıtı değildir | Claude CTO (süreç), Codex CTO (platform) |
| O4 | Onay bağı tabanı her birleşmeden sonra elle yeniden yazıldı (B3: `0f3a657` → `f0477ca`) | §4 taban tazeleme kuralı | Sonraki READY geçişi | A56: incelenen SHA'nın birleşmeye bağlanması | İki CTO |
| O5 | Worktree birikimi (devir notunda 9) | §4 güvenli kapanış adımı | Sprint sonu sayımı | E1: iş başına temiz worktree | Claude CTO |
| O6 | Her Codex görevinde kurucu tetiği | Zorunlu tetik sayacı (§6) | Sprint sonu sayımı | Spec §6.2 otomatik başlatma (ayrı karar) | Codex CTO |
| O7 | NuGet audit önbelleği hatası AKIŞ-1, DOĞRULAMA-2 ve #197'de tekrarladı; #197'de bir önlenebilir kurucu müdahalesi | Yazılabilir süreç önbelleği ve temiz kilitli restore ön kontrolü; audit etkin kalır | Salt okunur varsayılan önbellek ve eski `NU1900/NU1905` tanılı çıktıyla senaryo | F0-3 / A58 | Codex CTO |

## 6. Ölçüm

Ayrı pano kurulmaz. Ölçüler #6, issue, PR ve rapor kayıtlarından çıkar.

**Kurucu müdahaleleri** ayrı sayaçlarla tutulur:
- **Zorunlu tetik, gözetim ve karar:** kurucunun bizzat yaptığı birleştirme, Codex görevi, gözetim penceresi, kritik karar. Y-008 ile denetçinin yaptığı birleştirme kurucunun bizzat birleştirmesi sayılmaz.
- **Önlenebilir relay:** taşıma, yeniden onay, tekrar soru, önlenebilir devam talimatı.
- **Kurucu zamanı:** ortalama ≤15 dk/gün ölçütü iki sayacı da kapsar. GitHub zaman damgası, kurucunun fiilen harcadığı dakikayı tek başına kanıtlamaz. Kayıt yoksa "ölçülmedi" yazılır.

**İlk kabul:**
- Payda: teslim edilmiş ve sonuçlanmış işler.
- Pay: ilk teslimde, düzeltme turu olmadan bütün zorunlu kapılardan geçenler.
- Geri çekilen ya da başarısız işler nedenleriyle ayrıca yazılır.

Ayrıca izlenir: inceleme bekleme süresi, yazan boşta iken hazır iş yokluğu, eski SHA yüzünden boşa giden koşu, yeniden iş, dur ve çatışma, mock ile gerçek kanıt ayrımı. Ölçülmeyen değer "ölçülmedi" yazılır, sıfır sayılmaz.

## 7. Otomatik olmayan adımlar

| Adım | Kim |
|---|---|
| F0-2b ortam seçimi, kurulum, canlı ölçüm, harcama | Kurucu |
| Her Codex Cloud görevinin tetiği (Y-027) | Kurucu |
| Yeni Y-020 gözetim penceresi | Kurucu |
| Drift APK'nın cihaza kurulumu, cihazda geri yükleme | Kurucu |
| Gerçek müşteri kanıtı ve ticari GO | Kurucu |
| E1, otomatik tetik ve CI yetkisi | Kurucu (yönetim PR'ı) |
| Gözetimsiz pilot kararı ve AUTONOMY-READY nihai kabulü | Denetçi ACCEPT'i ve kurucu |

İhtilaf denetçiye, kurucuya tek karar kartıyla gider. Yeni tartışma zinciri açılmaz.
