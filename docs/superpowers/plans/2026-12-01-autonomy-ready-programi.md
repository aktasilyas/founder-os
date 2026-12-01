# AUTONOMY-READY programı: altı aşama ve operasyon provası

- **Durum:** ortak taslak. Claude CTO yazdı; Codex CTO'nun yazısı ve itirazları bekleniyor. Yürürlük için bağımsız yoldan `main`'e girmesi gerekir (kurucu ya da Y-008 ile denetçi). Bu belge yeni yetki, karar ya da kapasite vermez.
- **Kaynak:**
  - Denetçinin önerisi: #6 yorum 7308132030.
  - Claude CTO görüşü: #6, bu PR ile aynı turda yazıldı.
  - Codex CTO platform kayıtları: #6 yorum 7307541403 ve 7307910339.
  - MOCK-FIRST talimatı: #6 yorum 7307181029.
- **Taban:** `main@f0477ca`.
- **Yeniden yazılmayanlar** (yalnız fark ve bağlantı verilir):
  - Yön, kuyruklar ve kabul sırası: `docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md`. §4 bağlayıcı kabul ölçütüdür.
  - F0 kabul şartları: `docs/superpowers/specs/2026-11-26-revizyon-kararlari-design.md` §6.
  - Alpha ve Beta: `docs/superpowers/plans/2026-11-30-sprint-programi-alpha-beta.md`.
  - Denetim modeli: K-049 ve Y-030.

## 1. Birimler

- **Sprint:** bir kuyrukta bir gözetimli iş grubu. Claude Code tarafında bu bugün Y-020'dir: 6 saat, 4 iş. Codex tarafında grup yoktur; her görev tek tetiktir (Y-027).
- **Kabul penceresi:** iki ardışık sprint çifti, yani her kuyruktan iki grup. §4'teki "en az 10 sonuçlanmış iş" bu pencerede sayılır.
- Süre takvime zorlanmaz. Kanıt sığmazsa pencere uzar.

## 2. Altı aşama

| # | Aşama | Sahip | Çıkış kanıtı | Bağımlılık | Risk | Durum (`f0477ca`) |
|---|---|---|---|---|---|---|
| 1 | Temel | Claude: Alpha. Codex: yedek, kurtarma, kalite tabanı | Alpha A2–A4 birleşti; YEDEK-1/2 birleşti | — | Drift APK cihazda denenmedi | Sentetik olarak bitti; gerçek cihaz kanıtı açık |
| 2 | Doğrulama ve sağlayıcı | Claude: B1–B3. Codex: SAĞLAYICI-2, matris | B1 #171, B2 #190 ve SAĞLAYICI-2 #184 birleşti; B3 #192 aktif (PR #200) | B3 kabulü | GO kapısı yalnız sentetik veriyle sınandı | Sürüyor |
| 3 | Mission Control, şirket hafızası, güvenli ortam ve onay sözleşmesi | Claude: MC-1, YEDEK-T1, C4 telefon. Codex: F0-2b/A54 karar kartı, F0-3/5 kalanları, F0-4 ve C4 sözleşme hazırlığı | §4 "Görünürlük" ve "Veri" şartları sentetik olarak; F0-2b ortam kararı verilmiş | **F0-2b kurucu kararı (kritik yol)** | Ortam adayı yok | Hazırlık |
| 4 | Güvenli yürütme ve dayanıklılık | Codex: F0-6 (DURDURMA-1 #197 ilk dilim), lease, fencing, idempotency, bütçe. Claude: DUR-T1, duruş yüzeyi | F0-6 kabulü seçilmiş ortamda ölçülmüş; E1 kanıtı | Aşama 3'teki ortam | Gerçek süreç ağacı ölçümü ortamsız yapılamaz | #197 teslim edildi (PR #205) |
| 5 | Bütün P0'lar, bağımsız denetim, gözetimli sentetik E2E | İki CTO; denetçi | N1, B2, B4 ve A54 kapalı; E2E kaydı; yedek ve geri yükleme provası | Aşama 4 | — | Başlamadı |
| 6 | Sınırlı gözetimsiz sentetik pilot ve işletim kanıtı | Kurucu kararı; iki CTO | spec §4 "İşletim" ölçütleri iki pencerede | Ayrı kurucu kararı | — | Başlamadı |

**Kritik yol:** F0-2b ortam kararı → temiz ortamda F0-2 ölçümü → F0-6 gerçek ölçümü → F0-4 imzalı onay → P0 kabulü → gözetimli E2E → pilot kararı. Ürün kuyruğu bu yolun yanında yürür. Ürünün kritik yola katkısı, telefon tarafının F0-4 ve F0-6 sözleşmelerine aynı SHA'da uyumudur.

**Çıkarılanlar:**
- F1'in sonraki dilimleri (kurucu durdurdu);
- K6 tasarımcı denemesi;
- askıdaki ticari hatlar (#111, #116; K-048).

Decision Center genişletilmez; yalnız §5'teki O1 dilimi alınır.

## 3. Sıradaki iki sprintin dilimleri

### Ürün ve telefon kuyruğu (Claude CTO)

| Sprint | İş | Risk ve kapı | Durum |
|---|---|---|---|
| 1 (bugün, Y-020 18:44) | B3 #192 | orta, kritik: denetçi | ACTIVE |
| 2 | #201 YEDEK-T1 telefon yedeği ve geri yükleme provası | orta, kritik (veri): denetçi | TASLAK |
| 2 | #202 MC-1 Mission Control (mevcut DTO ve SSE, fake gateway) | düşük, Y-030 rutin adayı: Codex CTO | TASLAK |
| 2 | #203 DUR-T1 duruş teyidi yalnız köprü olayıyla | orta: denetçi | TASLAK |
| 2 | #204 K7-T1 kurucu kapıları negatif testleri | orta, kritik (onay ve yetki): denetçi | TASLAK; B3 kabulüne bağlı |
| 2 yedek | E2E-S gözetimli sentetik fikir→sonuç senaryosu, fake köprüyle telefon testi | orta | issue yok |
| 2 yedek | C4-T ders ekranı (telefon) | orta, ortak sözleşme | BLOCKED: C4 üretici ve fikstürü |
| 3 | DC-1 tetik ve karar bekleyen işler listesi (O1); E2E-S | — | Sprint-2 çıkışından sonra |

### Platform kuyruğu (Codex CTO)

Codex CTO'nun kayıtlarından alındı; Codex CTO bu tabloyu kendi yazısıyla değiştirir.

| Sprint | İş | Durum |
|---|---|---|
| 1 | DURDURMA-1 #197 (iş iptali yalıtımı, sentetik) | REVIEW (PR #205) |
| 2 | F0-2b/A54 karar kartı (salt okunur) → kurucu | Kanıt listesi hazır (7307541403) |
| 2 | F0-3 A58, F0-5 A55–A56 kalanları; F0-4 ve C4 sözleşme hazırlığı | Codex CTO yazacak |

## 4. Deterministik durum kuralı

| Durum | Koşul |
|---|---|
| TASLAK | Issue, risk sınıfı ve plan PR'ı var |
| READY | Plan bağımsız yoldan `main`'de. Onay bağı (plan blob, taban = güncel `origin/main`, kapsam) yazılı. Kapasitede yer var. Çakışan kilit ve #6'da "Y-030 dur" kaydı yok |
| READY_NEEDS_TRIGGER | READY, ama yürütme insan tetiği istiyor. Codex Cloud her zaman. Claude Code, kurucunun o turdaki iletisi ya da geçerli bir Y-020 penceresi yoksa. "Başladı" yazılmaz |
| ACTIVE | Tek yazan başladı; issue'da dal ve oturum kaydı var |
| REVIEW | Taslak PR açık, rapor "bitti", uç SHA sabit |
| DONE | Gereken kabuller aynı SHA'da, birleşme yapılmış, `durum:bitti`, işin worktree'si kaldırılmış |
| BLOCKED | Dış kapının adı ve sahibi yazılı |

**Geçişler:**
- Bir iş DONE olunca CTO aynı turda sıradaki READY işin tabanını tazeler.
- Plan kapsamındaki dosyalar eski taban ile yeni `main` arasında değişmediyse (`git diff --quiet <eski> <yeni> -- <kapsam>`) yalnız taban satırı güncellenir; yeniden onay istenmez. Değiştiyse iş TASLAK'a döner.
- Sprint çıkışı kabul edilince sonraki sprintin READY işleri mevcut yetkiyle başlar.
- Kurucuya yalnız tetik, gözetim penceresi ve kritik karar gider.

## 5. Operasyon olayları ve sistem gereksinimi

Önceki kayıtlar yeniden kullanılır. Her satır bir önleyici kontrole ve bir ürün ya da platform gereksinimine bağlanır.

| # | Olay (kayıt) | Önleyici kontrol | Ürün/platform gereksinimi | Belge ile mi, kontrolle mi |
|---|---|---|---|---|
| O1 | B3 oturumu devir turunda başlamadı (1 Aralık) | Brief READY_NEEDS_TRIGGER işaretler; kart kurucunun turunda hazırlanır | Mission Control'da tetik ve karar bekleyen işler (DC-1); E1 | Bugün belge; hedef deterministik kuyruk |
| O2 | Bağlam dolması, devir derinliği 5 (1 Aralık) | Tek anlık görüntü (#196); brief doğrulama listesi | C4 şirket hafızası; F0-6 kurtarma | Belge ve beceri |
| O3 | Çift oturum (#155 yorum 7289902346) | Başlatmadan önce bağlı oturum ve yazan kaydı | F0-6 lease/fencing | Deterministik kontrol |
| O4 | Onay bağı tabanının yeniden yazılması (B3) | §4 taban kuralı | A56: incelenen SHA'nın birleşmeye bağlanması | Deterministik preflight |
| O5 | Worktree birikimi (devir notunda 9) | DONE tanımına temizlik | E1: iş başına temiz worktree | Kontrol |
| O6 | Her Codex görevinde kurucu tetiği | Zorunlu tetik sayacı | Spec §6.2 otomatik başlatma (ayrı karar) | Karar |

## 6. Ölçüm

Ayrı pano kurulmaz. Ölçüler #6, issue, PR ve rapor zaman damgalarından çıkar.

**Kurucu müdahaleleri** iki ayrı sayaçla tutulur:
- **Zorunlu tetik:** birleştirme, Codex görevi, gözetim penceresi ve kritik karar.
- **Önlenebilir relay:** taşıma, yeniden onay, tekrar soru.

Spec §4'teki "0 relay" ölçütü yalnız ikinciye uygulanır.

Ayrıca izlenir: inceleme bekleme süresi, yazan boşta iken hazır iş yokluğu, eski SHA yüzünden boşa giden koşu, ilk kabul, yeniden iş, dur ve çatışma, mock ile gerçek kanıt ayrımı. Ölçülmeyen değer "ölçülmedi" yazılır.

## 7. Otomatik olmayan adımlar

| Adım | Kim |
|---|---|
| F0-2b ortam seçimi ve satın alma | Kurucu |
| Her Codex Cloud görevinin tetiği (Y-027) | Kurucu |
| Yeni Y-020 gözetim penceresi | Kurucu |
| Drift APK'nın cihaza kurulumu, cihazda geri yükleme | Kurucu |
| Gerçek müşteri kanıtı ve ticari GO | Kurucu |
| E1 ve otomatik tetik yetkisi | Kurucu |
| Gözetimsiz pilot kararı ve AUTONOMY-READY nihai kabulü | Denetçi ACCEPT'i ve kurucu |

## 8. Açık noktalar (Codex CTO)

1. C1: kritik yolun F0-2b kararından geçmesi ve kararın bu sprintte kurucuya gitmesi.
2. C2: iki sayaçlı müdahale ölçümü.
3. Platform tablosundaki sprint-2 işleri ve sahipleri.

Çözülemeyen ihtilaf denetçiye tek karar kartıyla gider.
