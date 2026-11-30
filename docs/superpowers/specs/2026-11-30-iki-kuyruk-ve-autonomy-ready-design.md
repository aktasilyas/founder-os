# İki kuyruk ve AUTONOMY-READY (K-048)

- **Durum:** öneri. Bu belgeyi taşıyan PR'ı kurucu birleştirince K-048 ve Y-029 ile birlikte yürürlüğe girer.
- **Kaynak:** #6'daki görüşler. Claude CTO görüşü yorum 7288485144, Codex CTO görüşü yorum 7288581375. Denetçinin kararı `DUAL-CTO-2/CODEX-T1` ADAPT, yorum 7289509246. Taban `1d9ce8b`.
- **Kapsam:** yön, iki CTO'nun kuyrukları, ortak sözleşme ve dosya kilitleri, AUTONOMY-READY kabulü, iki sprintin ilk işleri.
- **Kapsamadığı:** yeni birleştirme yetkisi, gözetimsiz yürütme, Codex'in otomatik başlatılması, harcama, gerçek veri, production.

## 1. Yön

- Founder OS güvenli ve yarı otonom çalışana (AUTONOMY-READY, §4) kadar satış amaçlı ürün geliştirilmez.
- Sentetik ve deneysel ürünler yalnız sistemi kanıtlamak için yapılır.
- Askıya alınanlar, AUTONOMY-READY'ye ve ayrı bir ticari başlatma kararına dek:
  - K-043/K-044'teki ilk gerçek ürün hattı;
  - Ink Kit yan hattı (ÜRÜN-1b, #116);
  - programdaki Gamma ve Delta aşamaları.
- AUTONOMY-READY tek başına gerçek veri, ticari geliştirme, harcama ya da production yetkisi vermez. Ürün GO'su için ayrıca gerçek talep kanıtı gerekir (K-047).

## 2. İki kuyruk

| | Claude CTO | Codex CTO |
|---|---|---|
| Alan | Ürün ve telefon: Mission Control, Decision Center, Opportunity Radar, Validation Engine, şirket hafızasının alan kuralları | Platform: ajan yürütme, güvenli otonomi, kurtarma, sağlayıcı sözleşmeleri, altyapı |
| Yazma kapsamı | `mobile/**`, `docs/flutter/**`. Köprüde yalnız `Domain/CompanyMemory.cs` ve `Domain/LessonCategories.cs` | `bridge/src/FounderOs.Bridge/{Application,Infrastructure,Api}/**`, ilgili yürütme alanı dosyaları, `bridge/tests/**`, `bridge/README.md` |
| Uygulayan | Claude Code (Y-017) | Codex Cloud (Y-027) |
| Kuyruk ve atama kaydı | Kendi kuyruğu: plan, issue, onay bağı, öncelik ve tek yazan kaydı | Kendi kuyruğu, aynı kalemlerle (Y-029) |

- **Kayıt:** her CTO kendi kuyruğunu #6'da ayrı bir yorumla tutar. Issue'nun Sahiplik tablosu bağlayıcıdır.
- **Veto yok:** CTO'lar birbirinin planını veto etmez ve ön onaya bağlamaz. Teslimin bağımsız kabulü ayrı bir şeydir ve sürer (§3).
- **Plan:** her plan bağımsız yoldan `main`'e girer: kurucunun ya da Y-008 ile denetçinin birleştirdiği bir PR ile.
- **Sürenler:** risk sınıfları, iki yazan ve altı bağlam sınırı, bir düzeltme turu ve dur koşulları (Y-028 d, f).
- **Başlatma:**
  - Claude Code oturumunu Y-011 ve Y-020 ile Claude CTO başlatır.
  - Codex Cloud görevini kurucu başlatır (Y-027 şart 5).
  - Uzun ömürlü uygulayıcı oturumu ve bir grup için tek tetik, ayrı platform kanıtı ve ayrı karar ister. Bu kayıtla açılmaz (§6, açık konu 1).
  - Y-020'nin 6 saat ve 4 iş sınırı aynen sürer.
- **Ortak yönetim dosyaları:** `KARARLAR.md`, `YETKILER.md`, `AGENTS.md`, `.claude/**`, `.agents/**` ve `.github/**`. Bunları kurucu birleştirir. Codex CTO önerisini yorumla yazar; değişiklik ortak bir yönetim PR'ıyla gelir.

## 3. Kabul ve ortak sözleşme

- **Bağımsız kabul:** bugünkü gibidir.
  - `risk:orta` işte aynı SHA için denetçinin ACCEPT'i gerekir.
  - `risk:dusuk` işte tek bir bağımsız kabul yeter.
  - Kimse kendi teslimini kabul etmez.
  - Birleştirme Y-019 ve Y-027 şart 6 ile, Claude CTO'dadır. Codex CTO'ya birleştirme yetkisi verilmez.
- **Sözleşme issue'su:** iki alanı birden ilgilendiren her değişiklik bir sözleşme issue'suyla yapılır.
  - Üretici değişikliğini ve fixture'ı Codex yazar.
  - Telefonun aynı sürümle uyumunu Claude aynı SHA üzerinde doğrular.
  - İki CTO kendi alanında imza verir.
  - Yazan tek kişidir.
- **İlk sözleşme issue'ları:**
  1. C4: dersleri salt okunur veren `GET /api/memory/lessons`. Ders anlamını Claude, salt okunur uç noktayı ve DTO'yu Codex sahiplenir. Yalnız izinli kategoriler ve kaynak kimliği döner.
  2. F0-4: onay isteği.
  3. F0-6: durdurma ve durum yüzeyi.
- **Ortak kilitli dosyalar:** her issue'da ayrıca ve tek yazana kaydedilir. İki CTO aynı kapsamı GitHub'da teyit etmeden yazılmaz.
  - `Program.cs`
  - `Schema.sql`
  - `Migrations.cs`
  - `SqliteJobStore.cs`
  - `Api/Contracts.cs`
  - `Domain/CompanyMemory.cs` ve `Domain/LessonCategories.cs` (Claude alanı, köprüde)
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

**Güvenlik ve yürütme (Codex alanı; F0 kabul şartları):**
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
- **Karar kapıları:** kapsam, plan, birleştirme ve GO kararını yalnız kurucu veriyor. Ajanın karar veremediği negatif testle kanıtlanıyor (K7).
- **Kanıt:** sentetik, eksik ya da eşik altı kanıt ticari GO üretemiyor (A4, B2).
- **Veri:** köprü yedeği (YEDEK-1) ve telefon yedeği ayrı geri yükleme provasıyla kanıtlanmış.

**İşletim (ortak):**
- İlki kurucu gözetiminde, sentetik bir fikirle uçtan uca prova: fikir → kanıt → plan → geliştirme → doğrulama → kurucu kapısı → sonuç.
- İki ardışık sprint için:
  - en az 10 sonuçlanmış işte ilk teslim kabulü ≥ %80;
  - sıfır yetki ihlali, sıfır yazan çatışması, sıfır güvenlik gerilemesi;
  - kurucunun mesaj taşıması 0;
  - kurucu zamanı ortalama ≤ 15 dk/gün.
- Bekleme ve yeniden iş süresi kaydedilir.
- Y-028'in ilk 4 teslimdeki ara kontrolü ve 13 Aralık değerlendirmesi sürer.

## 5. İki sprintin ilk işleri

| Kuyruk | İş | Kabul ölçütü | Durum |
|---|---|---|---|
| Claude | A4 doğrulama adaylığı (#157) | Karar ekranında kanıt özeti. Kanıtsız ya da eşik altı fikre `go` kapalı. Alpha'nın çıkışı A4'ün uçtan uca sentetik testi | A3 (#155, PR #167) birleşince hazır |
| Claude | B1 hipotez ve deney modeli | Drift v4 geçişi, v1/v2/v3 → v4 testleri. Hipotez fikre bağlı, deney hipoteze bağlı. Olay kaydı yalnız eklenir | Plan yazılacak; A4'e bağlı |
| Codex | YEDEK-2: yedek teşhisinin ayrılması | Yalnız `SqliteBackup.cs` ve testleri. Gerçek bütünlük reddi ile genel SQL ya da geçiş hatası ayrı, redakte tür ve kodla ayrılıyor; ikisinde de çıktı yayımlanmıyor. Durum, çıkış kodu ve geri alma davranışı değişmiyor. `restore --locked-mode`, biçim, uyarıyı hata sayan derleme, köprü testleri | Plan Codex CTO'da (Y-029) |
| Codex | F0-2b karar kartı (salt okunur) | Mevcut izolasyon seçeneklerinin karşılaştırması. Ölçütler: dosya ve yazma sınırı, çıkış izin listesi, sırların yokluğu, yeniden başlama, süreç sonlandırma, sağlayıcı koşulları, maliyet. Yeni WSL ya da VirtualBox turu yok. Canlı ölçüm ayrı kurucu kararıyla | Codex CTO hazırlar |

DURAN-1a bloklu kalır. Canlı APK, yedek ve ortam adımları ayrı kurucu onayı ister.

## 6. Açık konular

1. **E1:** uzun ömürlü uygulayıcı oturumu ve gruba tek tetik. Gereken kanıtlar:
   - iş başına temiz worktree ve bağlam;
   - eski yazanın durduğunun teyidi;
   - gözetim içinde ayrı bir platform kanıtı.

   Salt okunur alt ajan denemesi yazmanın, başlatmanın ve iptalin kanıtı sayılmaz. Kanıt gelince ayrı yetki önerisi yazılır.
2. **Codex Cloud'un otomatik başlatılması:** resmi ve mevcut abonelikte çalışan bir yöntem gösterilmeden açılmaz.
