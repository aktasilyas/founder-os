# Yayın hazırlığı kontrol listesi

İş: #427. Kanıt tabanı: `main` `b79c1b6` (tam SHA `b79c1b6b4eb890da0d52cb650b91762488a5dc53`); aşağıdaki her `dosya:satır` bu SHA'dadır. Bulgular koddan okundu: köprü çalıştırılmadı, derleme yapılmadı. Kaynak: [`v1-uctan-uca.md`](v1-uctan-uca.md) H8 ve V2.

Bu belge, hattan çıkan bir Flutter ürününün Android'de yayına hazır olup olmadığını kanıtla gösterir. Ürün seçilmedi (#400); liste bu yüzden boştur ve her satır "yok" ile başlar. iOS kapsam dışıdır.

**Bu liste yayın izni değildir.** Yayın ayrı bir kurucu kararıdır (`docs/yonetim/ISLETIM.md` 5.7). Bütün satırlar "hazır" olsa da yayın kendiliğinden başlamaz. Ajan mağazaya yükleme yapmaz (`bridge/roles/degismez-kurallar.md:8`).

## 1. Nasıl doldurulur

- Liste ürün başına bir kez kopyalanır; bu dosyadaki asıl liste boş kalır.
- Durum yalnız "yok" ya da "hazır" olur; ara durum yazılmaz.
- "hazır" için kanıt bağlantısı zorunludur. Kanıt sütunu boşsa durum "yok"tur.
- Kanıt tek bir sürümü gösterir: ürün deposunun commit SHA'sı ve sürüm numarası. Sürüm değişince satırlar "yok"a döner ve yeniden denetlenir.
- Anahtar değeri, parola ve anahtar dosyasının yeri bu listeye, issue'ya ya da commit'e yazılmaz.

## 2. Liste

"Hat", ürünü geliştiren köprü aşamalarıdır; yalnız kurucu başındayken çalışır (`ISLETIM.md` 5.4). Kanıt sütunundaki "—" boş demektir.

| Madde | Sahibi | Durum | Kanıt | Nasıl denetlenir |
|---|---|---|---|---|
| İmzalama | Kurucu (anahtar, hesap ve sır işi; ajan görmez, `ISLETIM.md` 5.6) | yok | — | Yayın derlemesi yayın anahtarıyla imzalı mı? Kanıt: kurucunun anahtar bilgisi içermeyen yazılı beyanının bağlantısı. **Hata ayıklama anahtarıyla imzalı APK "hazır" sayılmaz.** Bakılacak yer: ürünün `build.gradle.kts` dosyasında `release` bloğunun `signingConfig` satırı `debug` olmamalı |
| Sürüm numarası | Hat yazar, kurucu onaylar | yok | — | Ürünün `pubspec.yaml` dosyasındaki `version` satırı (ad ve derleme numarası) yayımlanacak commit'te okunur; önceki yayından farklı ve büyük olmalı. Mağazanın numara kuralı: doğrulanmadı |
| Gizlilik metni | Kurucu onaylar; taslağı ajan yazabilir | yok | — | Metin, uygulamanın topladığı veri ve istediği izinlerle tek tek karşılaştırılır; ürünün `AndroidManifest.xml` izinleri ve `pubspec.yaml` paketleri okunur. Kanıt: metnin bağlantısı ve kurucunun onay kaydı. Mağazanın istediği biçim: doğrulanmadı |
| Mağaza metni ve görselleri | Kurucu onaylar ve yükler; taslağı ajan yazabilir | yok | — | Metindeki her özellik yayımlanacak sürümde var mı; görseller o sürümden mi alınmış? Kanıt: dosyaların bağlantısı ve kurucunun onay kaydı. Mağazanın ölçü ve sayı kuralı: doğrulanmadı |
| Doğrulama kanıtı | Hat üretir, kurucu okur | yok | — | Yayımlanacak commit'te analiz ve test geçmiş, atlanan test yok, yayın derlemesi gerçek telefonda açılmış olmalı. Hattın `dogrulama.md` raporu tek başına yetmez (3. bölüm) |
| Geri alma yolu | Kurucu (mağaza); hat (kod) | yok | — | İki ayrı yol yazılı olmalı; biri eksikse durum "yok"tur (4. bölüm) |
| Android geliştirici hesabı: kapalı test şartı | Kurucu | yok | — | Hesabın açılış tarihi şarta giriyor mu; giriyorsa kapalı test bitmiş mi (5. bölüm)? Kurucunun hesap tarihi bilinmiyor |

## 3. Hat bugün neye kanıt üretiyor

Hattın aşama listesi `Merge` ile biter; yayın aşaması yoktur (`bridge/src/FounderOs.Bridge/Domain/Job.cs:5`).

| Madde | Bugünkü kanıt | Dayanak |
|---|---|---|
| İmzalama | Üretmiyor. Yalnız anahtar dosyalarının commit'e girmesini dosya adından engeller; içerik taramaz | `bridge/src/FounderOs.Bridge/Domain/ProtectedPaths.cs:4-5`, `:17-19` |
| Sürüm numarası | Üretmiyor; doğrulama komutlarında sürüm denetimi yok | `bridge/src/FounderOs.Bridge/Application/Verifier.cs:87-93` |
| Gizlilik metni | Üretmiyor | Köprü kodu, roller ve proje şablonunda `gizlilik`, `privacy` geçmiyor |
| Mağaza metni ve görselleri | Üretmiyor; yalnız ajana yükleme yasağı var | `bridge/roles/degismez-kurallar.md:8` |
| Doğrulama kanıtı | **Kısmen.** `pub get`, `analyze`, `test` ve hata ayıklama APK'sı derlemesinin sonucunu rapora yazar | `Verifier.cs:87-93`; `bridge/src/FounderOs.Bridge/Application/JobWorker.cs:525-526` |
| Geri alma yolu | **Kısmen, yalnız kod.** Her birleştirme ayrı commit'tir; iletisi kaynak ve hedef SHA'yı taşır. Geri alan bir aşama yok | `bridge/src/FounderOs.Bridge/Infrastructure/GitCliClient.cs:363-372` |
| Android geliştirici hesabı | Üretmiyor; hesap işi hattın dışındadır | `ISLETIM.md` 10 |

Doğrulama raporunun yayın kanıtı olarak yetmemesinin üç nedeni:

- Yalnız hata ayıklama APK'sı derlenir (`Verifier.cs:92`); yayın derlemesi hiç denenmez.
- Doğrulama birleşmeden önce, işin dalında koşar (`JobWorker.cs:493-494`); birleşmiş `main` üzerinde yeniden koşmaz.
- Ürünün kökünde `pubspec.yaml` yoksa hiçbir komut koşmaz (`Verifier.cs:113-116`). Rapor o zaman "testler koşulmadı" der (`Verifier.cs:82`).

"Neye bakılır" örneği: Founder OS'un kendi uygulamasında yayın yapılandırması bugün hata ayıklama anahtarıyla imzalanır (`mobile/android/app/build.gradle.kts:33-36`). Bir üründe aynı satır görülürse imzalama "yok"tur. `mobile/` ürün değildir ve bu listeyle yayına hazırlanmaz.

## 4. Geri alma: iki ayrı yol

- **Yayımlanmış sürümü geri çekmek.** Mağazada yapılır ve kurucunundur. Geri çekilen sürümün yüklü telefonlarda ne olacağı ve eski sürüme dönülüp dönülemeyeceği: **doğrulanmadı** (Google Play yardım metni açılamadı).
- **Koddaki değişikliği geri almak.** Ürün deposunda, birleştirme commit'inin tersini alan yeni bir commit'le yapılır. Mağazadaki sürümü ve kullanıcının telefonunu değiştirmez; düzeltmenin kullanıcıya ulaşması yeni bir yayın ister. O yayın da ayrı kurucu kararıdır.

## 5. Android geliştirici hesabı kuralı

- **Eldeki bilgi:** 13 Kasım 2023'ten sonra açılan hesap, yayından önce 12 kişiyle 14 gün kapalı test yapmak zorunda (`docs/fikir-adaylari/2026-12-22-on-firsat.md:199`, [8g]). O kayıt yalnız arama özetinden okunmuştur.
- **Durumu: doğrulanmadı.** Google'ın metni 27 Aralık 2026'da açılmak istendi; oturumun ağ izni engelledi, başka yoldan denenmedi. Adres: <https://support.google.com/googleplay/android-developer/answer/14151465>
- **Kurucunun hesap tarihi bilinmiyor.** Şartın uygulanıp uygulanmadığı, metin okunup tarih öğrenilince belli olur.
