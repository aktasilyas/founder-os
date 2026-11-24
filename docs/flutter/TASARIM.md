# Founder OS mobil: tasarım devri

24 Kasım 2026 · Yazan: mimar · Kaynak: Figma, [Founder OS — Mobil](https://www.figma.com/design/mKBkVjVj1L3Snc8WACw0YW), sayfa `Mobil v1`.

Tek kaynak Figma'dır. Bu dosya, değerler kodda aranmadan bulunsun diye özetler; çelişki olursa Figma geçerlidir ve çelişki rapora yazılır.

## Ekranlar

Çerçeve adları Figma'daki adlarla aynıdır. Ekran boyutu 390 × 844; adında "tam görünüm" geçen ya da içeriği uzun olan çerçeveler kaydırmayı göstermek için daha uzundur.

**A · Fikir kapısı**

| Çerçeve | Not |
|---|---|
| A1 · Fikirler | Üç sayaç, araştırmadaki fikrin odak kartı, havuz kartları. Kartta açıklama tek satır |
| A2 · Fikir yakala | Alt sayfa. Her sekmeden yakalama düğmesiyle açılır |
| A3 · Fikir detayı (havuzda) | Bekleme kutusu, önem seçimi, geçmiş |
| A4 · Kural anı (24 saat) | Kural sayfası kalıbının gerekçe alanı açık hali |
| A5 · Fikir detayı (araştırmada) | Üç adımlı rehber: ajana ver, ajan araştırsın, içe aktar |
| A6 · Araştırma dosyasını içe aktar | Alt sayfa. Hata durumu çizildi; başarı doğrudan A7'ye gider |
| A7 · Fikir detayı (dosya geldi) | Özet, rakipler, satır bağlantıları; ajanın önerisi kartın sonunda ve nötr |
| A8 · Araştırma dosyası (tam görünüm) | Uzun kaydırma; eylem çubuğu sabit. Sıra: özet, sorun, talep, rakipler, şikâyetler, düzenleme (altında "Hukuki görüş değildir" notu), trendler ("zayıf sinyal" etiketiyle), platform, riskler, açık sorular, ajanın önerisi, arama kaydı |
| A9 · Karar ver | Go, No-go, Park; gerekçe boş başlar |
| A10 · Fikirler (karara bağlanan) | Süzgeç ve karar kartları. A1'deki "Karar" sayacından açılır |

**B · Proje ve Bugün**

| Çerçeve | Not |
|---|---|
| B1 · Proje başlat | Şablon seçimi ve fazlar |
| B2 · Bugün | Dönüş özeti, aktif projeler ve tek sıradaki iş, fikir kapısı özeti, istisna sayacı |
| B3 · Adım detayı | Bitiş kriterleri, kanıtlar |
| B4 · Kanıt ekle | Alt sayfa |
| B5 · Projeler | Aktif ve duraklatılan projeler; mevcut projeyi içeri alma |
| B6 · Plan | Fazlar ve adımlar; proje içinde Plan ve Kararlar sekmeleri |
| B7 · Kararlar | Karar günlüğü; "gözden geçir" uyarısı |
| B8 · Ajana devir | Devir paketi önizlemesi |

**C · Diğer**

| Çerçeve | Not |
|---|---|
| C1 · İlk açılış (boş durum) | Tek eylem |
| C2 · Kural sayfaları (K1, K2, K3, K5) | Dört kural sayfası yan yana; telefon çerçevesi değil, pano |
| C3 · Ayarlar | Kurallar (salt okunur), istisnalar, yedek, sürüm |

Ayrıca: `Bileşenler` (yerel bileşenler) ve `Temeller` (renk, yazı, köşe, boşluk, gölge).

Alt gezinme: Bugün, Fikirler, yakalama düğmesi, Projeler, Ayarlar.

## Renk

Figma'da `Renk` değişken koleksiyonu, tek mod (`Açık`). Kodda `ThemeExtension`; elle yazılmış renk olmaz.

| Değişken | Değer | Kullanım |
|---|---|---|
| `zemin/tuval` | `#E3E7F8` | Yalnızca Figma tuvali; uygulamada yok |
| `zemin/sayfa` | `#F3F5FC` | Ekran zemini |
| `zemin/kart` | `#FFFFFF` | Kart, alt sayfa, alt gezinme |
| `zemin/alan` | `#EEF1FA` | Giriş alanı, ikincil düğme, nötr kutu |
| `metin/ana` | `#1E2340` | Başlık ve gövde |
| `metin/ikincil` | `#4F5576` | Açıklama |
| `metin/soluk` | `#666C8E` | Küçük etiket, zaman, yer tutucu, pasif gezinme |
| `cizgi` | `#E4E8F5` | Ayraç, kenarlık, boş önem noktası |
| `vurgu/ana` | `#5868E0` | Birincil düğme, yakalama düğmesi, seçili kenarlık |
| `vurgu/ana-koyu` | `#4F5FD0` | Bağlantı metni, etkin gezinme |
| `vurgu/ters` | `#FFFFFF` | Vurgu üstündeki metin |
| `durum/arastirma-zemin`, `-metin` | `#E8E5FF`, `#5A4AD1` | Araştırmada; ajan etiketi; seçili seçenek |
| `durum/havuz-zemin`, `-metin` | `#DCF0FA`, `#1F6A90` | Havuzda; sayaç; faz etiketi; kaynak alan adı; bilgi kutusu |
| `durum/go-zemin`, `-metin` | `#DAF5EA`, `#17714F` | Go; tamamlanan kriter |
| `durum/ret-zemin`, `-metin` | `#FDE6E2`, `#A8443A` | No-go; doğrulama hatası; "zorunlu"; kanıtsızlık uyarısı |
| `durum/bekleme-zemin`, `-metin` | `#FFF0D6`, `#8A590B` | Bekleme; park; kural sayfası; istisna; "gözden geçir" |

Kontrast (24 Kasım'da ölçüldü, WCAG AA için 4,5:1): beyaz / `vurgu/ana` 4,70 · `metin/ikincil` / kart 7,26 · `metin/soluk` / kart 5,12, sayfa 4,70, alan 4,54 · durum çiftleri: araştırma 5,12, havuz 5,08, go 5,19, ret 4,95, bekleme 5,32 · `vurgu/ana-koyu` / kart 5,41.

Renk tek başına anlam taşımaz: her durum etiketi metinlidir.

## Yazı

Plus Jakarta Sans (OFL), uygulamaya gömülü. Bitişik harfler kapalı.

| Stil | Ağırlık | Boyut / satır |
|---|---|---|
| Başlık XL (ekran başlığı) | Bold | 22 / 28 |
| Başlık L (detay başlığı) | Bold | 20 / 28 |
| Başlık M (alt sayfa, sıradaki iş) | Bold | 18 / 24 |
| Odak kartı başlığı | SemiBold | 17 / 24 |
| Kart başlığı, bölüm başlığı | SemiBold | 15 / 21 |
| Gövde, düğme (SemiBold) | Regular | 14 / 20 |
| Gövde küçük | Regular | 13 / 19 |
| Etiket | SemiBold | 12 / 16 |
| Küçük etiket (çip) | SemiBold | 11 / 14 |
| Gezinme | Medium | 10 / 12 |

## Köşe, boşluk, gölge

| Ne | Değer |
|---|---|
| Köşe | 14 alan ve seçenek · 16 düğme · 18-20 liste kartı ve bilgi kutusu · 24 kart · 26 alt gezinme · 28 eylem çubuğu ve kural sayfası · 32 alt sayfanın üst köşeleri · tam yuvarlak etiket |
| Ekran kenar boşluğu | 20 |
| Kart iç boşluğu | 18 (liste kartında 16) |
| Bölümler arası | 20; bölüm başlığı ile içeriği arası 10; kart içi 12 |
| Düğme | Yükseklik 48, yatay iç boşluk 18 |
| Alt gezinme | Yükseklik 68; kenardan 16, alttan 18; yakalama düğmesi 50 |
| Gölge: kart | y 4, bulanıklık 14, `#1F2440` %5 |
| Gölge: odak kartı, alt gezinme | y 10, bulanıklık 28, %9 |
| Gölge: alt sayfa, eylem çubuğu | y −8, bulanıklık 28, %10 |

Aralık, köşe ve gölge değerleri `presentation/theme/` içinde sabit olur; ekranlarda sayı yazılmaz.

## Hareket

Yalnızca bir durum değişikliğini gösterirken: alt sayfanın açılması, kartın durum değiştirmesi, hata kutusunun belirmesi, listeden detaya geçiş. 200 ms, ease-out. Sistem "hareketi azalt" diyorsa süre sıfır. Süsleme animasyonu yok.

## Bileşenler

| Figma | Kullanım |
|---|---|
| `Etiket` | Durum, sayaç, kaynak alan adı. Ton: araştırma, havuz, go, ret, bekleme |
| `Düğme / Birincil`, `Düğme / İkincil` | İkincilin uyarı tonu (bekleme renkleri) "Gerekçeyle aş" içindir |
| `Fikir kartı` | Başlık, tek satır açıklama, önem noktaları, bekleme etiketi |
| `Alt gezinme` | Etkin sekme `vurgu/ana-koyu` ve SemiBold |
| Önem noktaları | Üç nokta; dolu `metin/ana`, boş `cizgi`. Ekran okuyucuda "Önem: düşük, orta, yüksek" |
| Kural sayfası | Simge kutusu, kural kodu, başlık, neden, ilgili öğe, eylemler. "Gerekçeyle aş" seçilince gerekçe alanı açılır; boşken düğme pasif |
| Bilgi satırı | Tonlu kutu, simge, tek cümle |
| Seçenek kutuları | Önem, karar, kanıt türü, içe aktarma kaynağı |

Simgeler Lucide çizimleridir. Flutter tarafında hangi simge paketinin kullanılacağı M1 planında seçilir ve paket kuralına göre onaylanır.

## Davranış notları

- **Ajanın önerisi karar vermez.** Dosyada özetten ve kanıttan sonra, nötr renkte gösterilir. Karar ekranında gerekçe boş başlar.
- Yakalama hiçbir kuralla engellenmez.
- Kural engeli olan düğme pasif olmaz; dokununca kural sayfası açılır.
- Kaynak alan adına dokununca adres dış tarayıcıda açılır; uzun basınca kopyalanır.
- Örnek metinler gerçek araştırma değildir.

## Çizilmedi, kalıptan türetilir

Bu durumlar için ayrı çerçeve yok; adı geçen kalıpla yazılır ve "çizilmemiş ekran" sayılmaz.

| Durum | Kalıp |
|---|---|
| Park seçilince "Yeniden bak" tarih alanı (A9) | Alan |
| Dosyayı reddetme gerekçesi (A7, A8) | Kural sayfası: başlık, gerekçe alanı, iki düğme |
| Karara bağlanan fikri havuza geri alma (A10) | Kural sayfası, gerekçe zorunlu |
| Projeyi duraklatma ve devam ettirme (B5) | Kural sayfası, gerekçe zorunlu |
| Adımı atlama ve bloklama (B3) | Kural sayfası, gerekçe zorunlu |
| Kanıtsız kapatma (K6) | Kural sayfası (C2 kalıbı) |
| Yedekten geri yükleme onayı (C3) | Kural sayfası, ret tonu |
| Bayat durum ve beklenmeyen hata | Tek satırlık uyarı ve yenileme eylemi |
| Araştırmadaki fikrin detayı, M1 (dosya kartı M2'de gelir) | A3: bekleme kutusu yok, birincil eylem "Karar ver" |
| Karara bağlanan fikrin detayı (A10'dan) | A3 düzeni, salt okunur; üstte karar kartı (karar etiketi, gerekçe, reddedilen alternatif, yeniden bakma tarihi); "Havuza geri al" |
| Henüz hazır olmayan sekme (M1'de Bugün, Projeler, Ayarlar) | Bilgi satırı, tek cümle |

## Metin farkları

A3'teki "Havuza bugün 20:05'te girdi" kodda "Havuza girdi: bugün 20:05" olur. Saatten sonra gelen ek (-te, -de, -da) sayının okunuşuna göre değişir; ek hatasız üretilemiyorsa cümle eke ihtiyaç duymayacak biçimde yazılır.

## Figma'ya özgü

Örnek metinlerde "fi" arasına sıfır genişlikli ayırıcı (U+200C) kondu, çünkü Figma'da bitişik harf betikle kapatılamıyor. Kodda bu karakter kullanılmaz; yazı stili bitişik harfi kapatır.
