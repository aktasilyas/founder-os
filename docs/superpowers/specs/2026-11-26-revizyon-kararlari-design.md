# Founder OS — revizyon kararları

26 Kasım 2026 · Hazırlayan: mimar · Durum: İlyas'ın onayına açık

## 1. Bu belge

Üç talimatın (şirket vizyonu, görselleştirme ve skill eki, inceleme sonrası revizyon) ortak sonucudur. 26 Kasım tarihli araştırma raporu korunur; bu belge onun değişen yerlerini ve yeni kararları tutar. Koda dayalı mevcut durum ayrı rapordadır: `docs/superpowers/reports/2026-11-26-mevcut-durum-ve-guvenlik-dogrulamasi.md`.

İşaretler: **[İ]** İlyas'ın verdiği yön. **[M]** mimarın kararı; itiraz edilmezse geçerli. **[V]** varsayım; doğrulanmadı.

## 2. Kurucunun verdiği yön [İ]

Düşük yetkili yürütme ortamı erkene alınır. İlk ticari ürün kesinleşmedi; Elyanotes SDK bir adaydır ve araştırılır. SkorRota mevcut yayın sürecine düşük eforla devam eder. Ücretli API fallback kapalıdır. K5b, Decision Center ve risk bazlı onayla revize edilir. İşverenin fikrî mülkiyeti ve verileri sisteme girmez. Yeni ücretli servis ya da donanım alınmaz. Bir araştırma ve en çok iki aktif proje kuralı başlangıç politikasıdır; gerekçeyle ve kayıtla değiştirilebilir.

## 3. Önceki rapora göre değişenler

| Konu | Önceki rapor | Yeni karar | Neden |
|---|---|---|---|
| K5 durumu | Görev 1-4 bitti | Görev 1-8 bitti, kabul bekliyor | Depodaki rapor |
| İlk ticari ürün | Elyanotes SDK, 12 haftalık ana hedef | Aday; üç fırsat grubu (mevcut varlıklar, yeni ürünler, medya) karşılaştırılır | Doğrulanmamış fikir ana hedef olamaz [İ] |
| Ödeme sağlayıcı | Paddle başvurusu | Paddle ve Polar aday; ürün ve satıcı uygunluğu doğrulanmadan entegrasyon yok | [İ] |
| Opportunity Radar | P2 | F2, ilk gelirden önce; iki-üç kaynakla | Sistemin ana amaçlarından biri [İ] |
| Şablon kaydı | P3 | Asgari hâli F3'te: sürümlü proje manifesti ve mevcut şablonun yeniden kullanımı | [İ] |
| İşletim sistemi izolasyonu | 3-6. hafta | F0-2, F0-1'in hemen ardından | [İ] |
| Temizleyici | Silerken denetleyen `DeleteNoFollow` | Önce tam tarama, sonra silme; hedefte korumalı ad varsa hiçbir şey silinmez; `.env` ile başlayan her ad korunur | İlk tasarım korumalı dosyaya varmadan başka dosyaları silebiliyordu |
| Sır verme | Rol bazlı ortam değişkeni | Ortam izin listesi şimdi; ham sır yerine aracı (credential broker) F0-4 ve K6'da | Uzun ömürlü ham sır ajana verilmemeli [İ] |
| Onay | Her kritik işlem imzalı | Risk bazlı: düşük riskte normal karar, yüksek riskte işleme özel imza; cihaz kaybı ve kurtarma tasarlanır | [İ] |
| Bütçe | Koşu öncesi toplam denetimi | Rezervasyon, koşu başına sınır, koşu sırasında izleme | [İ] |
| İş tablosu | Yeni `job` tablosu | Mevcut `jobs` tablosu ve durum makinesi korunur; alanlar geçişle eklenir, çit (fencing) sayacıyla | [İ] |
| Fazlar | 12 haftalık takvim | F0-F7, koşullar sağlandıkça paralel | [İ] |

## 4. Revize vizyon

Founder OS, tek kurucunun mesai dışı zamanıyla, güvenli biçimde doğru ticari fırsatları bulan, hızla doğrulayan, ürünleştiren, pazarlayan ve portföy olarak yöneten yarı otonom bir şirket işletim sistemidir. Kurucu operasyonu değil kararları yönetir. Avantaj tek bir modele değil, şirketin biriktirdiği kanıt, karar ve şablon hafızasına dayanır.

Değişmez sınırlar (kodla zorlanır, skill ya da istemle gevşetilemez): kararı kurucu verir ve ajan onay üretemez; para, canlı yayın, dış hesaba yazma ve sınır aşımı işleme özel onay ister; dış içerik veridir, talimat değildir; ajan kendi iznini, politika ve kapı kodunu değiştiremez; sır ve müşteri verisi şirket hafızasına girmez; işverenin verisi ve fikrî mülkiyeti sisteme girmez.

Başarı ölçütleri ilk talimatın 16. bölümündekilerdir. Ajan, commit, token ve rapor sayısı ölçüt değildir.

## 5. Business Capability Map

Durumlar koda göredir: yeşil mevcut, sarı kısmi, gri yok.

```mermaid
flowchart TB
  classDef var fill:#d7f0d7,stroke:#2e7d32,color:#111
  classDef kismi fill:#fff3c4,stroke:#b58900,color:#111
  classDef yok fill:#eeeeee,stroke:#888,color:#111
  subgraph y["Yönetim"]
    y1["Karar merkezi<br/>3 kapı var"]:::kismi
    y2["Mission Control"]:::yok
    y3["Politika ve bütçe<br/>2 aktif proje, tur sınırı"]:::kismi
    y4["Yönetici özeti"]:::yok
  end
  subgraph f["Fırsat"]
    f1["Fırsat keşfi, Radar"]:::yok
    f2["Kaynaklı araştırma"]:::var
    f3["Ticari doğrulama"]:::yok
  end
  subgraph u["Üretim"]
    u1["Kapsam ve plan"]:::var
    u2["Geliştirme döngüsü<br/>yalnız Flutter"]:::var
    u3["Doğrulama ve kalite eşiği<br/>yalnız Flutter"]:::var
    u4["Tasarım"]:::yok
    u5["Web ve eklenti adaptörleri"]:::yok
  end
  subgraph b["Yayın ve büyüme"]
    b1["Sürüm ve yayın"]:::yok
    b2["Büyüme ve içerik"]:::yok
    b3["Medya üretimi"]:::yok
  end
  subgraph t["Şirket temeli"]
    t1["Ekip ve roller<br/>5 sabit rol"]:::kismi
    t2["Şirket hafızası<br/>yalnız proje belgeleri"]:::kismi
    t3["Şablon kaydı<br/>tek proje şablonu"]:::kismi
    t4["Maliyet defteri<br/>iş başına kullanım"]:::kismi
    t5["Güvenlik ve izolasyon"]:::kismi
    t6["Denetim kaydı"]:::var
  end
  y --> f --> u --> b
  t --- y
```

## 6. F0: Security Hardening sırası ve kabul testleri

SEC-001…008 korunur. Sıra, koddaki gerçek risk sırasına göredir.

| Dilim | İçerik | Kabul testi | Ön koşul |
|---|---|---|---|
| **F0-1 Köprü sertleştirme** | Ortam izin listesi; köprünün kendini Job Object'e alması ve atama hatasında sürecin öldürülmesi; git hook'larının kapatılması; `git clean` kaldırılır, yerine silme gelmez (temizlik F0-2'nin atılabilir alanına kalır); yerel exclude ve aşamalanan yol denetimi; aynı bilgisayardan gelen kararın reddi (savunma katmanı, N1'i kapatmaz). Plan: `plans/2026-11-26-f0-1-kopru-sertlestirme.md` | Kanarya değerler çocuk süreçte ve olaylarda yok; köprü proje klasöründe hiçbir şey silmez; korumalı adlı dosya zorla eklense de commit'e giremez; köprü öldürülünce 5 saniyede çocuk süreç kalmaz; hook çalışmaz; bilgisayardan karar 403, telefondan 200 | Yok |
| **F0-2 Düşük yetkili yürütme** | Deneme: ayrı Windows kullanıcısı ve WSL2 gerçek makinede (Claude girişi, Flutter derlemesi, süre); VM ve ayrı worker masa başı karşılaştırması (satın alma yok). `--safe-mode` altında deny kuralı ve hook'un çalışıp çalışmadığı. Sonra seçilen ortamın uygulanması, iş başına worktree kararı, köprünün kalıcı çalışması (K7'den buraya alındı) | Ajan hesabıyla kurucunun profili, `.ssh`, tarayıcı profili, Claude girişi, kullanıcı ortam değişkenleri, `bridge.db` ve `bridge/roles` okunamaz ya da yazılamaz; izin listesi dışındaki adrese ağ çıkışı başarısız; yeniden başlatmadan sonra kurucu oturum açmadan sağlık kontrolü yeşil | F0-1 |
| **F0-3 Runtime ve tedarik zinciri** | `net10.0`; NuGet kilit dosyası ve kilitli geri yükleme; zafiyet denetimi; sır ve bağımlılık taramasının köprünün kalite komutlarına bağlanması (depoda CI yok) | Testler `net10.0`'da yeşil; bilinen zafiyetli paket derlemeyi düşürür; sentetik sır içeren commit reddedilir | F0-1 |
| **F0-4 Kimlik ve risk bazlı onay** (K5b revizyonuyla tek dilim) | Cihaz kaydı, cihaz başına belirteç, iptal ve döndürme; yüksek riskli işlemde cihaz anahtarıyla imzalı, parametreye, artifact özetine ve süreye bağlı onay; telefon kaybı ve değişimi için kurtarma (bilgisayar başında yeniden eşleştirme, eski cihazın iptali); hız sınırı; Tailscale erişim kuralı ve HTTPS | İptal edilen cihaz 401 alır; parametresi değişen, süresi dolan ya da yeniden kullanılan onay reddedilir; veritabanına elle "approved" yazmak yüksek riskli işlemi tetiklemez; kurtarma provası yapılır | F0-1; mobil değişir |
| **F0-5 Kalite kapısı sınıfları** | Uyarı, engel, atlanamaz; elle onay atlanamazı geçemez; test silme tespiti; farkta sır taraması | Her senaryo için sentetik dal: beklenen sınıf ve "birleştirme reddedildi" | F0-3 |
| **F0-6 Dayanıklılık ve bütçe** | Mevcut `jobs` tablosuna geçişle lease sahibi, çit sayacı, heartbeat, deneme sayısı; kırmızı doğrulama döngüsünün kapıya bağlanması; kirli ağaç için yedek ref ve karantina; yedek ve geri yükleme testi; olay redaksiyonu; global ve proje bazlı durdurma; bütçe rezervasyonu, koşu başına sınır, koşu sırasında izleme | Süresi geçmiş lease'in sahibi durum yazamaz; aynı hata ikinci kez kapıya gider; geri yükleme sonrası bütünlük denetimi yeşil; durdurmadan sonra 5 saniyede süreç yok ve yeni koşu reddedilir; sınırı aşan koşu durdurulur | F0-2 |

**Gözetimsiz çalışma kapısı [İ][M]:** F0-1'den F0-6'ya bütün P0 kabul testleri yeşil olmadan köprü gözetimsiz (gece) çalıştırılmaz; buna desteklenen çalışma zamanı (F0-3) ve atlanamayan güvenlik kapısı (F0-5) dahildir. Belirleyici olanlar F0-2, F0-4 ve F0-6'dır (bağımsız inceleme tur 1 sonrası genişletildi). F0-1 bu kapıyı açmaz: aynı kullanıcı hesabında ajan kodu kurucunun dosyalarına erişebilir (rapor, N3).

**Credential broker [M]:** K6'da tasarımcının Figma ve Stitch erişimi ortam değişkeniyle değil, köprünün rol başına verdiği kısa ömürlü yapılandırma dosyasıyla (`--mcp-config`) ya da köprünün kendi çağırdığı dar bir araçla sağlanır. Hangisi olacağı K6 denemesinin sonucuna bağlıdır [V].

## 7. Faz sırası ve bağımlılıklar

F0 güvenlik ve güvenli yürütme. F1 Company Core, mobil ve köprü uyumu, ekip yönetimi, Mission Control, Decision Center. F2 Opportunity Radar. F3 şirket hafızası ve asgari şablon kaydı. F4 Validation Engine. F5 ilk doğrulanmış ürün, gereken platform adaptörü ve yayın. F6 Growth ve Media MVP. F7 daha kapsamlı yarı otonom operasyon.

```mermaid
flowchart LR
  K5["K5 köprü<br/>bitti, kabul bekliyor"] --> F01["F0-1 köprü sertleştirme"]
  F01 --> F02["F0-2 düşük yetkili yürütme"]
  F01 --> F03["F0-3 net10 ve tedarik zinciri"]
  F01 --> F04["F0-4 kimlik ve risk bazlı onay<br/>K5b revize ile birlikte"]
  F03 --> F05["F0-5 kalite kapısı sınıfları"]
  F02 --> F06["F0-6 dayanıklılık ve bütçe"]
  F02 --> K6D["K6 deneme<br/>Figma ve Stitch"]
  K6D --> K6["K6 ekip ve tasarımcı"]
  F04 --> F1["F1 Company Core, Mission Control,<br/>Decision Center"]
  K6 --> F1
  F02 --> GK{{"Gözetimsiz çalışma kapısı"}}
  F04 --> GK
  F06 --> GK
  F03 --> GK
  F05 --> GK
  F1 --> F2["F2 Opportunity Radar"]
  GK --> F2
  F2 --> F3["F3 şirket hafızası,<br/>asgari şablon kaydı"]
  F3 --> F4["F4 Validation Engine"]
  F4 --> F5["F5 ilk ürün, adaptör, yayın"]
  F1 --> F6["F6 Growth ve Media MVP<br/>yalnız belge üretimi"]
  F5 --> F7["F7 geniş otonom operasyon"]
  F6 --> F7
```

Mevcut dilimlerin kaderi:

| Dilim | Korunan | Revize edilen | Neden |
|---|---|---|---|
| K5 | Tamamı | Yok; kabulden önce telefondaki K4 uygulamasının yeni köprüyle açıldığı bir kez denenir (A43) | Çalışıyor |
| K5b | A38 cihaz kusurları, yol haritası, "düzelt", harcama ekranları (D12-D15, D17) | D11 ve D16 karar kartları Decision Center kartına dönüşür; cihaz eşleştirme ve onay akışı F0-4'e göre yeniden çizilir | Ekranları iki kez çizmemek için |
| K6 | Katalog ve çalışan modeli, ofiste masa, tasarımcının kuralları | Araç anahtarları ortam değişkeninden alınmaz; deneme F0-2'den sonra yapılır | SEC-001 ve izolasyon |
| K7 | Sürüm aşaması (F5'e), fikir havuzunun bağlanması (F1 ve F2'ye), eski akışın kaldırılması (F1'e) | Windows servisi F0-2'ye alındı | Servis hesabı ile ajan hesabı aynı kararın parçası |

Yakın dönem [M]: 1. hafta F0-1. 2. hafta F0-2 denemesi ve F0-3. 2-3. hafta F0-2 uygulaması. 3-4. hafta F0-4 ile K5b revize tasarımı ve Figma. Sonrası F0-2 denemesinin sonucuna göre planlanır.

## 8. Mission Control

Şirket düzeyindeki işleri sıralayıp ilgili iş akışına gönderen üst katmandır. Mevcut `Pipeline`'ın yerine geçmez: `Pipeline` bir projenin aşama zincirini, Mission Control hangi işin ne zaman koşacağını ve hangi bütçeden harcayacağını belirler.

```mermaid
flowchart TB
  subgraph mc["Mission Control: deterministik, köprünün içinde"]
    plan["MissionPlanner.Plan<br/>saf fonksiyon"]
    sch["Zamanlayıcı<br/>takvim ve tek yuva"]
    pol["Politika ve bütçe denetimi"]
    dq["Kurucu karar kuyruğu"]
    dig["Günlük ve haftalık özet"]
  end
  hedef[("Hedefler<br/>24 saat, 7, 30, 90 gün")] --> plan
  port[("Portföy, deneyler,<br/>fırsat kuyruğu")] --> plan
  plan --> pol --> sch
  sch --> w1["Proje hattı<br/>mevcut Pipeline"]
  sch --> w2["Radar toplama<br/>model yok"]
  sch --> w3["Derin araştırma"]
  sch --> w4["Deney takibi"]
  sch --> w5["İçerik taslağı"]
  w1 --> dq
  w3 --> dq
  w4 --> dq
  dq --> kurucu(["Kurucu, telefon"])
  dig --> kurucu
  kurucu -- "karar, hedef, bütçe" --> hedef
```

Kararlar [M]:

- Planlayıcı, `Pipeline` ve `QualityGate` gibi saf bir fonksiyondur: girdi hedefler, portföy, fırsat ve deney kuyruğu, bakım işleri, bütçeler, bekleyen kararlar ve saat; çıktı sıralı iş listesi, her işin akış türü, ayrılan bütçe ve neyi beklediği. Aynı girdi aynı planı verir; testleri tablo güdümlüdür.
- Zamanlayıcı köprüdeki tek bir arka plan servisidir. Başlangıçta tek yürütme yuvası korunur. Araştırma ve ürün geliştirme ayrı bütçe havuzlarıdır.
- Model yalnız iki yerde kullanılır: özet metni ve öneri taslağı. Model iş kuyruğa koyamaz, bütçe ayıramaz, politika değiştiremez. Sürekli çalışan bir "COO ajanı" yoktur.
- Karar kuyruğu ilk hâlinde yeni tablo istemez: kapıda bekleyen işler, düşmüş ve takılmış işler ve politika istisnası istekleri tek uçtan okunur. Decision Center kartı (öneri, kanıt, alternatifler, risk, maliyet, karar verilmezse ne olur, onay sınırı) F0-4'ün onay modeliyle birlikte gelir.
- Veri (asgari): `goals`, `work_items` (tür, hedef, öncelik, durum, ayrılan bütçe, bağımlılık), `schedules`. Mevcut `projects`, `jobs`, `features` değişmez.
- Telefonda Bugün sekmesi yönetim paneline döner: "Senden beklenen", günlük plan, özet. Ofis sahnesi kalır ve operasyonu gösterir.

F1'in ilk dilimi: hedef kaydı, karar kuyruğu ucu, günlük plan ucu ve özet. Radar ve deney akışları sonraki fazlarda bu katmana bağlanır.

## 9. Opportunity Radar MVP

Amaç: kurucunun aklına gelmeyen, kanıtı olan fırsatları az sayıda ve nitelikli olarak önüne getirmek. İlk gelire kadar kusursuzlaştırılmaz.

| Adım | Nasıl | Model |
|---|---|---|
| Zamanlanmış sinyal toplama | Günde bir, sabit sorgularla. Kaynaklar: Hacker News resmi API'si, GitHub REST araması, kurucunun telefondan eklediği sinyal. Üçüncü otomatik kaynak (Stack Exchange) lisans ve kota doğrulanınca [V] | Yok |
| Kaynak ve tarih kaydı | `signals(source, url, fetched_at, title, excerpt, body_hash)`; her kayıt "güvenilmeyen" etiketli | Yok |
| Deduplication | `(source, url)` tekilliği ve normalize başlık özeti; anahtar kelime örtüşmesiyle kümeleme (SQLite FTS5) | Yok |
| Ön eleme | Kural: en az iki ayrı günde ya da iki kaynakta geçen, sorun ifadesi taşıyan küme. Haftada en çok 3 küme ileri geçer | Yok |
| Kaynaklı derin araştırma | Mevcut araştırmacı rolü (salt okunur, web), mevcut 12 kaynak bütçesiyle | Var |
| Fırsat puanı | Talep, ödeme isteği, müşteri kazanımı, rekabet, geliştirme maliyeti, kurucu avantajı, tekrarlayan gelir, bakım yükü; her biri 0-3 ve kanıt bağlantısıyla | Öneri |
| Kanıt güvenilirliği | Ayrı alan: kaynak sayısı ve türü, tazelik, çelişki | Öneri |
| Negatif kanıt | Karşı argüman ve başarısız benzer ürünler aynı dosyada zorunlu bölüm | Var |
| Soğuma süresi | Araştırılan ya da reddedilen küme 30 gün yeniden araştırılmaz; ret şirket hafızasına yazılır | Yok |
| Kurucuya öneri | Günlük özet içinde en çok 3 fırsat kartı; nitelikli fırsat yoksa "bugün yok" yazar | Özet |
| Deneye dönüşüm | Karttaki "Deneye çevir" kararı bir deney kartı açar (F4) | Yok |

Kurallar [M]: puan proje başlatmaz, yalnız sıralar; kararı kurucu verir. Toplayıcılar yalnız izin listesindeki adreslere çıkar. Araştırma havuzunun haftalık sert sınırı vardır. Kaynakların kullanım koşulları araştırma raporundaki tabloya dayanır ve ilk çalıştırmadan önce yeniden doğrulanır [V]. Kazıma yapılmaz. İlk sürümde olmayanlar: embedding, onlarca kaynak, mağaza ve yorum sitesi bağlayıcıları, otomatik deney.

Ön koşul: gözetimsiz çalışma kapısı (zamanlanmış koşu demektir) ve F1'in karar kuyruğu.

## 10. Şirket hafızası ve asgari şablon kaydı

Öğrenme döngüsü: her ürün, araştırma, deney ve teknik sorundan çıkan ders "öneri" olarak yazılır; kurucu ya da deterministik denetim (kaynak erişilebilir, sır taraması temiz, çelişki yok) doğrulayınca sürümlü şirket hafızasına girer. Kayıt alanları: kapsam, tür, metin, kaynak, oluşturulma, son doğrulama, geçerlilik, sürüm, yerine geçtiği kayıt. Depolama SQLite ve depoya dışa aktarılan Markdown; vektör veritabanı yok.

İlişki [M]: şirket hafızası olguları ve kararları tutar (ne öğrendik); skill yöntemi tutar (nasıl yapıyoruz); şablon çalışan kodu tutar (neyle başlıyoruz). Bir ders üç kez aynı yöntemi gerektirdiyse skill'e, üç projede aynı kod gerektiyse şablona taşınır. Hafıza hiçbir zaman izin ya da kural kaynağı değildir.

Asgari şablon kaydı: mevcut `bridge/templates/proje` şablonuna sürüm numarası ve her projeye kullandığı şablon sürümünü yazan bir manifest. Auth, kayıt, CI, analitik, uyum gibi bileşenler gerçek bir ürün istediğinde eklenir.

## 11. Growth ve Media MVP

İlk hâli yalnız belge üretir, hiçbir yere yayınlamaz: içerik fırsatı araştırması, YouTube konu fikirleri, kaynaklı senaryo, başlık ve küçük resim önerisi, içerik takvimi, blog ve sosyal medya taslağı, lansman planı, mevcut içeriğin performans değerlendirmesi. Montaj, seslendirme, otomatik yayın ve kanal bağlantıları sonraki dilimlerdir. Hedef yalnız reklam geliri değil, şirketin ürünlerine müşteri kazandırmaktır. F1'den sonra, yürütme yuvası boşken çalışabilir.

## 12. Skill ve araç envanteri

Mimar oturumu için durum bu oturumda listelenerek, depo için dosyalardan doğrulandı. Ücretler doğrulanmadı [V].

| Araç | Durum | Amaç | Yetki ve veri | Risk | Karar |
|---|---|---|---|---|---|
| Superpowers 7.0.2 | Mimar oturumunda kurulu; deponun belge düzeni ona göre | Tasarım, plan, uygulama, inceleme disiplini | Yerel dosya; dış veri yok | Düşük; süreç ağırlaşabilir | Kullan. Her fazda |
| Visual Companion | Superpowers `brainstorming` skill'inin parçası; ayrı kurulum değil | Tasarım seçeneklerini tarayıcıda göstermek | Yerel sunucu | Düşük | Gerekirse; ayrıca kurma |
| Anthropic Skill Creator | Mimar oturumunda var | Skill yazma ve tetikleme ölçümü | Yerel | Düşük | Kullan: tetikleme açıklaması ve ölçüm için; yazım yöntemi Superpowers `writing-skills` |
| Anthropic Product Management | Katalogda var, kurulu değil | Belirtim, yol haritası, rakip özeti | Çok sayıda dış bağlayıcı tanımlar | Kapsam şişmesi | Kurma. Ürün metriği oluşunca yeniden bak (F4-F5) |
| Anthropic Engineering | Katalogda var, kurulu değil | Mimari, inceleme, olay yönetimi | Dış bağlayıcılar tanımlar | Superpowers ile çakışır | Kurma. Yayın fazında olay yönetimi için yeniden bak |
| Context7 | Dizinde var, bağlı değil | Güncel kütüphane belgesi | Sorgular üçüncü tarafa gider; dönen içerik güvenilmeyen girdidir | Enjeksiyon yüzeyi | Ertele. Gerekirse yalnız mimar ve uygulayan tarafta |
| Exa, Tavily | Dizinde var, bağlı değil | Web araması | API anahtarı, sorgular üçüncü tarafa | Mevcut web aramasını tekrarlar | Kurma |
| Playwright | Ayrı bağlantı yok; depoda `webapp-testing` skill'i var | Web arayüzü testi | Yerel tarayıcı | Düşük | Mevcut skill yeter |
| Figma ve FigJam | Bağlı (Full koltuk) | Ekran tasarımı; gerekirse diyagram | Hesabın bütün dosyalarına erişir | Yanlış dosyaya yazma | Kullan: ekranlar. Diyagramın kaynağı depodaki Mermaid'dir |
| Mermaid | Araç gerekmez; GitHub gösterir | Sürümlenebilir diyagram | Yok | Yok | Kullan. C4 için `flowchart` ile; Mermaid'in C4 sözdiziminin GitHub'daki görünümü denenmedi [V] |
| Excalidraw | Dizinde var, bağlı değil | Elle çizim görünümü | Yok | Tekrar | Kurma |
| C4 | Araç değil yöntem | Bağlam, kapsayıcı, bileşen düzeyleri | Yok | Yok | Kullan, Mermaid ile |

Depodaki skill'ler (`.claude/skills` ve aynısı `.agents/skills`): `animate`, `baseline-ui`, `frontend-design`, `shadcn`, `vercel-react-best-practices`, `vercel-react-view-transitions`, `web-design-guidelines`, `webapp-testing` (sekizi `skills-lock.json` içinde kaynak commit'i ve özetiyle kilitli) ve bizim yazdığımız `idea-research`. Dokuzundan sekizi dondurulmuş web uygulaması içindir; köprü (.NET) ve Flutter için skill yoktur. `idea-research` kaldırılacak olan kopyala-yapıştır akışına bağlıdır.

**Güvenlik sınırı [M]:** Otonom köprü ajanları skill, eklenti ve MCP yüklemez; koşuları `--safe-mode`, boş ayar kaynağı ve `--strict-mcp-config` ile başlar (`ClaudeCliRunner.cs:21-22`) ve davranışları rol dosyalarıyla belirlenir. Bu ayrım korunur: skill'ler mimar ve uygulayan oturum içindir, rol dosyaları köprü ajanları için. Üçüncü taraf skill ya da MCP eklenmeden önce kaynak kodu, izin kapsamı, veri aktarımı ve koşulları incelenir; depoya sabit commit ve özetle girer (`skills-lock.json` kalıbı). Hiçbir skill değişmez sınırların üstünde değildir.

## 13. Founder OS skill kataloğu

On altı aday yedi skill'e indirildi. Hepsi birden yazılmaz; her biri ilk gerçek kullanımından hemen önce, Superpowers `writing-skills` yöntemiyle (önce başarısız senaryo) yazılır.

| Skill | Birleşen adaylar | Öncelik | Ne zaman |
|---|---|---|---|
| `decision-review` | strategic-thinking, systems-thinking, devils-advocate | 1 | Şimdi; her önemli karardan önce |
| `architecture-security-review` | architecture-review, security-threat-modeling | 1 | Şimdi; F0 planları |
| `opportunity-research` | opportunity-discovery, competitive-intelligence; `idea-research`'ün yerini alır | 2 | F2 |
| `company-knowledge` | knowledge-management, template-reuse, company-constitution | 2 | F3 |
| `validation-experiment` | market-validation, unit-economics | 2 | F4 |
| `release-readiness` | release-readiness | 3 | F5 |
| `growth-content` | growth-strategy, media-production | 3 | F6 |

`executive-reporting` skill olmaz: özet Mission Control'ün sabit şablonundan üretilir.

İlk iki skill'in tanımı:

| Alan | `decision-review` | `architecture-security-review` |
|---|---|---|
| Tetikleyici | Kurucuya gidecek bir karar kartı ya da mimarın geri alınması pahalı bir kararı | Yeni plan ya da tasarım; süreç başlatan, dosya silen, kimlik doğrulayan ya da dış girdi okuyan kod değişikliği |
| Girdi | Karar sorusu, bağlam, eldeki kanıt | Plan ya da fark, ilgili kaynak dosyalar, mevcut durum raporu |
| Çıktı | En az iki alternatif; olgu ve varsayım ayrımı; en güçlü karşı argüman; teknik yapılabilirlik ve ticari potansiyel ayrı; maliyet, bakım, güvenlik etkisi; öneri ve belirsizlik; karar verilmezse ne olur | Güven sınırı çizimi; varlıklar ve tehditler; her bulgu için dosya ve satır, risk, çözüm, kabul testi |
| Yöntem | Önce karşı görüşü ara, sonra öner; kaynağı olmayan iddiayı "doğrulanmadı" diye işaretle | Önce kodu oku, sonra iddia et; mekanizma makinede denenmediyse "denenmedi" yaz |
| Araçlar | Okuma, web araması | Okuma, arama |
| Yasak | Karar vermek; kanıtsız puan; belirsizliği gizlemek | Kod değiştirmek; doğrulanmamış korumayı var saymak |
| Kalite ölçütü | Kurucu kartı 2 dakikada okuyup karar verebilir | Her bulgu yeniden üretilebilir kanıt taşır |
| Test senaryosu | Tek seçenekli bir öneri verildiğinde ikinci alternatifi ve karşı argümanı üretir mi | `git clean -fdX` içeren bir fark verildiğinde silinecek sır dosyalarını ve testini yazar mı |

## 14. Sıradaki diyagramlar

Hepsi Mermaid olarak `docs/superpowers/diagrams/` altında tutulur; her dosya AS-IS ve TO-BE bölümlerini ayrı taşır ve dayandığı commit'i yazar.

| Diyagram | Durum |
|---|---|
| C4 kapsayıcı, AS-IS | Hazır (mevcut durum raporu, 2. bölüm) |
| Güven sınırları ve tehdit modeli, AS-IS | Hazır (mevcut durum raporu, 3. bölüm) |
| Business Capability Map | Hazır (5. bölüm) |
| Geliştirme bağımlılık haritası | Hazır (7. bölüm) |
| Mission Control ve iş akışları | Hazır (8. bölüm) |
| C4 bağlam ve bileşen, AS-IS | Sıradaki; koddan |
| C4 kapsayıcı ve güven sınırları, TO-BE | F0-2 denemesinden sonra (ortam seçimine bağlı) |
| Organizasyon şeması | K6 revizyonuyla |
| Fikirden gelire süreç; şirket hafızası öğrenme döngüsü; domain haritası | F1 tasarımıyla |

## 15. Varsayımlar ve doğrulanmamışlar

Kaynakların kullanım koşulları, araç ücretleri ve Mermaid C4 görünümü doğrulanmadı. Yerel karar reddinin dayandığı adres karşılaştırması ve köprünün kendini job'a alması makinede denenmedi; F0-1 planının ilk görevi bunları dener ve başarısızlıkta durur. Ayrı kullanıcı ile WSL2 arasındaki seçim F0-2 denemesine kadar açıktır. Elyanotes SDK için fikrî mülkiyet, bağımlılık lisansları ve destek maliyeti araştırılmadı; aday araştırmasının işidir.

## 16. Kurucudan beklenenler

| Konu | Öneri | Karar verilmezse |
|---|---|---|
| F0-1 planının Code'a verilmesi | Ver; plan yalnız `bridge/` değiştirir | En ciddi açık (rapor, N1) açık kalır |
| Köprünün gözetimsiz çalışması | F0'ın bütün P0 kabul testleri (F0-1…F0-6) bitene dek çalıştırma | Ajan kodu kurucunun dosyalarına erişebilir durumda gece koşar |
| Bilgisayardan karar verememe | Kabul et; gerekirse `Bridge__AllowLocalDecisions` ile açılır | Ajan kendi kapısını onaylayabilir |
| K5 kabulü ve "Alışveriş Listesi" kararı (A44) | Telefonda K4 uygulamasını yeni köprüyle bir kez aç; deneme projesini kaldır | Aktif proje sınırında bir yer dolu kalır |
