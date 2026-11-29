# Ticari koşullar özeti (K-030 karar 3)

Yazan: mimar (CTO), 29 Kasım 2026. Sürüm r2 (denetçi `TICARI/OZET` T1 PARTIAL_ACCEPT, PR #95 yorum 7261957842). Hukuki görüş değildir. Karar, yetki ya da harcama içermez.

Kaynaklar (29 Kasım 2026'da doğrudan okundu): Anthropic Consumer Terms (yürürlük 8 Ekim 2025), Commercial Terms (17 Haziran 2025), Usage Policy (12 Kasım 2026), Claude Code "Legal and compliance" sayfası (`code.claude.com/docs/en/legal-and-compliance`), Claude Code rutinleri (`code.claude.com/docs/en/routines`), yardım merkezi "Using Claude Code with your Pro or Max plan" (11145838). Alıntılar kısadır; geri kalanı özettir. **[B]** belgede yazan, **[Ç]** mimarın çıkarımı. **Kapsam belirsizliği:** okunan Consumer Terms metni AB/AEA ve İsviçre tüketicilerine yönelik sürüm olabilir; Türkiye hesabına hangi bölgesel metnin uygulandığı doğrulanmadı. Bu belge o metni varsayar.

## Bizim kullanımımız

Köprü, kurucunun makinesinde `claude -p`'yi kurucunun Max aboneliğiyle çalıştırıyor (`apiKeySource: "none"`, A21). Telefondaki istek ajan koşusunu başlatıyor. Amaç (K-027): satılacak ürün ve varlık üretmek. Bugün müşteri yok, satış yok, köprü kimseye hizmet vermiyor.

## Ne diyor

| Konu | Belge | Bizim için |
|---|---|---|
| Çıktının sahipliği | [B] Consumer §4: Anthropic çıktı üzerindeki haklarını, varsa, kullanıcıya devreder; koşulu şartlara uymak | [Ç] Çıktıyı satmayı yasaklayan madde yok. Şartlara aykırı üretilen çıktıda devir tartışmalı olabilir |
| Otomatik erişim | [B] Consumer §3(7): hizmete "automated or non-human means" ile erişim yasak; istisna API anahtarı ya da açık izin | [Ç] **En önemli satır.** Claude Code aboneliğe dahil bir araç; ama telefonla tetiklenen, insan başında olmadan koşan köprü bu yasağın kapsamına girebilir |
| Ürün geliştirme | [B] Code legal: abonelik girişi "ordinary use of Claude Code" içindir. Claude Code'u müşteriye sunulan bir ürünün ya da hizmetin içine yerleştiren, Commercial Terms'e bağlıdır; son kullanıcının kendi aboneliği, API anahtarı ya da üçüncü taraf kimliği de kabul edilir | [Ç] Köprü kendi işimiz için bir araç, satılan ürün değil; ama "ürün kuran" tanımına yakın, gri alan. Satılan kodun API ile üretilmesi şartı belgede **yok** |
| Abonelik üzerinden yönlendirme | [B] Code legal ve Usage Policy: başkaları adına isteği tüketici aboneliği üzerinden geçirmek yasak | [Ç] Köprüyü müşteriye ya da başka kişiye açmak **kesin yasak**. Bugün yapılmıyor |
| Yeniden satış | [B] Consumer §3(2): hizmeti yeniden satmak ve rakip ürün kurmak yasak | [Ç] Ürünlerimiz Claude erişimi satmadığı sürece sorun yok |
| Resmi otomasyon | [B] Rutinler (zamanlanmış bulut oturumu), insan başında değilken koşmak için sunulan resmi özelliktir ve abonelik kullanımından düşer | [Ç] Rutin, §3(7)'deki "açıkça izin verilen" otomasyona girer. Yerel `claude -p` köprüsünün otomasyonu bununla aynı sayılmaz (GECE-1, PR #99) |
| Ajan eylemlerinin sorumluluğu | [B] Usage Policy (12 Kasım 2026): ajan kullanımında araçların yaptığı eylemlerden kullanıcı sorumludur | [Ç] Gece ya da gündüz, ajanın yaptığı her işlem kurucunun sorumluluğundadır; bu, taslak PR ve sabah incelemesi kuralının bir gerekçesidir |
| Kullanım sınırı | [B] Yardım merkezi: beş saatlik oturum ve haftalık sınır, Claude ile Claude Code ortak. Code legal: sınırlar "ordinary, individual usage" varsayar | [Ç] Sürekli ve otomatik kullanım sınır ve hesap riskini artırır |
| Veri ve eğitim | [B] Consumer §4: tercih kapatılmazsa içerik model eğitiminde kullanılabilir. Commercial: müşteri içeriğiyle eğitim yok | [Ç] Tüketici planında eğitim tercihi kapalı mı, kurucu bakmalı (hesap ayarı; kurucu işi) |
| Sorumluluk | [B] Consumer §11: üçüncü taraf fikri mülkiyet tazmini yok; tavan 6 aylık ücret ya da 100 USD. Commercial: ücretli kullanımda Anthropic fikri mülkiyet iddiasına karşı savunur; tazmin şartlı ve istisnalıdır | [Ç] Satılan üründe hak iddiası riski tüketici planında bizde. Commercial'ın tazmini de koşulsuz değildir |

## Sonuç (mimarın okuması)

1. **Bugün:** kurucunun başında olduğu, kendi işi için yapılan Claude Code kullanımı olağan kullanıma en yakın biçim. Köprü kuralı (K-024 şart 2) bu yöne de uyuyor.
2. **Gözetimsiz çalışma kapısı açılmadan önce:** gece otomasyonu yalnız resmi rutinle yapılır (GECE-1). Telefonla tetiklenen ve insan başında olmadan koşan yerel köprü ise §3(7) ve "ürünler API anahtarı kullanmalı" satırına çarpar. Gözetimsiz yürütme kararının ön koşullarına "API anahtarıyla (Commercial Terms) çalışma ya da sağlayıcıdan yazılı izin" eklenmeli. Bu, ücretli API demektir: maliyet kurucu kararıdır.
3. **İlk satıştan önce:** API zorunluluğu yok. Commercial Terms'in şartlı fikri mülkiyet tazmini ve eğitim yasağı, satılacak kod ve varlık için bir artı; tüketici planıyla üretilen işte bu riskler bizde kalır. Seçim ilk satış kartında kurucuya gelir.
4. **Hiçbir zaman:** köprü ya da abonelik başkasına hizmet olarak açılmaz.

## Avukata ya da sağlayıcıya sorulacaklar

- Kendi makinemizde, kendi işimiz için, telefondan tetiklenen `claude -p` koşusu §3(7) kapsamında mı?
- Tek kişilik işletmenin Max'i ticari amaçla kullanması "individual usage" sayılır mı?
- Tüketici planıyla üretilmiş kodun satışında Türkiye hukukunda sorumluluk ve vergi yükü.

## Öneri (karar değil)

K-030'un "ücretli yedek kapalı, yalnız iç kullanım" varsayımı sürer. Gözetimsiz çalışma ve ilk satış kararlarının kartlarına bu belge girdi olarak bağlanır. Şimdi harcama ya da ayar değişikliği önerilmiyor.
