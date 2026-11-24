# Founder OS — Rakip ve ayrışma takibi

Son tarama: 24 Kasım 2026 (ilk tarama) · Sorumlu: Claude · Güncelleme: her dilim planından önce

Bu ilk tarama geniş ama sığdır: ürün sayfaları, Product Hunt kayıtları ve karşılaştırma yazıları okundu, hiçbir ürün denenmedi. Fikir doğrulayıcı tablosunun kaynağı Preuve AI'nin kendi karşılaştırma sayfasıdır; satıcı taraflıdır, kendi ürününü öne koyar.

## 1. Harita

Dört ayrı katman var ve hiçbiri Founder OS'un tamamını yapmıyor.

| Katman | Örnekler | Ne yapar | Nerede biter |
|---|---|---|---|
| Fikir doğrulayıcı | Preuve AI, IdeaProof, ValidatorAI, DimeADozen, Verdikt, Gaplyze, PainMap | Tek atımlık rapor ya da skor | Raporda |
| Rehberli yol, "AI kurucu ortak" | Buildpad, IdeaBuddy, FounderFlow | Fikirden ürüne fazlı sohbet rehberi | Geliştirme planında |
| Spec ve kod katmanı | Spec Kit, Kiro, OpenSpec, BMAD, Taskmaster, Superpowers | Belirtim → plan → görev → kod | Kodda; launch ve ölçüm yok |
| Kurucu "işletim sistemi" | Solo Founder OS, FounderOS, Solo SaaS Founder OS | Şablon: Claude projeleri, Notion veritabanları, yatırım turu araçları | Elle güncellenen durumda |

## 2. Rakipler: yöntem, alınacak, ayrışma

| Rakip | Yöntemi | Bizim alacağımız | Ayrıştığımız yer |
|---|---|---|---|
| **Preuve AI** | 60+ canlı kaynak, her iddia kaynağına bağlı, 21 bölümlü rapor, tek seferlik 59 $; fikir için aylık pazar uyarısı; bölümü yeniden çalıştırma | Her iddiaya kaynak (zaten şemada). Park edilen fikir için dönemsel yeniden tarama (v1.x). Dosyanın tek bölümünü yeniden çalıştırma | Rapor orada biter; kendisi günlük planlama alanı olmadığını söylüyor. Bizde dosya karar kaydına, karar plana bağlanır |
| **Gaplyze** | 7 sinyal (Trends, Reddit, HN, G2), skor, 3 yol, 14 plan taslağı, yürütme yol haritası, istem paketi dışa aktarımı | Sinyal listesine HN ve G2. İstem paketi bizim devir paketimize benziyor olabilir; biçimini incele | Kredi kotası var, odak kuralı yok |
| **Verdikt** | 40+ kaynaklı tek sayfa not; yapım taslağı ancak 70 üstü skorda açılır | Kapı fikrinin başka bir üründe de var olduğu bilgisi | Bizde kapıyı skor değil kullanıcının kayıtlı kararı açar |
| **PainMap, FindMeIdea** | Şikâyet madenciliği. PainMap: Reddit, X, G2, Capterra, Trustpilot. FindMeIdea: yalnızca Reddit | Şikâyet kaynağı listesi (`idea-research` skill'i için) | Yalnızca keşif |
| **IdeaBrowser** | 2.000+ fikir kataloğu, derin araştırma raporu, MCP üzerinden yol haritaları; yıllık 1.499 $ | Ajan içi yüzeyin (MCP) para ettiğine dair işaret | Fikir satar; biz kullanıcının kendi fikrini süzeriz |
| **Buildpad** (aicofounder) | 7 fazlı rehber, Reddit doğrulama aracı, dördüncü fazda gerçek hedef kitleyle temas; 20.000+ kurucu iddiası | Talep doğrulamada gerçek kullanıcı teması (şablonumuzda var: 5 görüşme) | En yakın rakip. Sohbet güdümlü; bizde deterministik sıradaki iş, kanıtla kapanan adım, sert sınır ve kodlama ajanına devir var |
| **IdeaBuddy, FounderFlow** | Rehberli tuval, 12 adımlı sihirbaz, finansal plan | — | Plan belgesi üretir, durum tutmaz |
| **Spec Kit, Kiro, OpenSpec, BMAD, Taskmaster, Superpowers** | Geliştirme fazını belirtim, plan ve görevle yürütür | Rakip değil, devrettiğimiz katman. Devir paketi bu araçların girdisi olacak biçimde yazılmalı | Fikir kapısı, launch ve ölçüm fazları yok |
| **Solo Founder OS** | 4 Claude projesi, 9 skill, her oturumun önce okuduğu tek "State" dokümanı | Yöntem olarak en yakını: tek doğruluk kaynağı fikri bizim bağlam paketimizle aynı | State elle güncellenir, kural zorlanmaz. Bizde durum uygulamadadır, bağlam üretilir |
| **FounderOS** | Yatırım turu için: sunum üretici, yatırımcı hattı, soğuk e-posta, finans panosu; aylık 29 $ | — | Farklı iş; yalnızca ad çakışıyor |
| **codewithsupra/founder-os** (GitHub) | "Founder Memory": kararları ve dönüm noktalarını kendiliğinden yakalar, en ilgili onunu her AI konuşmasına ekler | Kararların bağlama otomatik girmesi (bizde `buildContext` yapıyor) | Sohbet odaklı |

## 3. Ayrışma tezleri

Hepsi varsayımdır; ürün sınamasında ölçülür.

| # | Tez | Dayanak | Risk |
|---|---|---|---|
| T1 | **Zorlanan odak.** Sert sınırlar (K1-K5) ve kayıtlı istisna | Preuve'nin karşılaştırdığı 22 araçta yalnızca kullanım kotası var, odak mekanizması yok. Diğer katmanlarda da görmedim | Kullanıcı sınırı sevmeyebilir; istisna sayısı ve terk oranıyla ölçülür |
| T2 | **Rapor → karar → plan bağı.** Araştırma dosyası karar kaydına, karar plana bağlıdır | Doğrulayıcılar raporda, rehberler planda bitiyor | Bağ değer üretmiyorsa fazladan iş olur |
| T3 | **Kanıtla kapanan adım ve dönüş özeti** | İncelemenin ana tezi | Durum çürümesi |
| T4 | **Ajan-yerel.** Kullanıcının kendi Claude Code ya da Codex aboneliğiyle çalışır, veri makinede kalır | KVKK açısından sade; API maliyeti yok | Yalnızca geliştirici kitlesine hitap eder |
| T5 | **Kod dışı fazlar ve mobil.** Doğrulama, launch, ölçüm; ayrıca mobil şablon | Spec araçları bu fazları kapsamıyor | Şablon içeriği zayıf kalabilir |

## 4. Açık stratejik sorular

| Soru | Bugünkü bilgi |
|---|---|
| Ad | "Founder OS" ya da "FounderOS" adını kullanan en az beş ürün ve repo var. Ürünleşmeden önce yeni ad gerekir |
| Yüzey | Web uygulaması mı, ajan içi paket mi? IdeaBrowser MCP ile, Solo Founder OS tamamen Claude içinde çalışıyor. İncelemedeki "Bağlamı kopyala" kullanım sıklığı testi bunu yanıtlar |
| Platform riski | Claude Code Eylül 2026'da proje ve çoklu ajan koordinasyonunu yeniledi. Bellek ve proje özellikleri T3'ü kısmen karşılayabilir; izlenmeli |
| Fiyat çıpaları | Tek seferlik rapor 15-129 $, abonelikler çoğunlukla aylık 7-39 $, IdeaBrowser yıllık 1.499 $ |

## 5. İzleme ritmi

Her dilim planından önce bu doküman gözden geçirilir ve ilgili rakibin yöntemi o dilime taşınır.

| Dilim | Bakılacak |
|---|---|
| 2 (araştırma skill'i) | Preuve, Gaplyze ve PainMap'in kaynak listeleri ve rapor bölümleri; Buildpad'in Reddit doğrulama yöntemi |
| 3 (proje, Bugün) | Buildpad'in faz yapısı; Solo Founder OS'un State dokümanı |
| 4 (devir) | Spec Kit ve OpenSpec'in girdi biçimleri; Gaplyze'ın istem paketi |

Sürekli izlenenler: Buildpad, Preuve AI, Gaplyze, Solo Founder OS, Spec Kit, Claude Code'un proje ve bellek özellikleri.

## 6. Güncelleme günlüğü

**24 Kasım 2026, Dilim 2 planından önce.** Yeni tarama yapılmadı; ilk taramadaki bulgular araştırma skill'ine ve plana taşındı.

| Taşınan | Kaynağı | Nereye |
|---|---|---|
| Şikâyet ve sinyal kaynakları: Reddit, Hacker News, G2, Capterra, Trustpilot, Product Hunt, mağaza yorumları | Gaplyze, PainMap | `idea-research` skill'i, arama planı |
| Türkiye kaynakları: Şikayetvar, Ekşi Sözlük, Technopat, DonanımHaber | Rakiplerde yok; bizim ekimiz | Aynı |
| Her iddiaya kaynak; fiyat yalnızca rakibin kendi sayfasından | Preuve AI | Skill kuralları ve şema |
| Yeniden gönderim bekleyen dosyanın yerini alır | Preuve AI'nin bölümü yeniden çalıştırması, sadeleştirilmiş | Dosya servisi |
| Gerçek kullanıcı teması masa başı araştırmanın yerini tutmaz | Buildpad | `openQuestions` alanı; go kararı doğrulama fazını başlatır |

Bilinçli olarak alınmayan: skor (Verdikt, Gaplyze). Kapıyı sayı değil, kullanıcının kayıtlı kararı açar.

Dilim 2'nin ilk gerçek kullanımından sonra bakılacak: araştırma süresi ve dosya kalitesi Preuve AI'nin 59 dolarlık raporuyla karşılaştırılabilir mi.

## 7. Kaynaklar

- Preuve AI karşılaştırması (satıcı taraflı): https://preuve.ai/compare.md
- Buildpad: https://www.producthunt.com/p/buildpad/buildpad-2 · https://www.producthunt.com/posts/1051618
- Solo Founder OS: https://www.producthunt.com/products/solo-founder-os
- FounderOS: https://www.indiehackers.com/product/founderos · https://www.producthunt.com/products/founderos-2/makers
- codewithsupra/founder-os: https://github.com/codewithsupra/founder-os
- Spec araçları: https://www.testmuai.com/blog/spec-driven-development-tools/ · https://ssojet.com/blog/best-spec-driven-development-tools.md
- Claude Code proje yenilemesi ve AGENTS.md: https://cryptobriefing.com/anthropic-claude-code-agents-md-support/
