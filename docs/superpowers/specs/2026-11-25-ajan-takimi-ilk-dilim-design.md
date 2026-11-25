# Ajan takımı, ilk dilim: tasarım

Durum: İlyas onayladı (25 Kasım 2026). Bu belge `2026-11-24-founder-os-design.md` içindeki "ajanı uygulama başlatmaz", "yalnızca localhost" ve mobildeki "internet yok" kurallarının yerini alır.

## Neden

M2 telefonda çalıştı ama akış yanlıştı: araştırmayı sistem yapmıyor, İlyas ajanla uygulama arasında kopyala-yapıştır taşıyordu. İstenen: bilgisayar başında değilken fikri vermek, işi uzman ajanların devralması, telefondan kimin ne yaptığını izlemek ve yalnız karar noktalarında onay vermek.

## Bitti ölçütü

Telefondan fikri onayla → araştırma ve kapsam kendiliğinden gelir → onayla → küçük bir özellik yazılır → inceleme raporu gelir → telefondan birleştir. Hiçbir adımda kopyala-yapıştır yok. Hedef bir hafta.

## Hedefler, hedef olmayanlar

Hedef: yukarıdaki akışın en ince hâliyle uçtan uca çalışması; her adımın olay kaydına geçmesi; köprü yeniden başlasa da işin kaybolmaması.

Bu dilimde yok, sonraki dilimlerde var (sırayla): tasarımcı ajan ve ofis görünümü; mağaza yayını; sosyal medya ve video; bulut. İlk dilimde ofis görünümünün yerini düz bir canlı akış listesi tutar (kim, ne yapıyor).

Başarısızlık sayılır: İlyas'ın onayı olmadan birleştirme, dış yayın ya da harcama; ajanın kendi iznini genişletmesi; telefonda görünmeyen bir iş.

## Parçalar

1. **Köprü servisi** (.NET, İlyas'ın Windows bilgisayarında, `bridge/`). Telefondan gelen işi kuyruğa alır, `claude -p` ile koşuyu başlatır, olayları toplar, durumu SSE ile telefona akıtır, kapıda bekler. Durum SQLite'ta. Erişim yalnız Tailscale ağı üzerinden, ayrıca istek başına belirteç.
2. **Takım**: şef, araştırmacı, geliştirici, inceleyici (salt okunur). Değişmez kurallar dosyası ve rol dosyaları `bridge/roles/` altında. Yeni proje klasörü şablon depodan açılır.
3. **Founder OS mobil**: Projeler ekranı, canlı akış, onay düğmeleri. "Ajana ver / panodan yapıştır" akışının yerini köprü alır.

## Kararlar

| Karar | Kimin | Neden |
|---|---|---|
| Ajanlar şimdilik İlyas'ın bilgisayarında, Claude Max aboneliğiyle; köprü .NET | İlyas | Elindeki plan ve bildiği dil |
| Her aşama ayrı bir koşu; köprü kapıda bekler | Mimar | Onay beklerken açık oturum tutulmaz; yeniden başlatmada iş kaybolmaz |
| Aynı anda tek koşu | Mimar | Abonelik sınırı ve aynı klasörde çakışma riski |
| Olay kaynağı koşunun `stream-json` çıktısı; hook yalnız bu çıktı yetmezse | Mimar | Hedef projeye ayar dosyası koymadan çalışır; alt ajan iletileri `parent_tool_use_id` ile ayrılır. Onaylanan özette "hook" yazıyordu; ilk gün denemesi ikisini de dener |
| `--bare` kullanılmaz | Mimar | Belgelere göre bare kip abonelik girişini okumaz, API anahtarı ister |
| Araştırmacı ve inceleyici dosya yazamaz; çıktıyı köprü dosyaya yazar | Mimar | Salt okunur rol gerçekten salt okunur kalır |
| Geliştirici ayrı dalda çalışır; birleştirmeyi yalnız köprü, İlyas'ın onayıyla yapar | Mimar | Birleştirme bir insan kapısı |

İnsan kapıları: go/kapsam, tasarım yönü, birleştirme, mağaza, her dış yayın, harcama. Bu dilimde ilk ikisi yerine go/kapsam ve birleştirme çalışır.

## Değerlendirilen yollar

1. **Kendi köprümüz + `claude -p` (seçilen).** Telefon akışına ve kapılara tam oturur; her aşama ayrı süreç olduğu için dayanıklı. Bedeli: köprüyü yazmak.
2. **Hazır ajan-ofisi depolarını çatallamak** (`selmakcby/ajan-ofisi`, `sarp07/Ajan-Ofisi`). Hızlı başlar ve ofis görünümü hazır gelir; ama masaüstü odaklı, Founder OS'un kapılarını ve olay kaydını bilmez. İlham olarak kalır.
3. **Agent SDK ile tek uzun oturum.** Onay geri çağrıları ve daha zengin olaylar verir; ama abonelikle kullanımı ve Windows'ta uzun oturum kararlılığı belirsiz, onay beklerken süreç açık kalır.

## İlk gün denemesi

Araç bilgileri İlyas'ın makinesinde doğrulanmadı. Köprüden önce atılabilir bir deneme yapılır: `claude -p` abonelikle çalışıyor mu, .NET'ten başlatılıp çıktısı satır satır okunabiliyor mu, Türkçe karakterler bozulmuyor mu, alt ajan iletileri ayrılabiliyor mu. İlk ikisi tutmazsa iş durur ve tasarım yeniden ele alınır.

## Planlar

Üç kısa plan, sırayla; her biri kendi başına çalışan bir şey bırakır:

- **K1** köprü çekirdeği: deneme, kuyruk, tek aşama (araştırma), olay akışı, karar ucu. `curl` ile uçtan uca.
- **K2** takım ve aşamalar: şef, geliştirici, inceleyici; şablon depo; aşama zinciri ve birleştirme kapısı.
- **K3** mobil: Projeler, canlı akış, onay düğmeleri; eski "Ajana ver" akışının kaldırılması.

K2 ve K3 planları K1'in deneme sonuçları görülünce yazılır.

## Uygulayana bırakılan

.NET sürümü (makinedeki en yeni LTS), SSE'nin nasıl yazılacağı, SQLite erişim biçimi, test yardımcıları.
