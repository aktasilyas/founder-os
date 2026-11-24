# Flutter uygulaması: mimar notu

Tarih: 24 Kasım 2026. Yazan: mimar (sohbet tarafındaki Claude). Okuyan: kapsam ve kuralları yazacak ajan (Claude Code).

> Durum: görev tamamlandı (`0746193`). Mimarın yanıtları `KAPSAM.md` §0'da, tasarım devri `TASARIM.md` içinde. Sıradaki adım İlyas'ın KAPSAM onayıdır; ondan önce Flutter kodu yazılmaz.

## Karar

İlyas uygulamayı telefonda kullanacak ve yerel bir Flutter uygulaması istiyor. Tasarım Figma'da: https://www.figma.com/design/mKBkVjVj1L3Snc8WACw0YW (ekranların tamamı çizildi; ekran listesi bu dosyanın sonunda).

## Bu görevin çıktısı

Yalnızca doküman. Kod yazma, `flutter create` çalıştırma, paket ekleme.

1. `docs/flutter/KAPSAM.md`: v1 kapsamı.
2. `docs/flutter/KURALLAR.md`: Flutter projesinde çalışan ajanın uyacağı kurallar. Proje açılınca bu dosya `mobile/AGENTS.md` olur.
3. `docs/superpowers/reports/2026-11-24-flutter-kapsam-rapor.md`: `AGENTS.md` içindeki çalışma protokolüne göre rapor.

Her dosya bitince commit ve push. Emin olmadığın yerde tahmin etme; raporun "Mimara sorular" bölümüne yaz.

## Sabit çerçeve

Bunlar mimarın kararıdır. İtirazın varsa uygula ve itirazını gerekçesiyle "Mimara sorular"a yaz; kendi başına değiştirme.

**Veri ve altyapı**
- Veri yalnızca cihazda durur (SQLite). Sunucu, hesap, giriş, senkron, analitik SDK, reklam yok.
- `owner_id` her kök tabloda kalır ve tek yerel kullanıcıya bağlanır.
- Olay kaydı yalnızca eklenir; her durum değişikliği kendi olayıyla aynı transaction'da yazılır.
- Yedek: bütün veriyi tek JSON dosyası olarak dışa ve içe aktarma.
- Uygulama içinden LLM çağrısı yok, ücretli API yok.

**Ajan arayüzü (K7 korunur)**
- Uygulama ajana metin verir, ajandan dosya alır; başka köprü yok.
- Dışarı: fikir bağlamı ile araştırma istemi tek metin olarak paylaşım sayfasına ya da panoya gider. Proje adımı için devir paketi de aynı yoldan çıkar.
- İçeri: araştırma dosyası JSON olarak panodan, dosyadan ya da paylaşım hedefi olarak alınır; şema ve iş kurallarıyla doğrulanır; "öneri" olarak kaydedilir. Hatalar alan yoluyla birlikte gösterilir.
- Kabul, ret, karar, adım kapatma ve kural aşma yalnızca kullanıcı eylemidir.

**Domain**
- Web uygulamasındaki saf kurallar Dart'a aynen taşınır: `LIMITS` (1 araştırma, 2 aktif proje, 24 saat, 7 gün), K1-K7, fikir durum geçişleri, araştırma dosyası şeması ve `validateBrief`, kaynak linki kuralı, `nextAction`, `canComplete`.
- Kaynak: `src/domain/ideas.ts`, `src/domain/brief.ts`, `src/domain/plan.ts` ve testleri. Dart testleri aynı tablo güdümlü durumları kapsar; eşleme tablosu KAPSAM'da yer alır.
- Domain katmanı saf Dart'tır: Flutter, veritabanı ve saat bilmez; zamanı parametre alır.

**Mimari ve yığın**
- Clean Architecture (domain, data, presentation) ve SOLID. İlyas'ın tercihi budur.
- Önerilen paketler: durum için Riverpod, veritabanı için Drift, yönlendirme için go_router. Farklı bir öneri getireceksen gerekçesini ve bedelini yaz.
- Önce Android. iOS ve tablet düzeni v1 dışında.
- Arayüz Türkçe; bütün metinler tek yerde (l10n dosyası).
- Repo yerleşimi: aynı repo, `mobile/` klasörü.

**Tasarım**
- Figma dosyası tek kaynaktır. Renkler `Renk` değişken koleksiyonundan `ThemeExtension`'a taşınır; kodda elle yazılmış renk olmaz.
- Yazı tipi Plus Jakarta Sans uygulamaya gömülür; çalışma anında indirilmez.
- Türkçede "fi" bitişik harfi i'nin noktasını yutar: bitişik harfler kapatılır.
- Hareket: yalnızca anlam taşıdığında, 200 ms civarı, ease-out; sistemin "hareketi azalt" ayarına uyulur.
- Dokunma hedefi en az 48 dp.

**Web uygulaması**
- Mimarın önerisi: Next.js uygulaması dondurulur. Kurallar ve testler için referans olarak repoda kalır, yeni özellik yazılmaz. Bu öneri İlyas KAPSAM'ı onaylarken karara bağlanır; KAPSAM'da ayrı bir başlık olarak yaz.

## KAPSAM.md içinde olması gerekenler

1. Amaç ve kullanıcı (tek kişi, kendi telefonu; ürünleşme yolu bir paragraf).
2. v1 kapsamı: ekran ekran, aşağıdaki listeyle eşleşen. Her ekran için: ne gösterir, hangi eylemler var, hangi kural devreye girer.
3. Kapsam dışı.
4. Veri modeli: tablolar, alanlar, kısıtlar. Web şemasından (`src/db/schema.ts`, tasarım dokümanı bölüm 6) farkları belirt.
5. Ajan arayüzü: dışarı giden metnin tam biçimi, içeri alma yolları, doğrulama hatalarının gösterimi, `idea-research` skill'inde gereken değişiklik.
6. Dilimler ve her dilimin "bitti" ölçütü. Öneri: M1 fikir kapısı (yakalama, havuz, kurallar, karar), M2 araştırma dosyası (dışa istem, içe aktarma, inceleme), M3 proje, Bugün, kanıtla kapatma, plan, M4 kararlar, devir, dönüş özeti, yedek.
7. Taşıma eşlemesi: TypeScript dosyası ve testi → Dart karşılığı.
8. Web uygulamasının durumu.
9. Riskler ve açık sorular. En büyük risk telefon ile ajan arasındaki köprüdür (uzun JSON'u telefonda taşımak); en az iki somut akış öner ve bedellerini yaz.

## KURALLAR.md içinde olması gerekenler

Komutlar (analiz, test, derleme), klasör yapısı, katman kuralları (hangi katman neyi içe aktarabilir), test kuralları (domain tablo güdümlü; her görev analiz ve test yeşilken commit ile biter), adlandırma, yeni paket ekleme kuralı (gerekçe ve onay), l10n, erişilebilirlik, tema ve renk kullanımı, hareket, hata gösterimi, commit biçimi, çalışma protokolü (rapor dosyası; takılınca dur), yapılmayacaklar listesi. Kısa ve denetlenebilir yaz: her kural bir ajanın uyup uymadığı diff'ten anlaşılacak kadar somut olsun.

## Ekran listesi (Figma ile aynı adlar)

**A · Fikir kapısı**: Fikirler · Fikir yakala · Fikir detayı (havuzda) · Kural anı (24 saat) · Fikir detayı (araştırmada, dosya bekleniyor) · Araştırma dosyasını içe aktar · Fikir detayı (dosya geldi) · Araştırma dosyası (tam görünüm) · Karar ver · Fikirler (karara bağlanan)

**B · Proje ve Bugün**: Proje başlat (şablon seçimi) · Bugün · Adım detayı · Kanıt ekle · Projeler · Plan · Kararlar · Ajana devir

**C · Diğer**: İlk açılış (boş durum) · Kural sayfaları (K1, K2, K3, K5) · Ayarlar

Alt gezinme: Bugün, Fikirler, yakalama düğmesi, Projeler, Ayarlar.
