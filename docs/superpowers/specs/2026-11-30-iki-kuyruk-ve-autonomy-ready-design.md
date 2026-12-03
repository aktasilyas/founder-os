# İki kuyruk ve AUTONOMY-READY (K-048)

> **Yetki kaynağı değildir; `docs/yonetim/ISLETIM.md` geçerlidir.** Bu dosya GP-08 kesiminden (#286) önceki kayıttır ve tarih olarak durur; değiştirilmez.

- **Durum:** öneri. Yürürlük, bu belgeyi taşıyan PR'ın kurucu tarafından birleştirilmesine bağlıdır. Geçerli olup olmadığı `origin/main`'deki `KARARLAR.md` (K-048) ve `YETKILER.md` (Y-029) satırlarından okunur.
- **Kaynak:** #6 ve PR #168'deki kayıtlar.
  - Görüşler: Claude CTO 7288485144, Codex CTO 7288581375.
  - Denetçinin `DUAL-CTO-2/CODEX-T1` ADAPT kararı: #6 yorum 7289509246.
  - R1 düzeltmesinin dayanağı: Codex CTO CHALLENGE (PR #168 yorum 7289854303) ve denetçinin `K-048/YONETIM` T1 CHALLENGE'ı (yorum 7290472560).
- **Kapsam:** yön, iki CTO'nun kuyrukları ve rol adları, ortak sözleşme ve dosya kilitleri, AUTONOMY-READY kabulü, iki sprintin ilk işleri.
- **Kapsamadığı:** yeni birleştirme yetkisi, gözetimsiz yürütme, Codex'in otomatik başlatılması, harcama, gerçek veri, production.

## 1. Yön

- AUTONOMY-READY (§4) kabul edilene kadar **satış ve yayın amaçlı** ürün geliştirilmez.
- Askıya alınanlar, AUTONOMY-READY'ye ve ayrı bir ticari başlatma kararına dek:
  - K-043/K-044'teki ilk gerçek ürün hattı;
  - Ink Kit yan hattı (ÜRÜN-1b, #116);
  - programdaki Gamma ve Delta aşamaları;
  - yol haritasındaki F5 (ilk ürün ve yayın) ve ilk gelir.
- **Askıda olmayanlar:**
  - sentetik ve deneysel ürünlerle sistem kanıtı;
  - yarı otonomi çalışması (F0 kapıları, F7'nin otonomi hazırlığı);
  - Founder OS'un kendi ürün yüzeyi (Alpha, Beta, Mission Control, şirket hafızası).
- AUTONOMY-READY tek başına gerçek veri, ticari geliştirme, harcama ya da production yetkisi vermez. Ticari GO için ayrıca gerçek talep kanıtı gerekir (K-047).

## 2. İki kuyruk ve rol adları

| | Claude CTO | Codex CTO |
|---|---|---|
| Alan | Ürün ve telefon: Mission Control, Decision Center, Opportunity Radar, Validation Engine, şirket hafızasının alan kuralları | Platform: ajan yürütme, güvenli otonomi, kurtarma, sağlayıcı sözleşmeleri, altyapı |
| Yazma kapsamı (bağlayıcı, tek liste) | `mobile/**`, `docs/flutter/**`; köprüde yalnız `bridge/src/FounderOs.Bridge/Domain/CompanyMemory.cs` ve `Domain/LessonCategories.cs` | `bridge/src/FounderOs.Bridge/{Application,Infrastructure,Api}/**`, `bridge/src/FounderOs.Bridge/Program.cs` (kilitli), `bridge/src/FounderOs.Bridge/Domain/**` (Claude'un iki dosyası hariç), `bridge/tests/**`, `bridge/README.md` |
| Belge yolları (her iki hat, yalnız kendi işi için) | `docs/superpowers/plans/<tarih>-<iş>.md`, `docs/superpowers/reports/<plan>-rapor.md` | aynı |
| Uygulayan | Claude Code (Y-017) | Codex Cloud (Y-027) |
| Kuyruk ve atama kaydı | Kendi kuyruğu: plan, issue, onay bağı, öncelik, tek yazan kaydı | Kendi kuyruğu, aynı kalemlerle (Y-029) |

- **Yazma kapsamı:** yalnız bu tablodaki liste geçerlidir. Y-017 ve Y-027'nin sınıf dışı saydığı yollar (yönetim dosyaları, `bridge/AGENTS.md`, `bridge/roles/**`, `.claude/**`, `.agents/**`, `.github/**`) her iki kuyruğun da dışındadır. **Tek norm:** issue kapsamı, kilit ve iki CTO teyidi bu listeyi daraltır, genişletmez. Listede olmayan bir yol ayrı ve açık kurucu yetkisi ister. Claude'un iki Domain dosyasını yalnız Claude hattı yazar; Codex hattı ayrı yetki olmadan yazamaz. Güvenlik ve yönetim değişiklikleri her durumda hariçtir.
- **Rol adları (yetki kayıtlarında):**
  - "Mimar (CTO)" diye geçen satırlar Claude CTO'dur: Y-005, Y-011, Y-018, Y-019, Y-020.
  - Codex CTO'nun yetkisi yalnız Y-028 (a) ve Y-029'dur; pilot süresince Y-030 ve yürürlükteki Y-031 teslim yetkileri (K-049, K-050).
  - "Uygulayan (Codex)" Codex Cloud görevidir (Y-027). "Uygulayan (Claude Code)" Y-017'dir.
  - Birleştirme yetkisi YETKILER.md'de, yürürlükteki Y-031 dahil, tanımlıdır.
- **Kayıt:** her CTO kendi kuyruğunu #6'da ayrı bir yorumla tutar; issue'nun Sahiplik tablosu bağlayıcıdır.
- **Veto yok:** CTO'lar birbirinin planını veto etmez ve ön onaya bağlamaz. Teslimin bağımsız kabulü ayrı bir şeydir ve sürer (§3).
- **Plan:** hazırlık ön koşulsuzdur: issue `durum:taslak` ve risk sınıfıyla açılır, plan taslağı PR ile önerilir (Codex kuyruğunda Y-029 hazırlık maddeleri). `durum:onayli`'ya geçiş ayrıdır: plan bağımsız yoldan `main`'e girmiş (kurucunun, Y-008 ile denetçinin ya da Y-030 (b) ile öteki CTO'nun birleştirdiği PR), onay bağı tutuyor, Y-027 (1–3), gerekiyorsa kilit teyidi ve kapasite denetimi geçmiş olmalı.
- **Sürenler:** risk sınıfları, iki yazan ve altı bağlam sınırı, bir düzeltme turu, dur koşulları (Y-028 d, f).
- **Başlatma:**
  - Claude Code oturumunu Y-011 ile Claude CTO başlatır.
  - Y-020'nin 6 saat ve 4 iş sınırı yalnız bugünkü gözetimli Claude Code grubuna uygulanır.
  - Codex Cloud görevini kurucu başlatır (Y-027 şart 5). Codex için grup ve tek tetik ayrı kanıt ve karar ister (§6).
- **Ortak yönetim dosyaları:** `KARARLAR.md`, `YETKILER.md`, `AGENTS.md`, `.claude/**`, `.agents/**`, `.github/**`. Bunları kurucu birleştirir. Codex CTO önerisini yorumla yazar; değişiklik ortak bir yönetim PR'ıyla gelir.

## 3. Kabul, ortak sözleşme ve kilitler

- **Bağımsız kabul:** yürürlükteki Y-031/K-050 kapsamında sahip CTO, yazmadığı uygulayıcı teslimini aynı HEAD'de ayrı yetkili koşu veya Y-031'deki kanıtla doğrular ve kapatır. Rutin teslimde karşı CTO ve denetçi zorunlu değildir. Kritik sınıf içi işte denetçi ACCEPT'i ve bağımsız koşu sürer; .NET için Claude'un şahsen koşması gerekmez. Ortak sözleşme ve gerçek tüketici uyumu ayrı kapıdır. Kendi yazdığı PR'ı kimse kabul etmez/birleştirmez. Y-031 durduğunda veya bittiğinde Y-008/Y-019/Y-027/Y-030 geçerli hükümlerine dönülür.
- **İnceleme paketleri:** denetçiye ve öteki CTO'ya giden talepler mümkün olduğunca tek pakette toplanır: aynı tur, birden çok PR, her biri kendi SHA'sıyla. Toplama, aynı SHA denetimini kaldırmaz.
- **Sözleşme issue'su:** iki alanı birden ilgilendiren her değişiklik bir sözleşme issue'suyla yapılır.
  - Üretici değişikliğini ve fixture'ı Codex yazar.
  - Telefonun aynı sürümle uyumunu Claude aynı SHA üzerinde doğrular.
  - İki CTO kendi alanında imza verir. Yazan tek kişidir.
- **İlk sözleşme issue'ları:**
  1. C4: dersleri salt okunur veren `GET /api/memory/lessons`. Ders anlamını Claude, salt okunur uç noktayı ve DTO'yu Codex sahiplenir. Yalnız izinli kategoriler ve kaynak kimliği döner.
  2. F0-4: onay isteği.
  3. F0-6: durdurma ve durum yüzeyi.
- **Ortak kilitli yollar:**
  - Dosyalar:
    - `bridge/src/FounderOs.Bridge/Program.cs`
    - `Schema.sql`
    - `Migrations.cs`
    - `SqliteJobStore.cs`
    - `Api/Contracts.cs`
    - Claude alanındaki `Domain/CompanyMemory.cs` ve `Domain/LessonCategories.cs`
  - İki alanın birlikte kullandığı test ve fixture yolları: sözleşme fixture'ları ve ortak test yardımcıları.
- **Kilit kuralı:**
  - Kilit yalnız koordinasyondur, kendi başına yazma izni vermez.
  - Kilitli bir yolu yalnız, o yol kendi hattının §2 listesinde olan ve issue'sunda yazma kapsamına açıkça alınmış iş yazar. O iş için iki CTO aynı kapsamı GitHub'da teyit eder ve tek yazan kaydedilir. Teyit yazımı planlar, yetki vermez.
  - Claude'un iki Domain dosyası Claude hattındadır; Codex işi bunlara yazmaz (§2 tek norm). Ortak test ve fixture kilidi de ayrı yetki değildir: Claude hattı Y-017, Codex hattı Y-027 kapsamında kalır.
- **Yazan yeri:** dur komutu ya da süre dolması yeri kendiliğinden boşaltmaz. Eski yazanın durduğu doğrulanır.
- **Paralellik:** fake ile yürür. Sır, gerçek veri, ücretli API, production ve gözetimsiz yerel işlem yoktur.

## 4. AUTONOMY-READY

**Sıra:**
1. Bütün P0'lar kapalı (N1, B2, B4 ve A54 dahil) ve gözetimli sentetik prova geçti; ardından bağımsız denetim.
2. Kurucunun ayrı ve sınırlı kararıyla gözetimsiz sentetik pilot.
3. Bu pilotun gerçek işletim kanıtı.
4. AUTONOMY-READY nihai kabulü: denetçinin ACCEPT'i ve kurucu kararı.
5. Ayrı ticari başlatma kararı.

Gözetimli prova tek başına yetmez. Her kanıt çalıştırma ortamına ve commit SHA'sına bağlanır. Ölçülemeyen alan "ölçülmedi" yazılır, sıfır sayılmaz.

**Güvenlik ve yürütme (Codex alanı):**
- **Bağlayıcı şart:** F0 kabul şartlarının **tamamı**, yani `docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md` §6 (F0-1…F0-6 ve P0 kabul testleri). Aşağıdaki liste bu şartların yerine geçmez, yalnız özettir.
- **F0-1/2:** F0-1 regresyonu korunmuş. Temiz ortamda düşük yetkili ajan kurucu profiline, kimliklere, köprü veritabanına ve korunan dosyalara erişemiyor. İzin dışı ağ çıkışı yok. Yeniden başlatma ve süreç ağacının temizlenmesi ölçülmüş. F0-2b bugün BLOCKED; en büyük risk budur.
- **F0-3/5:** kilitli paket kaynağı, bağımlılık ve sır taraması, test tabanı, doğrulanmış derleme ve incelenen uç SHA aynı kanıt zincirinde. Şunlarla birleşme reddediliyor: silinmiş ya da zayıflatılmış test, bozuk test özeti, başarısız APK, sır, değişmiş uç. Kapılar elle onayla da atlanamıyor.
- **F0-4:**
  - Cihaz kimliği, iptal ve döndürme, telefon kaybından kurtarma provası.
  - Onay işleme, parametrelere, artefakt özetine ve süreye bağlı. Eski, tekrarlanan, değiştirilmiş ya da ajandan gelen onay reddediliyor.
- **F0-6:**
  - Çökmede ya da lease süresi dolunca iki geçerli çalışan oluşmuyor; eski çalışan durum yazamıyor. Tekrarlar yan etkiyi çoğaltmıyor.
  - Global ya da proje durdurma yeni koşuyu reddediyor ve süreç ağacını **≤ 5 sn** içinde kapatıyor.
  - Bütçe sınırları aşımda kapalı kalıyor. Ek ücret 0.

**Ürün ve kurucu kontrolü (Claude alanı):**
- **Durdurma:** telefondan durdurma ve duruşun telefonda teyidi ayrı ölçülür. Yalnız arayüz sinyali başarı sayılmaz; süreç ağacının kapandığını F0-6 ölçümü kanıtlar.
- **Görünürlük:** Mission Control gerçek durumu, son olayı, duruşu ve kullanımı gösteriyor.
- **Ürün karar kapıları:**
  - Ajan ekibinin ürettiği ürün işlerinde kapsam, plan onayı, yayın ve ticari GO kararını yalnız kurucu veriyor. Ajanın bunları veremediği negatif testle kanıtlanıyor (K7).
  - Bu kapılar uygulamanın içindedir. Bu deponun PR'larındaki birleştirme kuralı ayrıdır (Y-008, Y-019, Y-030 (b)).
- **Kanıt:** doğrulama adaylığı (A4) ile ticari GO ayrı tutulur. Sentetik, eksik ya da eşik altı kanıt ticari GO üretemiyor; bu B2'nin işidir.
- **Veri:** köprü yedeği (YEDEK-1) ve telefon yedeği ayrı geri yükleme provasıyla kanıtlanmış.

**İşletim (ortak):**
- İlki kurucu gözetiminde, sentetik bir fikirle uçtan uca prova: fikir → kanıt → plan → geliştirme → doğrulama → kurucu kapısı → sonuç.
- İki ardışık sprint için:
  - en az 10 sonuçlanmış işte ilk teslim kabulü ≥ %80;
  - sıfır yetki ihlali, sıfır yazan çatışması, sıfır güvenlik gerilemesi;
  - kurucunun mesaj taşıması 0;
  - kurucu zamanı ortalama ≤ 15 dk/gün.
- Bekleme ve yeniden iş süresi kaydedilir. Pilot sapmaları (örnek: çift oturum, #155 yorum 7289902346) olay olarak sayılır; sıfır varsayılmaz.
- Y-028'in ilk 4 teslimdeki ara kontrolü ve 13 Aralık değerlendirmesi sürer.

## 5. İki sprintin ilk işleri

Bu PR'ın birleşmesini beklerken A4 ve mevcut sınıf içi işler kendi geçerli izinleriyle sürer. Hazır bir planı Claude CTO mevcut yetkiyle kayda alabilir.

| Kuyruk | İş | Kabul ölçütü | Durum |
|---|---|---|---|
| Claude | A4 doğrulama adaylığı (#157) | `main`'deki onaylı A4 planı geçerlidir: go, en az bir destekleyen kanıtla ya da yazılı gerekçeyle aşılan `KANIT` kuralıyla verilir ve yalnız doğrulama adaylığıdır, ticari GO değildir. Alpha'nın çıkışı A4'ün uçtan uca sentetik testidir | A3 (#155, PR #167) birleşince hazır |
| Claude | B1 hipotez ve deney modeli | Drift v4 geçişi, v1/v2/v3 → v4 testleri. Hipotez fikre bağlı, deney hipoteze bağlı. Olay kaydı yalnız eklenir | Plan yazılacak; A4'e bağlı |
| Codex | YEDEK-2: yedek teşhisinin ayrılması | Yalnız `SqliteBackup.cs` ve testleri. Gerçek bütünlük reddi ile genel SQL ya da geçiş hatası ayrı, redakte tür ve kodla ayrılıyor; ikisinde de çıktı yayımlanmıyor. Durum, çıkış kodu ve geri alma davranışı değişmiyor. `restore --locked-mode`, biçim, uyarıyı hata sayan derleme, köprü testleri | Plan taslağı Codex CTO'da |
| Codex | F0-2b ve A54 karar kartı (salt okunur) | Aynı sprintte paralel yürüyen kritik yol. Mevcut izolasyon seçeneklerinin karşılaştırması; ölçütler: dosya ve yazma sınırı, çıkış izin listesi, sırların yokluğu, yeniden başlama, süreç sonlandırma, sağlayıcı koşulları, maliyet. A54 için mevcut ad ve kapsam envanteri kullanılır. Yeni WSL ya da VirtualBox turu yok. Canlı ölçüm ayrı kurucu kararıyla | Codex CTO hazırlar |

DURAN-1a bloklu kalır. Canlı APK, yedek ve ortam adımları ayrı kurucu onayı ister.

## 6. Açık konular

1. **E1:** uzun ömürlü uygulayıcı oturumu ve gruba tek tetik. Gereken kanıtlar:
   - iş başına temiz worktree ve bağlam;
   - eski yazanın durduğunun teyidi;
   - gözetim içinde ayrı bir platform kanıtı.

   Salt okunur alt ajan denemesi yazmanın, başlatmanın ve iptalin kanıtı sayılmaz. Kanıt gelince ayrı yetki önerisi yazılır.
2. **Codex Cloud'un otomatik başlatılması ve Codex grubu:** resmi ve mevcut abonelikte çalışan bir yöntem gösterilmeden ve ayrı karar alınmadan açılmaz.
