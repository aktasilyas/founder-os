# Flutter kapsam ve kurallar — rapor

Görev: `docs/flutter/mimar-notu.md` · Çıktılar: `docs/flutter/KAPSAM.md` (`ab12423`), `docs/flutter/KURALLAR.md` (`bf412e2`), bu rapor.

## Durum

Bitti (doküman). Kod yazılmadı, `flutter create` çalıştırılmadı, paket eklenmedi. İki doküman da taslaktır; İlyas'ın ve mimarın onayını bekler.

Kullanılan girdiler:

- Mimar notu.
- Tasarım dokümanı.
- Web domain ve servis kodu ile testleri (`src/domain`, `src/services`, `src/db`, `src/cli`, `src/ui`).
- Postgres referans şeması.
- `idea-research` skill'i.
- Figma dosyası (`mKBkVjVj1L3Snc8WACw0YW`, "Mobil yön" sayfası). Figma salt okundu; meta veri, `Renk` değişkenleri ve A bölümünün ekran görüntüsü alındı.

Test sayıları `vitest --reporter=json` ile sayıldı: `ideas` 25, `brief` 16, `plan` 18, servisler 9 + 9, şema 10, `fos` 13, mesajlar 3.

## Plandan sapmalar

| Sapma | Neden |
|---|---|
| `workflow_templates` tablosu yerine şablonlar uygulamaya gömülü varlık, projede `template_key` + `template_version` (KAPSAM §4.2) | Tasarımın 6. bölümü tabloyu "aynen taşınır" diyor. Şablon editörü kapsam dışı olduğu için tablo yalnızca salt okunur kopya olurdu. Öneridir ve onay bekler |
| `evidence` tablosuna `actor` ve `source`, ayrıca yeni `app_settings` tablosu eklendi | K7: ajandan gelen kanıt ayırt edilmeli. Dönüş özeti ve son yedek zamanı için cihaz ayarı gerekiyor. Öneridir |
| İstem metni (KAPSAM §5.1) skill'den bağımsız, kendi başına yeterli yazıldı | Telefondaki sohbet ajanının repo skill'ine erişimi yok. Mimar notu "fikir bağlamı ile araştırma istemi tek metin" diyor; bu, o metnin kurallar ve iskeleti de taşıması gerektiği anlamına geliyor |

## Sorunlar

- **Figma eksik.** Figma'da A bölümünün 10 ekranından 7'si var. A8 (tam görünüm), A9 (Karar ver), A10 (karara bağlanan), B'nin hepsi ve C'nin hepsi yok. Bu ekranlar KAPSAM'da tasarım dokümanından türetildi ve "Figma'da: Yok" diye işaretlendi.
- **Flutter kanalı.** Makinedeki Flutter 3.47.7, kanal `user-branch` (kararlı kanal değil). Sürüm KURALLAR'da sabitlenmedi.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

1. KAPSAM §8: web uygulaması için karar (dondur ya da paralel sürdür).
2. KAPSAM'daki **[Ö]** önerilerinin onayı ya da itirazı.
3. Web veritabanındaki üç fikrin mobile nasıl geçeceği (S3).

## Mimara sorular

| # | Soru | Bağlam ve önerim |
|---|---|---|
| S1 | Figma'da çizilmemiş ekranlara (A8, A9, A10, B, C) kod yazılabilir mi, yoksa dilim Figma'yı mı bekler? | KURALLAR §14.6 şimdilik "çizilmemiş ekrana kod yazılmaz" diyor. M1 için A9, A10, C1 ve C2 gerekli. Önerim: M1 planından önce bu dört ekran çizilsin |
| S2 | Ajan çıktısının etiketi "Ajan önerisi" mi (Figma), "AI önerisi" mi (web, Dilim 2 Global Constraints)? | Önerim: "Ajan önerisi". Mobilde kaynak her zaman bir ajan oturumu. Hangisi seçilirse iki yüzeyde aynı olmalı |
| S3 | Web'deki üç gerçek fikir mobile nasıl taşınacak? | Seçenekler: (a) web'e tek seferlik, yedek biçiminde (KAPSAM §4.4) dışa aktarma betiği; (b) telefonda elle yeniden yakalama. (b) bekleme süresini sıfırlar ve olay geçmişini kaybeder. Kod gerektirdiği için tahmin etmedim |
| S4 | Yedekten geri yükleme yalnızca boş veritabanına mı yapılmalı? | Önerim evet: olay kaydı yalnızca eklenir, birleştirme olayların sırasını bozar. Bu, geri yüklemenin veritabanı dosyasını baştan oluşturması demek; tetikleyici `events` silmeyi engelliyor. Bu bir "sil" eylemi olduğu için açık onay ekranı ister |
| S5 | "Merhaba İlyas" selamındaki ad nereden gelir; `app_settings` `owner_id` taşımalı mı? | Web'de `users.name` = "Yerel kullanıcı". Mobilde ilk açılışta ad sormak bir adım daha ekler (hedef 7). Önerim: C1'de isteğe bağlı ad alanı, boşsa selam yok. `app_settings` cihaz ayarı olduğu için `owner_id`'siz; ürünleşmede kullanıcı ayarlarına bölünür |
| S6 | A8'de kaynak linki tarayıcıda açılabilir mi? | Bunun için `url_launcher` gerekir; paket listesinde yok. Uygulama ağ isteği yapmaz, link dış tarayıcıda açılır. "Ağ yok" kuralının bunu kapsayıp kapsamadığı açık. Alternatif: yalnızca adresi kopyala |
| S7 | `web-saas.v1` şablonunun içeriği nerede? | Repoda dosya olarak yok, yalnızca inceleme PDF'inde tarif ediliyor. M3'ten önce JSON olarak yazılmalı; kimin yazacağı açık |
| S8 | Koyu tema v1'de mi? | Figma yalnızca açık temayı tanımlıyor; KAPSAM §3'te kapsam dışı yazdım |
| S9 | Hangi Flutter sürümü ve kanalı sabitlenecek? | Makinede 3.47.7, kanal `user-branch`. Önerim: kararlı kanaldaki güncel sürüm, `pubspec.yaml`'da alt sınır. İlyas'ın kanalı bilinçli seçip seçmediğini bilmiyorum |
| S10 | İlk paket listesi (KURALLAR §6) ve kod üretimi onaylanıyor mu? | Riverpod için kod üretimini (`riverpod_generator`) önermiyorum: elle yazılmış `Notifier` yeterli, `build_runner` yalnızca Drift için çalışır. Üretilen `*.g.dart` dosyalarının commit edilmesini öneriyorum: analiz, üretim adımı olmadan geçsin. Paylaşım hedefi paketi (`receive_sharing_intent` ya da eşdeğeri) M2 planında, bakım durumuna bakılarak seçilmeli |
| S11 | Dosya kartındaki yeşil "Öneri: Go" kutusu kararı yönlendirir mi? | Figma `3 · Fikir detayı` ekranında ajanın önerisi, başarı rengiyle kartın en üstünde. Tasarım dokümanı kararın İlyas'ta kalmasını ve gerekçenin boş başlamasını istiyor. Önerim: öneri kutusu nötr renkte ve özetin altında. Bu bir tasarım kararı, kodda değiştirilmez |
| S12 | Mimar notunun sabit çerçevesine itiraz | Yok. Tek not: yedeğin paylaşım sayfasıyla dışa aktarılması, kullanıcı seçerse veriyi bir bulut hizmetine götürür. Bu bilinçli bir kullanıcı eylemidir, "veri cihazda durur" kuralını bozmaz. Ayarlar ekranında bir cümleyle söylenmeli |
