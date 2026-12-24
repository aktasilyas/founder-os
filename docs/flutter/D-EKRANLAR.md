# D ekranları: köprü ve ofis (yeniden tasarım)

İlyas onayladı (25 Kasım 2026). `K3-EKRANLAR.md`'nin yerini alır; orada olup burada anılmayan davranışlar (hata eşlemeleri, çift dokunma koruması, yeniden bağlanma şeridi, kimlik türetme, sınır sayfası) aynen geçerlidir.

**Kaynak Figma'dır:** dosya `mKBkVjVj1L3Snc8WACw0YW`, bölüm `D · Köprü ve ofis` (`34:509`). Görüntüler `docs/flutter/ekranlar/d/` altında (390 × 844, 1x); çelişkide görüntü geçerlidir, bu belge görüntüde okunmayan ölçüleri, türetme kurallarını ve durumları verir. Yalnız mevcut tema değerleri kullanılır; yeni renk yoktur.

| Çerçeve | Düğüm | Görüntü | Uygulamadaki yeri |
|---|---|---|---|
| D1 Bugün (ofis) | `34:510` | `D1-bugun-ofis.png` | `/bugun` (şu an `NotReadyScreen`) |
| D2 Projeler | `36:576` | `D2-projeler.png` | `/projeler` |
| D3 Proje, çalışıyor | `37:612` | `D3-proje-calisiyor.png` | `/proje/:id` |
| D4 Proje, kapsam kararı | `37:3155` | `D4-proje-kapsam-karari.png` | `/proje/:id` |
| D5 Proje, birleştirme kararı | `38:607` | `D5-proje-birlestirme-karari.png` | `/proje/:id` |
| D6 Proje, takıldı | `38:1514` | `D6-proje-takildi.png` | `/proje/:id` |
| D7 Belge | `38:1844` | `D7-belge.png` | `/proje/:id/belge` |
| D8 Yeni proje | `39:618` | `D8-yeni-proje.png` | alt sayfa |
| D9 Ayarlar | `39:2382` | `D9-ayarlar.png` | `/ayarlar` |
| D10 Tüm adımlar | `39:2451` | `D10-tum-adimlar.png` | `/proje/:id/adimlar` |

## Ortak ölçüler

Sayfa iç boşluğu yatay 20, üst 8; bölümler arası 14 (D1'de 16). Kart: zemin `bgCard`, köşe 20 (ofis ve karar kartı 24), gölge mevcut kart gölgesi, iç boşluk 16 (karar kartı 18). Başlık 22/28 Bold; bölüm başlığı 15/20 SemiBold; kart başlığı 16/22 SemiBold; gövde 13/18; alt yazı 11/14 `textMuted`. Etiket mevcut `StatusTag`. Düğmeler mevcut birincil ve ikincil düğme. Alt eylem çubuğu A3'teki çubukla aynı (üst köşeler 28, iç boşluk 14/20/28/20, iki düğme eşit genişlikte, aralık 10).

## Aşama çubuğu (`StageSegments`)

Altı eşit parça, yükseklik 6, aralık 4, tam yuvarlak. Sıra: Araştırma, Kapsam, Geliştirme, Doğrulama, İnceleme, Birleştirme. `current` = projenin son işinin aşama sırası (0-5), `done` = `current`.

| Evre | Tamamlanan parçalar | Geçerli parça | Kalanlar |
|---|---|---|---|
| `working` | `accent` | `statusResearchFg`, %55 saydamlık | `bgField` |
| `awaitingDecision` | `accent` | `statusHoldFg`, %55 | `bgField` |
| `failed`, `stopped` | `accent` | `statusNoGoFg`, %55 | `bgField` |
| `merged` | altısı da `accent` | — | — |

Altındaki yazı: `"<current+1>/6 · <Aşama>"`; birleştirilmişte `"6/6 · Birleştirme"`. Ekran okuyucu etiketi: "Aşama 3/6: Geliştirme".

## Etiket metinleri

| Evre | Listede (D1, D2) | Detayda (D3-D6) | Ton |
|---|---|---|---|
| `working` | aşamanın adı ("Geliştirme") | "<Aşama> sürüyor" | `research` |
| `awaitingDecision` | "Kapsam kararı" / "Birleştirme kararı" | "Kararını bekliyor" | `hold` |
| `failed` | "Takıldı" | "Takıldı" | `noGo` |
| `stopped` | "Durduruldu" | "Durduruldu" | `neutral` |
| `merged` | "Birleştirildi" | "Birleştirildi" | `go` |

## Avatarlar (`AgentAvatar`)

Daire; görseller `assets/office/avatar_<rol>.png`. Zemin: araştırmacı `statusPoolBg`, şef `statusResearchBg`, geliştirici `statusHoldBg`, inceleyici `statusGoBg`. Köprü: `bgField` üstünde "K" (`textSecondary`, Bold). Kullanıcı: `statusResearchBg` üstünde baş harfler (Fikirler ekranındaki profil dairesiyle aynı kaynak). Bilinmeyen ajan: `bgField` üstünde adın ilk harfi. Boyutlar: 22 (D10), 24 (D2), 28 (akış ve belge satırı), 32 (karar satırı, D7), 40 (takım), 44 ("Şu an"). Ekran okuyucuda rolün adı.

## İnsan diliyle etkinlik (`activityText`)

Köprü olayının metni ekranda ham gösterilmez; saf bir fonksiyon çevirir. `ajan` ekranda avatar olarak durduğu için cümle öznesiz yazılır.

| Olay | Metin |
|---|---|
| `tool` `WebSearch: <sorgu>` | "Web'de arama yaptı: <sorgu>" |
| `tool` `WebFetch: <adres>` | "Sayfa okudu: <alan adı>" |
| `tool` `Read: <yol>` | "<dosya adı> dosyasını okudu" |
| `tool` `Write: <yol>` | "<dosya adı> dosyasını yazdı" |
| `tool` `Edit: <yol>` | "<dosya adı> dosyasını düzenledi" |
| `tool` `Glob: …`, `Grep: …` | "Dosyalarda arama yaptı" |
| `tool` komut `flutter test…` | "Testleri çalıştırdı" |
| `tool` komut `flutter analyze…` | "Kodu denetledi" |
| `tool` komut `flutter create…` | "Flutter projesini kurdu" |
| `tool` komut `flutter pub…` | "Paketleri indirdi" |
| `tool` komut `dart format…` | "Kodu biçimlendirdi" |
| `tool` diğer komut | "Komut çalıştırdı: <ilk 40 karakter>" |
| `tool` `Reddedildi: <araç>` | "Bir komut reddedildi: <araç>" (soluk) |
| `tool` `kopru` doğrulama satırı (`flutter test: geçti` vb.) | "Testler geçti" / "Testler başarısız" / "Kod denetimi temiz" / "Kod denetimi başarısız" / "Paketler indirildi" |
| `result` | "<Aşama>yı bitirdi" biçiminde: "Araştırmayı bitirdi", "Kapsamı yazdı", "Geliştirmeyi bitirdi", "İncelemeyi bitirdi" (belgeye götürür) |
| `gate` | "Kararını bekliyor: kapsam" / "…: birleştirme" |
| `status` kullanıcı kararı | "Kapsamı onayladın", "Kapsamı reddettin", "Birleştirmeyi onayladın", "Birleştirmeyi reddettin" |
| `status` diğer | köprünün metni aynen |
| `message` | iletinin ilk satırı (belgeye götürür) |
| `error` | köprünün metninin ilk satırı (ret tonu) |
| tanınmayan | köprünün metni aynen |

Koşan işin son `tool` olayı şimdiki zamanla yazılır ("Testleri çalıştırıyor", "note_list_test.dart dosyasını yazıyor"): aynı tablo, `-dı/-di` yerine `-yor`. Zaman: bugünse `HH:mm`, koşan işin son olayıysa "şimdi".

## Belge özeti (`DocSummary`)

Karar kartı belgeyi açtırmadan özet verir; özet rol dosyalarının zorunlu kıldığı başlıklardan saf bir fonksiyonla çıkarılır. Başlık bulunamazsa o parça gösterilmez, kart yine çalışır.

- **Kapsam (D4):** öneri = `## Öneri` altındaki "Öneri: go | no-go | belirsiz" → etiket "Go" (`go`), "No-go" (`noGo`), "Belirsiz" (`hold`). Madde listesi = `## v1 kapsamı` altındaki ilk 3 madde (tek satır, taşarsa üç nokta). Alt satır = "İlk yazılacak: " + `## İlk özellik` altındaki ilk dolu satır (en çok 80 karakter).
- **Birleştirme (D5):** hüküm = `## Hüküm` → "Birleştirilebilir" (`go`) / "Düzeltme gerekli" (`hold`). Doğrulama satırı = son `verify` işi: bitti → "Geçti" (`go`), yok ya da koşulmadı → "Koşulmadı" (`hold`). "Yazılan" kutusu = geliştirme belgesindeki `## Yapılan` altından ilk 3 madde ya da satır. Bulgu satırı = inceleme belgesindeki `## Bulgular` "Bulgu yok" değilse "Bulgu: <ilk satır>" (`statusHoldFg`).
- Belgeler listesi (D4, D5): o projede sonucu olan her aşama için bir satır; ad "Araştırma dosyası", "Kapsam belgesi", "Geliştirme özeti", "Doğrulama raporu", "İnceleme raporu"; alt yazı yazarın rolü ve saati.

## D1 Bugün (ofis)

Üstte tarih (12/16 `textSecondary`) ve "Bugün"; sağda "Aktif n/2" etiketi (n = evresi `working`, `awaitingDecision` ya da `failed` olan proje sayısı; 2 köprünün `/api/health` yanıtındaki `activeProjectLimit`).

**Ofis kartı.** Kart genişliği W; sahne W × 0,817 W (350 × 286), zemin `bgPage`, taşan kırpılır. Parçalar `assets/office/`:

- `oda.png` (1170 × 1400): genişlik 0,9026 W, sol 0,0486 W, üst −0,12 W.
- Karakter (her poz 512 × 640): genişlik 0,288 W. Yer, karakter görselinin yatay ortası ve yüksekliğinin %86'sı (ayakların bastığı çizgi) ile verilir, W'nin kesri olarak:

| Yer | Rol | x | y |
|---|---|---|---|
| 1 | araştırmacı | 0,394 | 0,480 |
| 2 | şef | 0,663 | 0,571 |
| 3 | geliştirici | 0,337 | 0,663 |
| 4 | inceleyici | 0,611 | 0,760 |

  Çizim sırası y'ye göre (arkadaki önce). Yerler tek bir listede durur (`OfficeLayout.slots`); yeni rol yeni satırdır.
- Balon: `bgCard`, tam yuvarlak, kart gölgesi, iç boşluk 5/10, metin 11/14 SemiBold `statusResearchFg`, tek satır, en çok 0,45 W; karakterin başının üstünde ortalı, sahne içinde kalacak biçimde kaydırılır.

**Odak proje:** evresi `working` olan; yoksa en son olayı olan `awaitingDecision`; yoksa `failed`; yoksa yok. Pozlar odak projede rolün aşamasındaki son işe göre (araştırmacı `research`, şef `scope`, geliştirici `develop`, inceleyici `review`):

| Rolün son işi | Poz | Balon |
|---|---|---|
| `running` | `calisiyor` | şimdiki zamanlı son etkinlik |
| `waitingGate` | `bekliyor` | "Kararını bekliyorum" |
| `failed`, `cancelled` | `takildi` | yok |
| `done`, `approved`, `rejected`, `queued`, iş yok, odak proje yok | `bitti` | yok |

Poz değişimi `AppMotion.standard` ile çapraz geçiş. Çalışan karakter 2 dp dikey, 1200 ms'lik yumuşak bir döngüyle hareket eder; `disableAnimations` doğruysa durur (§15.7).

**Durum satırı** (sahnenin altında, iç boşluk 14/16; nokta 10 dp):

| Durum | Nokta | Başlık | Alt yazı |
|---|---|---|---|
| ajan çalışıyor | `statusGoFg` | "<Rol> çalışıyor" | "<Proje> · <şimdiki etkinlik>" |
| köprü çalışıyor (`verify`, `merge`) | `statusGoFg` | "Köprü çalışıyor" | "<Proje> · <etkinlik>" |
| karar bekleniyor | `statusHoldFg` | "<Rol> kararını bekliyor" | "<Proje> · Kapsam kararı" / "… · Birleştirme kararı" |
| takıldı | `statusNoGoFg` | "Ekip takıldı" | "<Proje> · <hatanın ilk satırı>" |
| odak yok | `textMuted` | "Ekip boşta" | "Yeni bir proje ver, araştırmacı başlasın." |

Karta dokununca odak projenin detayı açılır (odak yoksa Projeler).

**Onaylı (F1 karar kuyruğu, #364):** Kurucu onayı: 22 Aralık 2026 (#374'teki kurucu yorumu: "D1 ekran taslaklarını onaylıyorum"). Uygulayan işler: #385 ve #374.

**Senden beklenen:** kurucunun kararını ya da seçimini bekleyen her proje için bir kart; proje başına en çok bir kalem (projenin son işi ya kapıdadır ya düşmüştür). Kaynak: `docs/teknik/f1-karar-kuyrugu.md` 3. ve 4. bölüm. Kalemler:

- K1 kapsam kapısı, K2 plan kapısı, K3 birleştirme kapısı (maddesiz inceleme), K4 kalite eşiği kapısı (maddeli incelemede eşik geçmedi), K5 düşen iş, K6 durdurulan iş.
- K7 (takılan iş) ve K8 (politika istisnası isteği) kuyrukta yoktur; verileri yoktur ve veri doğduğunda ayrı işle eklenir.

Sıra:

1. Önce kapı kalemleri (K1–K4), sonra düşen ve durdurulan (K5, K6).
2. Grup içinde en uzun bekleyen önce. Bekleme başlangıcı projenin son işinin `updatedAt`'ıdır (kapıya ya da düşmeye geçtiği an); ayrıntı okunamadıysa projenin `lastEventAt`'ı, o da yoksa `createdAt`.
3. Eşitlikte proje kimliği (artan).
4. Arşivli proje kuyruğa girmez.

Bölüm başlığı değişmez: "Senden beklenen" ve kalem sayısı. Kalem yoksa bölüm gösterilmez. Ayrı "Karar kuyruğu" ekranı yoktur; kuyruk bu bölümdür.

Kalem başına kart metni:

| Kalem | Etiket (ton) | Cümle | Düğme → hedef |
|---|---|---|---|
| K1 Kapsam | "Kapsam kararı" (`hold`; `app_tr.arb:1698`) | "Şef kapsamı yazdı ve “<öneri>” öneriyor." ya da öneri okunamazsa "Şef kapsamı yazdı." (bugünkü cümle) | "Kararı ver" → proje detayı |
| K2 Plan | "Plan kararı" (`hold`; `app_tr.arb:2133`) | "Mimar · Planı yazdı" (bugünkü cümle, `pending_decision_card.dart:30-31`) | "Kararı ver" → proje detayı |
| K3 Birleştirme | "Birleştirme kararı" (`hold`; `app_tr.arb:1702`) | "İnceleyici incelemeyi yazdı ve “<öneri>” öneriyor." ya da "İnceleyici incelemeyi yazdı." (bugünkü cümle) | "Kararı ver" → proje detayı |
| K4 Kalite eşiği | "Birleştirme kararı" (`hold`) | "Kalite eşiği geçmedi: <ilk neden>." Neden yoksa "Kalite eşiği geçmedi." (yeni metin) | "Kararı ver" → proje detayı |
| K5 Düşen | "Takıldı" (`noGo`; `app_tr.arb:1323`) | "<Rol> takıldı: <hatanın ilk satırı>." Hata yoksa "<Rol> takıldı." (yeni metin) | "Ne yapacağını seç" → proje detayı |
| K6 Durdurulan | "Takıldı" (`noGo`) | "İşi durdurdun. Yeniden başlatabilir ya da arşivleyebilirsin." (yeni metin) | "Ne yapacağını seç" → proje detayı |

Her kartın ikinci satırı göreli zamandır ("3 dk önce"), bekleme başlangıcından. Ekran okuyucu etiketi: "<Proje adı>, <etiket>, <cümle>, <göreli zaman>". Etiket tonları "Etiket metinleri" tablosuyla aynıdır; durdurulan işin projesi de `failed` evresindedir, etiketi bu yüzden "Takıldı"dır.

Kartta karar verilmez. Karar ve yeniden deneme proje detayındaki mevcut eylemlerle (D4–D6) yapılır; kuyruk hiçbir kalemi kendisi kapatmaz (K7 ürün kuralı: ajan önerir, kurucu karar verir).

Ölçüler "Ortak ölçüler"dendir: D1'de bölümler arası 16; kart zemini `bgCard`, köşe 24 ve iç boşluk 18 (karar kartı); kart başlığı 16/22 SemiBold, gövde 13/18, alt yazı 11/14 `textMuted`. Etiket mevcut `StatusTag`, düğme mevcut birincil düğme. Kapı kalemleri mevcut karar kartını aynen kullanır; düşen ve durdurulan aynı kart iskeletini kullanır. Yeni ölçü, renk, bileşen ya da animasyon yoktur.

Tasarım kaydı 6. bölümdeki açık sorular önerilen yanıtla uygulanır: veri mevcut iki uçla okunur (`GET /api/projects` ve kalem başına `GET /api/projects/{id}`; tek uç K8 ile açılır); K6 kuyruktadır; kuyruk boşken bölüm gösterilmez; ayrı ekran yoktur; K7 için süre bekçisi yazılmaz.

**Onaylı (F1 günlük plan, #372):** Kurucu onayı: 22 Aralık 2026 (#374'teki kurucu yorumu: "D1 ekran taslaklarını onaylıyorum"). Uygulayan işler: #391 ve #393.

**Bugünün planı:** ekibin bugün kurucu kararı beklemeden yürüttüğü ve yürüteceği işlerin sıralı listesi. Kaynak: `docs/teknik/f1-gunluk-plan.md` 3. ve 4. bölüm. Yeri "Senden beklenen"in hemen altıdır; ayrı ekran yoktur. D1 sırası: ofis, "Son 24 saat", "Senden beklenen", "Bugünün planı", "Hedefler".

Geçiş bitti: "Aktif projeler" küçük kartlarının yerini plan bölümü aldı (#391).

Plana evresi `working` olan arşivsiz projeler girer; proje başına en çok bir kalem. Karar bekleyen, düşen ve durdurulan projeler plana girmez.

Sıra:

1. Önce koşan iş, sonra sıradaki iş, sonra ara an (ayrıntısı okunamayan proje de ara an sayılır).
2. Grup içinde zamanı eski olan önce: koşan ve sıradakinde projenin son işinin `createdAt`'ı; ara anda projenin `lastEventAt`'ı, o yoksa `createdAt`. Koşan işin zaman alanı tasarım kaydına bilinçli ektir (`mobile/lib/domain/team/daily_plan.dart`).
3. Eşitlikte proje kimliği (artan).

Sınır 5 kalemdir; fazlası için listenin altında tek satır: "+<k> proje daha" → Projeler (D2). Kalem yoksa bölüm gösterilmez.

Bölüm başlığı: "Bugünün planı" ve kalem sayısı.

Kalem başına kart metni:

| Kalem | Etiket (ton) | Cümle | İkinci satır |
|---|---|---|---|
| P1 koşan, ajan aşaması | aşamanın adı (`research`) | "<Rol> çalışıyor: <süren madde>." Süren madde yoksa "<Rol> çalışıyor." (yeni metin) | P4 satırı |
| P1 koşan, köprü aşaması (doğrulama, birleştirme) | aşamanın adı (`research`) | "Köprü çalışıyor: <süren madde>." Süren madde yoksa "Köprü çalışıyor." | P4 satırı |
| P2 sıradaki | "Sırada" (`neutral`) | "Önceki iş bitince <rol> başlar." (yeni metin) Sıradaki iş doğrulama ya da birleştirme aşamasındaysa "Önceki iş bitince köprü başlar." (yeni metin) | P4 satırı |
| P3 ara an ya da ayrıntısız | aşamanın adı (`research`) | "<Aşama> sürüyor." | P4 satırı |

Rol, aşamadan bugünkü eşlemeyle çıkar (`mobile/lib/domain/team/office_state.dart` `_roleOf`). Doğrulama ve birleştirmede rol yoktur; P2'nin "köprü" cümlesi bu yüzden tasarım kaydına bilinçli ektir.

P4 satırı: yol haritası varsa "<birleşen>/<toplam> iş birleşti"; ayrıntıda bekleyen madde varsa sonuna " · Sırada: <ilk bekleyen maddenin başlığı>" eklenir. Yol haritası yoksa ikinci satır yoktur.

Karta dokununca proje detayı açılır; kartta düğme yoktur. Ekran okuyucu etiketi: "<Proje adı>, <etiket>, <cümle>, <ikinci satır>"; ikinci satır yoksa son parça söylenmez. Plan hiçbir işi başlatmaz, durdurmaz ve sırasını değiştirmez (K7 ürün kuralı: ajan önerir, kurucu karar verir).

Ölçüler "Ortak ölçüler"dendir: D1'de bölümler arası 16; gövde 13/18, alt yazı 11/14 `textMuted`. Kart mevcut "Aktif projeler" küçük kartıdır (ad, etiket, aşama çubuğu); altına cümle gövde, ikinci satır alt yazı stiliyle eklenir. Etiket mevcut `StatusTag`; tonlar "Etiket metinleri" tablosundaki tonlardır. Yeni ölçü, renk, bileşen ya da animasyon yoktur.

Tasarım kaydı 6. bölümdeki açık sorular önerilen yanıtla uygulanır: veri mevcut iki uçla okunur (`GET /api/projects` ve `working` projeler için `GET /api/projects/{id}`); özet yerinde kalır; yeni tablo açılmaz; hedef ile proje arasında bağ kurulmaz; plan "Aktif projeler" kartlarının yerini alır.

Köprü ayarlı değilse, ulaşılamıyorsa ya da belirteç geçersizse ofis kartının yerinde K3'teki ilgili ileti ve düğme durur. Aşağı çekince yenilenir; ekran görünürken liste 15 saniyede bir yeniden okunur.

## D2 Projeler

Başlık "Projeler" + "Aktif n/2". Gruplar bu sırayla, her biri başlık + sayı etiketi (boş grup gösterilmez): "Kararını bekleyen" (`hold`), "Takıldı" (`noGo`), "Çalışıyor" (`research`), "Tamamlanan" (`go`; `merged` ve `stopped`). Kart: ad + etiket; son durum satırı (avatar 24 + `lastActivity`'nin insan diliyle metni, önüne rolün adı: "Geliştirici ilk ekranın testlerini yazıyor"); aşama çubuğu; alt satır solda aşama yazısı, sağda göreli zaman. En altta ikincil düğme "Yeni proje" → D8. Boş liste: "Henüz proje yok." + birincil "Yeni proje".

## D3-D6 Proje detayı

Üst çubuk A3'teki gibi (geri, başlık "Proje", üç nokta menüsü; menü K3'teki iki eylem). Altında etiket, ad (20/26 Bold), fikir metni (13/18, en çok 3 satır; D5 ve D6'da gösterilmez), aşama çubuğu.

- **D3 çalışıyor:** "Şu an" kartı (`statusResearchBg`, köşe 20; avatar 44; "<Rol> çalışıyor" 15/20 SemiBold ve altında şimdiki etkinlik + " · <süre>", ikisi de `statusResearchFg`; köprü çalışıyorsa "Köprü çalışıyor"). Takım kartı: dört rol yan yana, avatar 40, ad 11/14 SemiBold, durum 10/12: "Bitti" (`statusGoFg`), "Çalışıyor" (`statusResearchFg`), "Sırada" (`textMuted`, avatar %50 saydam), "Takıldı" (`statusNoGoFg`), "Seni bekliyor" (`statusHoldFg`). "Akış" başlığı, sağında "Tüm adımlar (N)" → D10. Akış kartı öne çıkanları gösterir, yeni → eski, en çok 6 satır: koşan işin son etkinliği ("şimdi"), her `result`, her kullanıcı kararı, her `error`, köprünün doğrulama satırları. Satır: avatar 28, metin 13/18, altında "<saat> · <Aşama>"; belgesi olan satırda sağda ok → D7.
- **D4 kapsam kararı:** karar kartı: "Kapsamı onaylıyor musun?" 17/24 SemiBold; şef avatarı + "Şefin önerisi" + öneri etiketi; özet kutusu (`bgField`, köşe 14, başlık "v1 kapsamı"); "Kapsam belgesinin tamamını oku" → D7. Altında belgeler kartı. Eylem çubuğu: "Reddet" / "Onayla".
- **D5 birleştirme kararı:** "Ana dala birleştirilsin mi?"; inceleyici satırı ("İnceleyicinin hükmü" + etiket); köprü satırı ("Doğrulama" + etiket); "Yazılan" kutusu ve bulgu satırı; belgeler kartı. Eylem çubuğu: "Reddet" / "Birleştir".
- **D6 takıldı:** takıldı kartı (`statusNoGoBg`, metinler `statusNoGoFg`): başlık hatanın ilk satırı, altında ikinci satırdan en çok 3 satır, "Hata ayrıntısını gör" → D7 (hata metni). Altında akış. Eylem çubuğu: "Projeyi durdur" (menüdeki "Projeyi kaldır" ile aynı eylem ve aynı onay: proje listeden kalkar, bilgisayardaki klasör silinmez) / "Yeniden dene". Giriş düşmüşse metin köprüden hazır gelir.
- `stopped` ve `merged`: etiket + son belgeler kartı + akış; eylem çubuğu yok.
- Ret her iki kapıda K3'teki gerekçe sayfasını açar.

## D7 Belge

Üst çubuk başlığı belgenin adı ("Araştırma", "Kapsam", "Geliştirme", "Doğrulama", "İnceleme", "İleti", "Hata"); üç nokta yerine kopyala düğmesi. Üst bilgi: avatar 32, "<Rol> yazdı", "<Proje> · <tarih saat>", sağda varsa öneri ya da hüküm etiketi. Gövde beyaz kartta (köşe 24, iç boşluk 18) Markdown: başlıklar 15/22 SemiBold `textPrimary`, paragraflar 13/20 `textSecondary`, bağlantılar `accent`.

## D8 Yeni proje

Alt sayfa (üst köşeler 28, tutamaç 36 × 4): "Yeni proje" 20/26 Bold; açıklama "Fikrini yaz, ekip araştırmadan başlasın. İlk kararı kapsam geldiğinde sen vereceksin."; "Ad" ve "Fikir" alanları (etiket 12/16 SemiBold `textSecondary`; kutu `bgField`, köşe 14, iç boşluk 14; fikir en az 4 satır, altında sayaç); dört avatar üst üste binmiş (26, 2 dp `bgCard` kenar, −6 aralık) + "Araştırmacı hemen başlayacak"; birincil "Ekibe ver". Doğrulama, kimlik çakışması ve sınır K3'teki gibi; çakışma artık köprünün `rule: "projectIdTaken"` koduyla tanınır.

## D9 Ayarlar

"Ayarlar" başlığı. Bağlantı durumu kartı (köşe 20, nokta 12): bağlı → `statusGoBg`, "Köprüye bağlı", "Bilgisayarın açık · <ne zaman denendi>"; ulaşılamıyor → `statusNoGoBg`, "Köprüye ulaşılamadı", "Bilgisayar açık ve Tailscale bağlı mı?"; eşleşmemiş → `statusHoldBg`, "Eşleştirilmedi", "Köprü penceresindeki kodu gir."; belirteç geçersiz → `statusHoldBg`, "Belirteç geçersiz", "Yeniden eşleştir." Köprü kartı: "Adres" alanı; "Eşleştirme" satırı ("Bu telefon eşleştirildi" + "Eşleşti" etiketi ya da "Eşleştirilmedi"); düğmeler "Yeniden eşleştir" (eşleşmemişse "Eşleştir") ve "Bağlantıyı dene". Altında not: "Eşleştirmek için bilgisayarda köprü penceresinde yazan 6 haneli kodu girersin. Kod 10 dakika geçerlidir." Eşleştirme sayfası ve "Eşleşmeyi kaldır" K3'teki gibi (menüde).

## D10 Tüm adımlar

Üst çubuk "Tüm adımlar". Aşamalar yeni → eski; her aşama başlık + adım sayısı etiketi (süren `research` tonu, biten `go`, takılan `noGo`) ve bir kart; kartta adımlar yeni → eski: avatar 22, insan diliyle metin 13/18, sağda saat 11/14. Reddedilen komut soluk. `message`, `result` ve `error` satırına dokununca D7. Yeni olay gelince K3'teki kaydırma kuralı geçerli.

## K5b ekleri: şirket süreci ekranları (D12–D15 ve D17 onaylı; D11 ve D16 taslak)

**Onay:** D12, D13, D14, D15 ve D17'yi İlyas 27 Kasım 2026'da onayladı (`KARARLAR.md` K-025); SPRINT-1'de uygulanır. D11 ve D16 karar kartları F0-4 ile yeniden çizilecek, taslak kalır.

Çizildi: 26 Kasım 2026. Figma bölümü `D · Şirket süreci (K5b)` (`44:713`); toplu görüntü `ekranlar/d/D11-D17-taslak.png`. Köprü sözleşmesi K5 planı Görev 7'dedir; ölçüler ve türetme kuralları K5b planında kesinleşir. Örnek metinler temsilidir.

| Çerçeve | Düğüm | Görüntü | Uygulamadaki yeri |
|---|---|---|---|
| D11 Proje, plan kararı | `44:715` | `D11-proje-plan-karari.png` | `/proje/:id` |
| D12 Proje, yapım (çok işli) | `46:718` | `D12-proje-yapim-cok-isli.png` | `/proje/:id` |
| D13 Yol haritası | `47:719` | `D13-yol-haritasi.png` | `/proje/:id/yol-haritasi` |
| D14 Düzelt (not sayfası) | `48:733` | `D14-duzelt-not-sayfasi.png` | alt sayfa |
| D15 Düzeltme iste (birleşmiş iş) | `48:3140` | `D15-duzeltme-iste.png` | alt sayfa |
| D16 Proje, kalite eşiği kararı | `47:2530` | `D16-proje-kalite-esigi-karari.png` | `/proje/:id` |
| D17 Harcama | `47:3464` | `D17-harcama.png` | `/proje/:id/harcama` |

**İlerleme çubuğu (altı parçalı çubuğun yerini alır).** Kuruluşa kadar üç parça: Araştırma, Kapsam, Plan; alt yazı `"3/3 · Plan"`. Plan onaylanınca parça sayısı yol haritasındaki iş sayısıdır (`roadmap.total`; çıkarılanlar sayılmaz): birleşen `accent`, süren evrenin rengiyle %55, bekleyen `bgField`. Alt satır solda `"İş 2/5 · <işin adı>"` (12/16 SemiBold `textSecondary`), sağda işin içindeki adım: beş nokta (6 dp; Görev tanımı, Geliştirme, Doğrulama, İnceleme, Birleştirme) ve adımın adı (11/14 `textMuted`). Renk kuralları eski çubuktaki evre tablosuyla aynıdır.

**Kapılarda eylem çubuğu.** İki düğme ve altında tek satırlık metin düğmesi: ikincil "Düzelt", birincil ana eylem ("Onayla" / "Birleştir"), altında `statusNoGoFg` ile "Projeyi durdur" (13/18 SemiBold). Kapsam kapısında metin "Reddet ve durdur" olur (K3'teki gerekçe sayfası açılır). Çubuk yüksekliği 114.

**D11 plan kararı.** Karar kartı: "Planı onaylıyor musun?"; mimar satırı ("Mimarın planı" + `"<n> iş · <m> paket"` etiketi); "Yol haritası" kutusu `features` listesinden ilk 5 madde (numaralı; fazlası `"+<k> iş daha"`), son satır `"Paketler: <mimarinin Bağımlılıklar listesi>"`; "Mimari belgesinin tamamını oku" → D7. Belgeler kartı yeni → eski; alt yazı `"<Rol> · <saat> · <özet>"`.

**D12 yapım.** "Şu an" kartının altında "Yol haritası" başlığı (sağda "Tümü (n)" → D13) ve kart: süren iş ortada olmak üzere en çok 3 satır (sıra rozeti 28, ad 13/18, durum 11/14: "Birleşti · <saat>" `statusGoFg`, "<Adım> sürüyor" `statusResearchFg`, "Sırada" `textMuted`). Takım kartına mimar eklenir (beş üye). Akışta mimarın `spec` sonucu "Görev tanımını yazdı: <iş>", kendiliğinden birleştirme "<İş> birleştirildi" olarak görünür. Takım kartında süren bir iş varken mimar, geliştirici ve inceleyici o işin durumunu gösterir (işi olmayan "Sırada"); araştırmacı ve şef proje düzeyinde kalır; süren iş yoksa son iş kuralı geçerlidir. Yol haritası kartı çizilirken fikir metni gösterilmez (çerçevedeki gibi). (S1 uygulaması, kabul: #30.)

**D13 yol haritası.** Başlık altında `"<n> iş · <a> birleşti, <b> sürüyor, <c> sırada"`. Satır: sıra rozeti, ad (13/18 SemiBold), durum etiketi ("Birleşti" `go`, adımın adı `research`, "Sırada" `neutral`, karar bekleyen `hold`, takılan `noGo`; İlyas'ın eklediği maddede "İstek" ya da "Düzeltme" `pool`), özet cümlesi (11/14 `textMuted`), eylem metni: birleşmiş işte "Düzeltme iste" (`accent`) → D15, bekleyen işte ve proje takılmışken takılan işte "Çıkar" (`textSecondary`; onay sorar, `DELETE …/features/{seq}`). Altta birincil "İstek ekle" → not sayfası.

**D14-D15 not sayfası.** Tek bileşen, üç kullanım: kapıda "Düzelt" (başlık "<Kapsamı / Planı / İşi> düzelt", düğme "Düzeltmeye gönder", `action: "revise"`), birleşmiş işe "Düzeltme iste" (`refSeq` ile `POST …/requests`, düğme "Düzeltme işi ekle"), "İstek ekle" (`refSeq`'siz, düğme "İsteği ekle"). Not alanı en az 4 satır, sağ altında `"<n>/500"`; boş notla düğme kapalıdır. Altındaki satır kimin ne zaman çalışacağını söyler.

**D16 kalite eşiği kararı.** Birleştirme kapısı artık yalnız eşik geçilemeyince gelir. Başlık `"<İş> kalite eşiğini geçemedi"`, altında kaç tur denendiği; inceleyici ve doğrulama satırları D5'teki gibi; "Eşiği geçemeyen" kutusu işin `quality.issues` listesini madde madde, köprünün metniyle gösterir (metinden türetilmez); varsa ilk bulgu satırı; "İnceleme raporunu oku" → D7. Eylemler: "Düzelt" / "Birleştir" / "Projeyi durdur".

**D17 harcama.** Proje menüsünden açılır. Özet kartı: toplam token (girdi + çıktı + önbellek), ajan süresi, biten iş sayısı; altında "Aboneliğinle çalışıyor, ek ücret yok. API fiyatıyla karşılığı yaklaşık <tutar> $." (`usage.total.costUsd`). "Role göre": `usage.byAgent`, büyükten küçüğe; avatar, ad, model, token, en büyüğe oranlı çubuk. "İşe göre": işlerin `usage` toplamı; kuruluş koşuları tek satır.

**Onaylı çerçevelerde düzeltme (A39):** D4'te belgeler yeni → eski sıralandı; D10'da üç nokta menüsü kaldırıldı.

Ekip ekranları (E1-E5) ayrı bölümdedir: `docs/superpowers/specs/2026-11-26-ekip-ve-tasarimci-design.md`.
