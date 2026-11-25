# Founder OS şirket süreci: tasarım

Durum: İlyas onayladı (25 Kasım 2026), şu koşulla: sistem her şeyi sormaz, yalnız gerçekten önemli kararları sorar. "İnsan kapıları" bölümü buna göre yazıldı; ilk dilim tasarımındaki "her birleştirme insan kapısıdır" kararının yerini alır. `2026-11-25-ajan-takimi-ilk-dilim-design.md` üzerine kurulur; oradaki kararlar (köprü, ayrı koşular, insan kapıları, yalıtım) geçerlidir.

## Neden

İlk dilim tek bir özelliği fikirden birleştirmeye götürüyor ve orada duruyor. İlyas'ın istediği, mimarla (sohbetteki Claude) konuşmaya gerek kalmadan profesyonel bir uygulamanın bütün sürecini telefondan yönetmek: bir şirketteki gibi roller, sıra, kalite eşikleri ve karar noktaları belli olmalı; gereksiz token harcanmamalı.

## "Bitti" ne demek

Aşağıdaki deneme, sohbetteki mimara hiç başvurulmadan geçtiğinde Founder OS "bir uygulamayı baştan sona yürütebiliyor" sayılır:

1. İlyas telefondan bir fikir, bir tasarım yönü ve en az bir örnek görsel verir.
2. Ekip araştırır, kapsamı yazar, yol haritasını (en az 5 özellik) ve tasarım yönünü çıkarır; İlyas onaylar ya da düzeltme ister.
3. Özellikler sırayla yazılır, doğrulanır, incelenir ve kalite eşiğini geçince kendiliğinden birleşir; İlyas'a yalnız eşiği geçemeyen özellik gelir. En az bir özellikte İlyas sonradan "düzelt" der ve düzeltme yol haritasına girip yapılır.
4. Yol haritası bitince sürüm adayı çıkar: kurulabilir APK, sürüm notu, mağaza metinleri taslağı.
5. Bütün süreçte İlyas bilgisayara dokunmaz; harcanan token proje başına telefonda görünür.

Mağazaya yükleme, sosyal medya ve video bu tanımın dışında, sonraki adımdır.

## Roller

| Rol | Bir şirketteki karşılığı | Ne üretir | Araçlar |
|---|---|---|---|
| Araştırmacı | pazar araştırması | `cikti/arastirma.md` | okuma, web |
| Şef | ürün yöneticisi | `cikti/kapsam.md`: ne yapılacak, ne yapılmayacak, kime | okuma, web |
| Mimar (yeni) | teknik lider | `cikti/mimari.md` (teknik kararlar), `cikti/yol-haritasi.md` (sıralı özellik listesi), her iş için `cikti/ozellikler/<no>-<ad>/gorev.md` (görev tanımı, kabul ölçütleri, dokunulacak yerler); işin geliştirme özeti, doğrulama ve inceleme raporu da aynı klasörde durur | okuma |
| Tasarımcı (yeni, K6) | ürün tasarımcısı | `cikti/tasarim.md` (yön: renk, yazı, bileşenler), özellik başına ekran tarifi; denenirse Figma çerçeveleri | okuma; Figma ve isteğe bağlı Stitch yalnız bu rolde ve denendikten sonra; web yok (kurallar: `2026-11-26-ekip-ve-tasarimci-design.md`) |
| Geliştirici | yazılımcı | kod ve testler, `cikti/gelistirme.md` | okuma, yazma, `flutter`/`dart` |
| İnceleyici | kod inceleme | `cikti/inceleme.md` | okuma |
| Köprü (ajan değil) | CI ve sürüm yönetimi | doğrulama raporu, git işlemleri, birleştirme, sürüm derlemesi | — |
| İlyas | kurucu | kararlar | telefon |

Şef "ne"yi, mimar "nasıl ve hangi sırayla"yı, tasarımcı "nasıl görünecek"i yazar. Hiçbir rol başkasının belgesini değiştirmez; itirazını kendi çıktısına yazar.

## Süreç

**1. Keşif.** Araştırma → kapsam → **kapı: kapsam (go / no-go / düzelt)**. Bugünkü hâliyle aynı, "düzelt" eklenir.

**2. Kuruluş.** Mimar mimariyi ve yol haritasını yazar; tasarımcı (K6'dan sonra) İlyas'ın verdiği yön ve örneklerden tasarım yönünü çıkarır → **kapı: plan (onayla / düzelt)**. Telefonda yol haritası özellik listesi olarak, tasarım yönü belge olarak görünür. Tek kapıdır; ikisi birlikte onaylanır.

**3. Yapım döngüsü**, yol haritasındaki her özellik için:

1. Mimar özelliğin görev tanımını yazar (önceki özelliklerin inceleme bulgularını ve kodun güncel hâlini okuyarak).
2. Arayüzü olan özellikte tasarımcı ekran tarifini yazar (K6).
3. Geliştirici yazar.
4. Köprü doğrular (analiz, test). Kırmızıysa geliştirici hata çıktısıyla bir kez daha çalışır; yine kırmızıysa iş takılır ve İlyas'a gelir.
5. İnceleyici inceler. Kalite eşiği geçilemezse geliştirici bulgularla yeniden çalışır, köprü yeniden doğrular, inceleyici yeniden bakar; en çok iki düzeltme turu yapılır (ikincisi güçlü modelle), ondan sonra da geçilemezse iş olduğu gibi İlyas'a gelir.
6. Kalite eşiği geçildiyse köprü özelliği kendiliğinden ana dala birleştirir ve akışa "<Özellik> birleştirildi" olayını yazar. Geçilemediyse **kapı: birleştirme (birleştir / düzelt / durdur)** İlyas'a gelir.
7. Birleşince mimar yol haritasını günceller ve sıradaki özelliğe geçer.

**4. Sürüm.** Yol haritası bitince köprü sürüm derlemesini alır, mimar sürüm notunu ve bilinen eksikleri yazar, şef mağaza metinleri taslağını yazar → **kapı: sürüm**.

**Her kapıda "düzelt":** İlyas bir not yazar; aynı aşama o notla yeniden koşar. Proje durmaz. "Durdur" ayrı ve açık bir seçenektir.

**Birleşmiş özelliğe sonradan itiraz:** İlyas birleşmiş her özellik için telefondan "düzeltme iste" diyebilir; not, yol haritasının başına bir düzeltme işi olarak girer. Birleştirme geri alınmaz, üstüne düzeltilir.

**İlyas araya girebilir:** telefondan yol haritasına istek ekler ("şunu da ekle", "şunu çıkar", "önce şunu yap"). İstek mimarın sıradaki koşusunda işlenir ve yol haritası değişikliği olarak İlyas'a gösterilir; koşan iş kesilmez.

## Kalite eşiği (her özellik için)

Bir özellik ancak şunların hepsi doğruysa kendiliğinden birleşir: analiz temiz, testler yeşil, inceleyici hükmü "birleştirilebilir", inceleme bulgularında "kritik" ya da "önemli" yok, özellik görev tanımındaki dosya alanının dışına taşmamış, yeni bağımlılık eklenmemiş. Biri tutmuyorsa (iki düzeltme turundan sonra da) karar İlyas'a gelir ve neden geldiği kartta yazar. Geliştirici test kapatamaz; köprü kapatılmış testi doğrulamada yakalar.

## Hafıza

Ajanlar koşular arasında bir şey hatırlamaz; bağlam projedeki belgelerle taşınır. Mimar `cikti/kararlar.md` dosyasını tutar: verilen her teknik karar, İlyas'ın her düzeltme notu ve nedeni. Her rol kendi koşusunun başında yalnız kendisine gereken belgeleri okur (aşağıdaki tablo); bütün geçmiş hiçbir koşuya verilmez.

## Modeller ve token

İlke: pahalı model yalnız az sayıda, etkisi büyük kararda; hacimli iş orta modelde; hiçbir koşu gereğinden fazla belge okumaz.

| Rol | Model | Neden | Koşu başına okur |
|---|---|---|---|
| Araştırmacı | orta (`sonnet`) | çok sayfa okur, hacim büyük; yargı şefte | fikir |
| Şef | orta (`sonnet`) | tek belge, sınırlı girdi | fikir, araştırma |
| Mimar | en güçlü (`opus`) | az sayıda koşu; yanlış plan her özelliğe yayılır | kapsam, mimari, yol haritası, kararlar, son inceleme bulguları |
| Tasarımcı | orta (`sonnet`) | tarif ve yön; görsel üretim ayrı ücretli | kapsam, tasarım yönü, özelliğin görev tanımı |
| Geliştirici | orta (`sonnet`); aynı özellikte ikinci düzeltme turunda en güçlü | hacmin çoğu burada; zorlandığında yükseltmek her zaman güçlü modelden ucuz | görev tanımı, ekran tarifi, mimari |
| İnceleyici | en güçlü (`opus`) | bağımsız göz; girdi küçük (fark ve görev tanımı) | görev tanımı, fark, geliştirme özeti |

Model adları Claude Code'un takma adlarıdır; hangilerinin İlyas'ın planında ve makinesinde çalıştığı K5'in ilk görevinde denenir. Model K5'te rol başına köprü ayarıdır. K6'dan itibaren çalışan başına telefondan değişir (`2026-11-26-ekip-ve-tasarimci-design.md`; 26 Kasım kararı, önceki "İlyas telefondan değiştirmez" cümlesinin yerini alır).

Ek önlemler:

- **Ölçüm:** koşunun sonuç satırındaki token ve süre bilgisi işe yazılır; telefonda proje başına ve rol başına toplam görünür. Ölçmeden kısılmaz.
- **Küçük özellik:** mimar her özelliği tek geliştirici koşusuna sığacak kadar dar yazar; koşu süre sınırına takılan özellik bölünür.
- **Sınırlı tur:** doğrulama düzeltmesi 1, inceleme düzeltmesi 2 tur; sonrası İlyas'a gelir. Sonsuz döngü yok.
- **Araştırma bütçesi:** araştırmacı en çok 12 kaynak açar.
- **Tek koşu:** aynı anda bir ajan çalışır (abonelik sınırı). Paralel koşu ölçüm sonuçlarına göre ayrıca değerlendirilir.

## İnsan kapıları

İlke (İlyas, 25 Kasım): sistem her şeyi sormaz; yalnız geri alınması pahalı olan, yönü değiştiren ya da ekibin kendi çözemediği kararlar İlyas'a gelir.

| İlyas'a sorulur | Sorulmaz, bilgi olarak akışta görünür |
|---|---|
| Kapsam: go / no-go / düzelt | Aşamalar arası geçişler |
| Plan: yol haritası ve tasarım yönü | Kalite eşiğini geçen özelliğin birleştirilmesi |
| Kalite eşiğini iki düzeltme turundan sonra da geçemeyen özellik | Doğrulama ve inceleme düzeltme turları |
| Mimarın yol haritasında kapsamı değiştiren önerisi (özellik ekleme, çıkarma, teknoloji değişikliği) | Yol haritasında kapsamı değiştirmeyen yeniden sıralama |
| Yeni bağımlılık (paket) ekleme | Görev tanımı ve ekran tarifi |
| Sürüm | |
| Her dış yayın ve her harcama | |
| Ekibin takıldığı her durum (giriş düşmesi, tekrarlayan hata) | |

Beş özellikli bir uygulamada sorunsuz akışta İlyas üç karar verir: kapsam, plan, sürüm. Kendiliğinden birleştirme yalnız projenin kendi deposundaki ana dala yapılır; hiçbir şey dışarı çıkmaz ve sürüm kapısından önce İlyas her özelliğe düzeltme isteyebilir.

## Değerlendirilen yollar

1. **Sabit süreç, köprü yönetir (seçilen).** Aşama sırası ve döngüler köprüde kodlanmış kuraldır; ajanlar yalnız kendi belgelerini yazar. Öngörülebilir, sınanabilir, ucuz. Bedeli: süreci değiştirmek kod değişikliği ister.
2. **Yönetici ajan.** Güçlü bir model her adımda kimin ne yapacağına karar verir. Esnek; ama her adımda pahalı bir koşu, sırayı atlama riski ve sınanamayan davranış. İlyas'ın "sistem beni zorlasın" ilkesine ters.
3. **Hazır çok ajanlı çatı.** Hızlı başlar; ama kapılar, olay kaydı ve telefon akışı yeniden yazılır, köprünün yalıtım ve izin modeli kaybolur.

## Dilimler

| Dilim | İçerik | Bitince |
|---|---|---|
| K4 (bitti, 25 Kasım) | yeniden tasarım, ofis | ekranlar ve ofis telefonda |
| K5 (köprü) | mimar rolü, yol haritası, özellik döngüsü, düzeltme turları, kendiliğinden birleştirme, "düzelt" kapı seçeneği, istek ve düzeltme ekleme, rol başına model, token ölçümü. Plan: `docs/superpowers/plans/2026-11-26-k5-sirket-sureci-kopru.md` | çok özellikli bir uygulama köprüde baştan sona yürür |
| K5b (telefon) | plan kapısı ve yol haritası ekranı, "düzelt", düzeltme iste, kalite eşiği nedenleri, harcama görünümü, K4 cihaz kusurları; önce Figma | aynı akış telefondan yönetilir |
| K6 | ekip yönetimi (katalog, çalışan ekleme, isim, ayarlar, dinamik ofis) ve tasarımcı: proje açarken tasarım yönü ve örnek görsel, ekran tarifleri, Figma ve isteğe bağlı Stitch. Tasarım: `2026-11-26-ekip-ve-tasarimci-design.md` (onay ve makinede deneme bekliyor) | ekip telefondan yönetilir, tasarım İlyas'ın yönüyle çıkar |
| K7 | sürüm aşaması, fikir havuzunun projelere bağlanması, eski akışın kaldırılması, köprünün Windows servisi olması | "bitti" denemesi yapılır |
| sonra | mağaza yükleme, sosyal medya, video, bulut | — |

Her dilim kendi kısa planıyla, önce uçtan uca ince hâliyle yazılır. "Bitti" denemesi K7'nin son görevidir; geçmeden "baştan sona yürütebiliyor" denmez.

## Açık

- Model takma adları belgeden doğrulandı (`--model sonnet|opus|haiku|fable`; Max'te varsayılan Opus, yani bugün her rol Opus'la koşuyor). Abonelikle makinede K5 Görev 1 dener.
- K5'te bilerek olmayanlar: mimar ajanın onaylı yol haritasını değiştirme önerisi ve kapısı, "önce şunu yap" (yeniden sıralama), süre sınırına takılan işin kendiliğinden bölünmesi, yeni paketin geliştirmeden önce sorulması (birleştirme kapısında sorulur). Şefin kapsam belgesinden "İlk özellik" bölümü kalktı; ilk işi mimar tanımlar.
- Figma'nın ekransız koşuda, yalnız tasarımcı rolüne açılarak çalışıp çalışmadığı denenmedi; çalışmazsa tasarımcı yalnız yazılı ekran tarifi üretir.
- Mimar ajanın yazdığı görev tanımlarının kalitesi ilk gerçek projede görülecek; zayıfsa rol dosyası düzeltilir.
- Uzun süren projede abonelik sınırı davranışı (günde kaç özellik) ölçülmedi.
